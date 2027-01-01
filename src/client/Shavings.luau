-- Paper-thin curled strips with a stripe of lacquer. Recycle a finite pool;
-- only airborne debris is stepped. No contacts or physics replication.
local Mesh=require(script.Parent.Mesh)
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local function curl(paint)
	local data={v={},f={},c=if paint then {0x162B22,0x31795E,0x68A183,0x214937}
		else {0xAE7540,0xDDB587,0xF4D6A9,0xE2B284}}
	for i=0,15 do
		local t=i*.53
		local radius=.11+.34*i/15
		for j,w in ipairs({-.29,.17,.28}) do
			local p=V(w+.018*i-.14,radius*math.cos(t),radius*math.sin(t))
			table.insert(data.v,p.X) table.insert(data.v,p.Y) table.insert(data.v,p.Z)
			if i>0 and j>1 then
				local n=i*3+j
				local k=if j==3 then 4 elseif i%4==0 then 3 else 2
				for _,ix in ipairs({n-4,n-3,n,k,n-4,n,n-1,k,n,n-3,n-4,1,n-1,n,n-4,1}) do
					table.insert(data.f,ix)
				end
			end
		end
	end
	return Mesh.build(data,"Wood curl")
end

return function(parent)
	local api={meshes={}}
	local folder=Instance.new("Folder")
	folder.Name="Shavings" folder.Parent=parent
	local proto={}
	for _,key in {"Wood","Paint"} do
		proto[key],api.meshes[key]=curl(key=="Paint")
		proto[key].Name=key
		proto[key].CastShadow=false
	end
	for _,key in {"Graphite","Gold"} do
		local p=Instance.new("WedgePart")
		p.Name=key p.Size=V(.38,.31,.8)
		p.Color=if key=="Gold" then Color3.fromHex("FFBE32") else Color3.new(0,0,0)
		p.Material=if key=="Gold" then Enum.Material.Metal else Enum.Material.SmoothPlastic
		p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
		proto[key]=p
	end
	local piles={}
	local names={Wood="Дерево",Graphite="Графит",Paint="Краска",Gold="Золото"}
	local function heap(key,i)
		local m=Instance.new("Model")
		m.Name="Pile "..key
		local rng=Random.new(i*91)
		for j=1,10 do
			local p=proto[key]:Clone()
			local angle=j*2.39
			local r=math.sqrt(j/10)*1.17
			p.Size*=rng:NextNumber(.74,1.22)
			p.CFrame=F(math.cos(angle)*r,.34+.53*(1-r/1.2),math.sin(angle)*r)
				*R(rng:NextNumber(-.75,.75),angle,rng:NextNumber(-.52,.52))
			p.Parent=m
		end
		local tag=Instance.new("BillboardGui")
		tag.Adornee=m:FindFirstChildWhichIsA("BasePart")
		tag.Size=UDim2.fromOffset(103,23)
		tag.StudsOffsetWorldSpace=V(0,.95,0)
		tag.MaxDistance=30 tag.Parent=m
		local label=Instance.new("TextLabel")
		label.BackgroundColor3=Color3.fromHex("18221F") label.BackgroundTransparency=.22
		label.BorderSizePixel=0 label.TextSize=13 label.Font=Enum.Font.GothamMedium
		label.TextColor3=Color3.fromHex("FFE2AA") label.Size=UDim2.fromScale(1,1) label.Parent=tag
		m.WorldPivot=F()
		return {key=key,model=m,label=label}
	end
	function api:piles(list)
		for i,p in ipairs(list) do
			local node=piles[i]
			if node and node.key~=p.key then node.model:Destroy() node=nil end
			if not node then node=heap(p.key,i) piles[i]=node end
			node.label.Text=names[p.key].."  ×"..p.counts[p.key]
			if node.x~=p.x or node.z~=p.z then
				node.x,node.z=p.x,p.z
				node.model:PivotTo(F(p.x,if math.abs(p.z-21)<3 then .17 else .05,p.z))
			end
			node.model.Parent=folder
		end
		for i=#piles,#list+1,-1 do piles[i].model:Destroy() piles[i]=nil end
	end
	local pool,index={},{}
	local rng=Random.new()
	for k,p in pairs(proto) do
		local a={}
		for i=1,if k=="Gold" then 3 else 14 do a[i]={p=p:Clone()} end
		pool[k]=a index[k]=0
	end
	function api:burst(pose,key,target)
		for _=1,2 do
			index[key]=index[key]%#pool[key]+1
			local d=pool[key][index[key]]
			local start=pose*V(-.5,.4,rng:NextNumber(-.55,.55))
			local dest=target or V(start.X,.32,if start.Z<0 then -12.5 else 12.5)
			d.start=start d.goal=dest+V(rng:NextNumber(-.74,.74),0,rng:NextNumber(-.64,.64))
			d.spin=rng:NextNumber(4,12)
			d.time=0 d.p.CFrame=F(start) d.p.Parent=folder
		end
	end
	function api:step(dt)
		for _,a in pairs(pool) do
			for _,d in ipairs(a) do
				if not d.time then continue end
				d.time+=dt
				local u=d.time/.64
				if u>=1 then d.p.Parent=nil d.time=nil continue end
				local pos=d.start:Lerp(d.goal,u)+V(0,(6+d.start.Y)*u*(1-u),0)
				d.p.CFrame=F(pos)*R(d.spin*u,u*5,u*4)
			end
		end
	end
	return api
end
