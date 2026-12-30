-- Ballistic fragments are decoration. Only the server pile ids can be collected.
local Mesh=require(script.Parent.Mesh)
local Craft=require(game:GetService("ReplicatedStorage").Pencil.Craft)
local V,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
local order={"Wood","Paint","Graphite","Gold"}
local black=Color3.new(0,0,0)
local fill=Color3.fromRGB(255,200,83)
local outline=Color3.fromRGB(255,233,165)
local gravity=V(0,-39,0)
local function piece(kind,where,parent,scale)
	local p=Mesh.clone(kind,parent,where,scale)
	if kind=="Graphite" then
		-- Zero emission on an unlit material keeps the facets black under the desk lights.
		p.Color=black
		p.Material=Enum.Material.Neon
		p.Reflectance=0
	end
	p.CastShadow=true
	return p
end
return function()
	local group=Craft.model(workspace,"Shavings")
	local piles,flight={},{}
	local rng=Random.new()
	local highlight=Instance.new("Highlight")
	highlight.DepthMode=Enum.HighlightDepthMode.Occluded
	highlight.Enabled=false
	highlight.Parent=group
	for _,kind in ipairs(order) do Mesh.clone(kind,nil,cf()):Destroy() end
	local api={}
	local selected
	function api:target(id)
		local rec=piles[id]
		if selected==rec then return end
		selected=rec
		if rec then
			highlight.FillColor=if rec.graphite then black else fill
			highlight.FillTransparency=if rec.graphite then 1 else .8
			highlight.OutlineColor=if rec.graphite then black else outline
		end
		highlight.Adornee=rec and rec.m or nil
		highlight.Enabled=rec~=nil
	end
	function api:sync(list)
		local keep={}
		for _,p in ipairs(list) do
			local id=p.id
			keep[id]=true
			local rec=piles[id] or {m=Craft.model(group,"Pile "..id),pieces={},graphite=p.counts.Graphite>0}
			piles[id]=rec
			local n=0
			for _,k in ipairs(order) do
				local qty=p.counts[k]
				local total=if qty==0 then 0 else math.clamp(math.ceil(math.sqrt(qty)*.72),1,if k=="Gold" then 3 else 11)
				local row=rec.pieces[k] or {}
				rec.pieces[k]=row
				while #row>total do table.remove(row):Destroy() end
				-- Existing curls move only if an earlier row changed its visible size.
				local first=if row.offset==n and rec.pos==p.pos then #row+1 else 1
				row.offset=n
				for j=first,total do
					local index=n+j
					local angle=index*2.39996+id
					local r=math.sqrt((index-1)%10)*.38
					local h=if k=="Graphite" then .17 else .275
					local pos=V(p.pos.X+math.cos(angle)*r,h+math.floor((index-1)/10)*.35,p.pos.Z+math.sin(angle)*r)
					local pose=cf(pos)*rot(.16*math.cos(index),angle,.25*math.sin(index))
					if row[j] then row[j]:PivotTo(pose)
					else row[j]=piece(k,pose,rec.m,if k=="Gold" then 1.28 else 1) end
				end
				n+=total
			end
			rec.pos=p.pos
		end
		for id,rec in pairs(piles) do
			if not keep[id] then
				if selected==rec then self:target(nil) end
				rec.m:Destroy()
				piles[id]=nil
			end
		end
	end
	local function launch(kind,origin,v,span,scale,delay)
		if #flight>=30 then table.remove(flight,1).p:Destroy() end
		local p=piece(kind,cf(origin),group,scale)
		table.insert(flight,{p=p,origin=origin,v=v,t=-delay,span=span,spin=rng:NextNumber(-12,12)})
	end
	function api:burst(fx,origin)
		local count=0
		for _,kind in ipairs(order) do
			local qty=fx.counts[kind]
			for i=1,math.min(3,math.ceil(qty/5)) do
				local dest=if kind=="Graphite" and fx.lead then fx.lead else fx.deposit
				local finish=dest+V(rng:NextNumber(-.89,.89),0,rng:NextNumber(-.7,.7))
				local span=.36+math.sqrt(math.max(0,origin.Y)/50)+rng:NextNumber(-.1,.08)
				local v=(finish-origin)/span-gravity*(.5*span)
				launch(kind,origin,v,span,rng:NextNumber(.68,1.02),count*.025)
				count+=1
			end
		end
		local span=fx.collapse
		if span then
			-- A few flecks tumble out of the removed slice and vanish above the desk.
			local kind=if fx.counts.Graphite>0 then "Graphite" else "Wood"
			for i=1,6 do
				local x=span.x0+(span.x1-span.x0)*(i-.5)/6
				local side=if i%2==0 then -1 else 1
				local v=V(rng:NextNumber(-2,2),rng:NextNumber(0,3),side*rng:NextNumber(2,7))
				launch(kind,V(x,5.2,0),v,.45,rng:NextNumber(.45,.8),.012*i)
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
				f.p:PivotTo(cf(f.origin+f.v*t+.5*gravity*t*t)*rot(t*f.spin,7*t,11*t))
			end
		end
	end
	return api
end
