-- Ballistic fragments are decoration. Only the server pile ids can be collected.
local Mesh=require(script.Parent.Mesh)
local Craft=require(game:GetService("ReplicatedStorage").Pencil.Craft)
local V,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
local order={"Wood","Paint","Graphite","Gold"}
local function piece(kind,where,parent,scale)
	local p=Mesh.clone(kind,parent,where,scale)
	p.CastShadow=true
	return p
end
return function()
	local group=Craft.model(workspace,"Shavings")
	local piles,flight={},{}
	local rng=Random.new()
	local highlight=Instance.new("Highlight")
	highlight.FillTransparency=.80
	highlight.FillColor=Color3.fromRGB(255,200,83)
	highlight.OutlineColor=Color3.fromRGB(255,233,165)
	highlight.DepthMode=Enum.HighlightDepthMode.Occluded
	highlight.Enabled=false
	highlight.Parent=group
	for _,kind in ipairs(order) do Mesh.clone(kind,nil,cf()):Destroy() end
	local api={}
	function api:target(id)
		highlight.Adornee=piles[id] and piles[id].m or nil
		highlight.Enabled=highlight.Adornee~=nil
	end
	function api:sync(list)
		local keep={}
		for _,p in ipairs(list) do
			local id=p.id
			keep[id]=true
			local rec=piles[id] or {m=Craft.model(group,"Pile "..id),pieces={}}
			piles[id]=rec
			local n=0
			for _,k in ipairs(order) do
				local qty=p.counts[k]
				local total=if qty==0 then 0 else math.clamp(math.ceil(math.sqrt(qty)*.72),1,if k=="Gold" then 3 else 11)
				local row=rec.pieces[k] or {}
				rec.pieces[k]=row
				while #row>total do table.remove(row):Destroy() end
				for j=1,total do
					n+=1
					local angle=n*2.39996+id
					local r=math.sqrt((n-1)%10)*.38
					local h=if k=="Graphite" then .17 else .275
					local pos=V(p.pos.X+math.cos(angle)*r,h+math.floor((n-1)/10)*.35,p.pos.Z+math.sin(angle)*r)
					local pose=cf(pos)*rot(.16*math.cos(n),angle,.25*math.sin(n))
					if not row[j] then row[j]=piece(k,pose,rec.m,if k=="Gold" then 1.28 else 1) end
					row[j]:PivotTo(pose)
				end
			end
		end
		for id,rec in pairs(piles) do
			if not keep[id] then rec.m:Destroy() piles[id]=nil end
		end
	end
	function api:burst(fx,origin)
		local count=0
		for _,kind in ipairs(order) do
			local qty=fx.counts[kind]
			for i=1,math.min(3,math.ceil(qty/5)) do
				if #flight>=30 then table.remove(flight,1).p:Destroy() end
				local finish=fx.deposit+V(rng:NextNumber(-.89,.89),0,rng:NextNumber(-.7,.7))
				local span=.36+math.sqrt(math.max(0,origin.Y)/50)+rng:NextNumber(-.1,.08)
				local g=V(0,-39,0)
				local v=(finish-origin)/span-g*(.5*span)
				local p=piece(kind,cf(origin),group,rng:NextNumber(.68,1.02))
				table.insert(flight,{p=p,origin=origin,g=g,v=v,t=-count*.025,span=span,spin=rng:NextNumber(-12,12)})
				count+=1
			end
		end
	end
	function api:step(dt)
		for i=#flight,1,-1 do
			local f=flight[i]
			f.t+=dt
			if f.t>=f.span then f.p:Destroy() table.remove(flight,i)
			else
				local t=math.max(f.t,0)
				f.p:PivotTo(cf(f.origin+f.v*t+.5*f.g*t*t)*rot(t*f.spin,7*t,11*t))
			end
		end
	end
	return api
end
