-- Two independent leases: one per personal account, one per owner's pencil.
-- All writes use UpdateAsync, including the first read/claim and final unlock.
-- An unpublished Studio file cannot use DataStoreService. Its memory adapter
-- lasts for one test server only and is never selected on a cloud failure.
local VERSION,LEASE=1,240
local localRows={}

local function roblox()
	local studio=game:GetService("RunService"):IsStudio()
	local http=game:GetService("HttpService")
	local adapter={
		now=os.time,pause=task.wait,token=function() return http:GenerateGUID(false) end,
		mode=if studio then (if game.GameId==0 then "memory" else "studio") else "cloud",
	}
	if adapter.mode=="memory" then
		function adapter.update(key,change)
			local record=change(localRows[key])
			if record then localRows[key]=record end
			return record
		end
	else
		local store
		function adapter.update(key,change)
			if not store then
				store=game:GetService("DataStoreService"):GetDataStore("GiantPencilV1",adapter.mode)
			end
			return store:UpdateAsync(key,change)
		end
	end
	return adapter
end

local function finite(n)
	return type(n)=="number" and n>-math.huge and n<math.huge
end
local function int(n,limit)
	assert(finite(n) and n>=0 and n%1==0 and n<=limit)
	return n
end

return function(B,E,adapter)
	local backend=adapter or roblox()
	local active={}
	local api={mode=backend.mode}
	local bytes=(B.total+1)*(B.sides+1)*2

	-- Whitelist durable fields and copy them before the first yield. No
	-- references to live wallet, inventory, station or depth data escape.
	local function profile(d)
		local levels,inventory,stations={},{},{}
		for _,k in {"Plane","Bag","Scoop"} do
			levels[k]=int(d.levels[k],#E.upgrades[k].costs)
		end
		local size=E.upgrades.Bag.effects[levels.Bag+1]
		local used=0
		for k in pairs(E.prices) do
			inventory[k]=int(d.inventory[k],size)
			used+=inventory[k]
		end
		assert(used<=size)
		assert(finite(d.credit) and d.credit>=0 and d.credit<=1)
		for _,k in {"Sell","Shop"} do
			local p=d.stations[k]
			assert(finite(p.x) and finite(p.z))
			stations[k]={x=p.x,z=p.z}
		end
		return {coins=int(d.coins,2^53-1),credit=d.credit,levels=levels,
			inventory=inventory,stations=stations}
	end

	local function snapshot(kind,d)
		if kind=="player" then return profile(d) end
		-- Native DataStore buffer: 266,474 bytes for 3,601 rings, < 356 KB
		-- even at raw Base64 size. Never serialize a list of individual cuts.
		assert(buffer.len(d.depth)==bytes and bytes<2500000)
		assert(finite(d.meters) and d.meters>=0 and d.meters<=B.length)
		local distance=0
		for i=0,B.total do
			distance+=B.progress(d,i)*(if i==0 or i==B.total then .5 else 1)
		end
		assert(math.abs(d.meters-distance/B.unit)<.00001)
		local depth=buffer.create(bytes)
		buffer.copy(depth,0,d.depth)
		local origin=if d.origin~=nil then int(d.origin,B.total) else nil
		return {depth=depth,meters=d.meters,origin=origin}
	end
	-- Old versions could leave fully spent slices behind the live tip.
	-- Only rebuild a broken pencil, after validating and copying the save.
	-- Carry the exact weighted ring credits forward, including both half
	-- ends. This never grants drops or replays milestone awards.
	local function joinBrokenPoint(data)
		local stride=(B.sides+1)*2
		local function offset(x) return x*stride+B.sides*2 end
		local live,broken=false,false
		local ticks=0
		for x=0,B.total do
			local progress=buffer.readu16(data.depth,offset(x))
			if progress<65535 then live=true elseif live then broken=true end
			ticks+=progress*(if x==0 or x==B.total then 1 else 2)
		end
		if not broken then return end
		data.origin=nil
		buffer.fill(data.depth,0,0)
		for x=0,B.total-1 do
			local weight=if x==0 then 1 else 2
			-- Keep the final span selectable until it is consumed.
			local cap=if x==B.total-1 then 65534 else 65535
			local q=math.min(cap,math.floor(ticks/weight))
			buffer.writeu16(data.depth,offset(x),q)
			ticks-=q*weight
			if q<65535 then
				-- Even one remaining credit needs a visible, cuttable face.
				local r=math.max(.004,B.original(0,0)*(1-q/65535))
				for j=0,B.sides-1 do
					buffer.writeu16(data.depth,stride*x+j*2,math.floor((B.original(x,j)-r)*4096))
				end
				break
			end
		end
		buffer.writeu16(data.depth,offset(B.total),math.min(ticks,65534))
	end

	local function decode(kind,payload)
		local data=snapshot(kind,payload)
		if kind=="pencil" then
			joinBrokenPoint(data)
			B.prepare(data)
			assert(data.origin<=data.front)
		end
		return data
	end

	-- UpdateAsync can call its transform again after a conflict. Only the
	-- last invocation counts. A busy foreign lease is never force-released.
	local function transact(key,id,change)
		local status
		local function transform(old)
			local nextRow
			nextRow,status=change(old)
			if nextRow then return nextRow,if id>0 then {id} else {} end
			return nil
		end
		for attempt=1,4 do
			status=nil
			local ok,result=pcall(backend.update,key,transform)
			if ok then
				if result~=nil then return true end
				if status=="committed" then return true end
				if status~="busy" then return false,status end
			else
				status="unavailable"
			end
			if attempt<4 then backend.pause(2^(attempt-1)) end
		end
		return false,status
	end

	function api:load(kind,id)
		assert(kind=="player" or kind=="pencil")
		local key=kind..":"..tostring(id)
		-- A fast rejoin may overlap the previous PlayerRemoving release,
		-- or even a previous load that still needs to release its claim.
		while active[key] and (active[key].closing or not active[key].ready) do
			backend.pause(.05)
		end
		if active[key] then return nil,false,"active" end
		local session={token=backend.token()}
		active[key]=session
		local loaded
		local ok,reason=transact(key,id,function(old)
			loaded=nil
			local now=backend.now()
			if old~=nil then
				if type(old)~="table" or old.version~=VERSION or old.kind~=kind then
					return nil,"schema"
				end
				if old.owner~=nil and old.owner~=session.token then
					if not finite(old.expires) then return nil,"corrupt" end
					if old.expires>now then return nil,"busy" end
				end
				if old.payload~=nil then
					local valid,data=pcall(decode,kind,old.payload)
					if not valid then return nil,"corrupt" end
					loaded=data
				elseif old.fresh~=true then
					return nil,"corrupt"
				end
			end
			return {version=VERSION,kind=kind,owner=session.token,expires=now+LEASE,
				fresh=loaded==nil,payload=if old then old.payload else nil}
		end)
		if not ok then
			active[key]=nil
			return nil,false,reason
		end
		session.ready=true
		return loaded,true
	end

	local function write(kind,id,data,final)
		local key=kind..":"..tostring(id)
		local session=active[key]
		if not session or not session.ready or session.closing then return false,"inactive" end
		if session.busy and not final then return false,"pending" end
		session.closing=final
		-- A final write follows an in-flight autosave and prevents any
		-- subsequent autosave from queuing against this session.
		while session.busy do backend.pause(.05) end
		local payload,invalid
		if data~=nil then
			local valid,copy=pcall(snapshot,kind,data)
			if valid then
				payload=copy
			elseif not final then
				return false,"invalid"
			else
				-- Release an invalid final snapshot without writing it. The next
				-- server can still open the previous known-good checkpoint.
				invalid=true
			end
		elseif not final then
			return false,"missing"
		end
		session.busy=true
		local ok,reason=transact(key,id,function(old)
			if type(old)~="table" or old.version~=VERSION or old.kind~=kind then return nil,"schema" end
			if final and old.closedBy==session.token then return nil,"committed" end
			if old.owner~=session.token then return nil,"lost" end
			local row={version=VERSION,kind=kind,payload=payload or old.payload}
			row.fresh=row.payload==nil
			if final then row.closedBy=session.token
			else row.owner=session.token row.expires=backend.now()+LEASE end
			return row
		end)
		session.busy=false
		if (final or reason=="lost") and active[key]==session then active[key]=nil end
		if invalid then return false,"invalid" end
		return ok,reason
	end
	function api:save(kind,id,data)
		return write(kind,id,data,false)
	end
	function api:release(kind,id,data)
		return write(kind,id,data,true)
	end
	return api
end
