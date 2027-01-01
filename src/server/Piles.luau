-- Each list belongs to one player. Keep one material per deposit, compact
-- like piles when full, never evict unpaid items. Credits stay on the server.
return function(E,L)
	local api={}
	local function spot(list,stations,x,sign)
		for _,z in ipairs({12.5,16.2,19.8,23.5,27.2,30.9,34.6}) do
			local function free(px)
				for _,s in pairs(stations) do
					if E.inside(s,px,z*sign) then return false end
				end
				for _,p in ipairs(list) do
					if math.abs(p.x-px)<3.35 and math.abs(p.z-z*sign)<3.35 then return false end
				end
				return true
			end
			-- The clear lanes run along both sides of the pencil.
			for _,dx in ipairs({0,-3.6,3.6,-7.2,7.2}) do
				if free(x+dx) then return x+dx,z*sign end
			end
			if z>=23 then break end
		end
		for i=3,40 do
			local px=x+3.6*i*(if x<1800 then 1 else -1)
			local clear=true
			for _,s in pairs(stations) do if E.inside(s,px,12.5*sign) then clear=false end end
			for _,p in ipairs(list) do if math.abs(p.x-px)<3.35 then clear=false end end
			if clear then return px,12.5*sign end
		end
		error("No free pile position")
	end
	function api.add(list,stations,x,sign,k,n,now)
		local best,d=nil,9
		for _,p in ipairs(list) do
			local dist=math.abs(p.x-x)
			if p.key==k and p.z*sign>0 and dist<d then best,d=p,dist end
		end
		if best then
			best.counts[k]+=n
			return best
		end
		if #list>=E.maxPiles then
			local a,b,distance=nil,nil,math.huge
			for i,p in ipairs(list) do
				for j=i+1,#list do
					local q=list[j]
					if q.key==p.key and q.z*p.z>0 and math.abs(p.x-q.x)<distance then
						a,b,distance=p,j,math.abs(p.x-q.x)
					end
				end
			end
			a.counts[a.key]+=table.remove(list,b).counts[a.key]
		end
		local px,pz=spot(list,stations,x,sign)
		local p={x=px,z=pz,key=k,counts=E.empty(),ready=now+.65}
		p.counts[k]=n
		table.insert(list,p)
		return p
	end
	function api.pickup(list,data,pos,now)
		local nearest,d=nil,5.25^2
		if pos.Y>9 then return 0 end
		for i,p in ipairs(list) do
			local gap=(p.x-pos.X)^2+(p.z-pos.Z)^2
			if gap<d and p.ready<=now then nearest,d=i,gap end
		end
		if not nearest then return 0 end
		local p=list[nearest]
		local q=L.collect(data,p.counts)
		if E.count(p.counts)==0 then table.remove(list,nearest) end
		return q,true
	end
	return api
end
