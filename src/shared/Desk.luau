-- Fixed collision for the full kilometre. Each client carries a small pool
-- of architectural bays and ruler marks that follow their part of the desk.
local C=require(script.Parent.Craft)
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local wood,metal=Enum.Material.Wood,Enum.Material.Metal
local oak,umber,honey,ivory="A56743","684034","E7A858","FFEDC3"
local teal,ink,brass="337875","243F51","F1AB38"
local function box(model,name,pose,w,h,d,color,material,solid)
	return C.part(model,name,V(w,h,d),pose,color,material,solid)
end
local function room()
	local light=game:GetService("Lighting")
	light.ClockTime=13.2
	light.GeographicLatitude=42
	light.Brightness=1.96
	light.Ambient=Color3.fromRGB(142,140,146)
	light.OutdoorAmbient=Color3.fromRGB(163,164,168)
	light.GlobalShadows=true
	light.EnvironmentDiffuseScale=.39
	light.EnvironmentSpecularScale=.35
	light.ShadowSoftness=.3
	light.ExposureCompensation=-.04
	light.ColorShift_Top=Color3.fromRGB(255,235,216)
	if workspace:FindFirstChild("DrawingDesk") then return end
	local model=C.model(nil,"DrawingDesk")
	local function barrier(pose,w,d)
		local p=box(model,"Boundary",pose,w,75,d,ivory,nil,true)
		p.Transparency=1 p.CastShadow=false
	end
	-- Three lengths below the part size limit. Seven continuous maple planks
	-- lie on a solid base. The ruler and all scenery have no collision.
	for i=0,2 do
		local x=570+1230*i
		box(model,"Underframe",F(x,-2.36,0),1230,3.8,98,umber,wood,true)
		for j=-3,3 do
			box(model,"Maple",F(x,-.25,14*j),1230,.5,13.968,
				({"C18553","CC915B","C78E59","CD955E"})[j%4+1],wood,true)
		end
		for _,s in {-1,1} do
			barrier(F(x,35,s*46),1230,.35)
			box(model,"Paint",F(x,34,52*s),1230,92,1.8,"AECFCA")
			box(model,"Panelling",F(x,4,50.75*s),1230,17,.88,teal,wood)
			box(model,"Rail",F(x,12.5,50*s),1230,1.15,1.5,"215052")
			box(model,"Ledge",F(x,13.24,49.83*s),1230,.48,2,honey,wood)
		end
		local off=1200*i+600
		box(model,"Boxwood rule",F(off,.043,21),1200,.085,6.35,"F8C660",wood)
		for _,s in {-1,1} do
			box(model,"Rule trim",F(off,.053,21+3.1*s),1200,.121,.155,umber)
		end
	end
	for _,s in {-1,1} do
		local x=1800+1845*s
		barrier(F(x-s,35,0),.35,98)
		box(model,"End wall",F(x+s,36,0),2,90,104,"E1CCA8")
		box(model,"Wainscot",F(x-.7*s,4,0),1.5,17,103,teal,wood)
		box(model,"Rail",F(x-1.6*s,12.58,0),2,1.24,103,honey,wood)
		box(model,"Capped rule",F(1800+1800.9*s,.065,21),1.82,.13,6.35,brass,metal)
	end
	local spawn=Instance.new("SpawnLocation")
	spawn.Anchored=true spawn.Duration=0
	spawn.Transparency=1 spawn.CanCollide=false spawn.CanTouch=false spawn.CanQuery=false
	spawn.Size=V(2,.2,2) spawn.Position=V(-6,.07,14) spawn.Parent=model
	model.Parent=workspace
end

local function window(m,pose)
	local function frame(x,y,z,w,h,d,color,material)
		return box(m,"Sash",pose*F(x,y,z),w,h,d,color,material)
	end
	-- A recessed pale sky, angular treetops and soft geometric cloud banks.
	local sky=frame(0,29,0,66,34,.5,"A9DBEE")
	sky.CastShadow=false
	for i=-1,1 do
		frame(16*i,35+math.sin(i*3.6)*5,.48,13,2.1,.42,"F2F9EB").CastShadow=false
		frame(16*i+1,36.3+math.sin(i*3.6)*5,.48,6.8,1.4,.42,"F2F9EB").CastShadow=false
	end
	for j=-3,3 do
		local at=pose*F(8.76*j,14+3*math.sin(1.7*j),.94)*R(0,0,.65-.13*(j%3))
		box(m,"Canopy",at,10,10,.74,({"8FBF7A","B7CF76","72B497"})[j%3+1]).CastShadow=false
	end
	for _,s in {-1,1} do
		frame(33*s,29,1.29,2.2,36.6,3.4,oak,wood)
		frame(31.6*s,29,1.35,.8,34.2,2.5,ivory)
		frame(0,29+17.45*s,1.66,68.3,1.84,3.85,oak,wood)
	end
	for j=-1,1 do frame(15.7*j,29,1.97,if j==0 then 1.66 else .82,33.3,1.02,ivory) end
	frame(0,31,2,63.4,1.03,1.21,ivory)
	frame(0,12.3,3.6,69,1.03,7.5,honey,wood)
end

local function plant(m,base)
	local function pot(y,h,d,color)
		C.round(m,V(h,d,d),base*F(0,y,0)*R(0,0,math.pi/2),color)
	end
	pot(3.84,7.68,9.3,"C75B38")
	pot(7.23,1.88,10.48,"F68648")
	pot(8.2,.15,9.04,"674131")
	pot(4.64,.62,9.4,"FBD082")
	for j=1,8 do
		local h=9+2*(j%4)
		local leaf=Instance.new("WedgePart")
		leaf.Name="Leaf"
		leaf.Size=V(.65,5,h)
		leaf.CFrame=base*F(0,7.82,0)*R(0,2.4*j,0)*R(-.38-.146*j,0,0)*F(0,0,.5*h)
		leaf.Color=Color3.fromHex(({"449869","8BC557","579D48","ABC853"})[j%4+1])
		leaf.Anchored=true leaf.CanTouch=false leaf.CanCollide=false leaf.CanQuery=false
		leaf.Parent=m
	end
end

local colors={"D65B4C","1F8790","F7B44C","465F80","43A78A"}
local function cabinet(m,base,seed)
	local function b(x,y,z,w,h,d,col,mat)
		box(m,"Oak cabinet",base*F(x,y,z),w,h,d,col,mat)
	end
	b(0,17.4,0,40,35,2,umber,wood)
	for _,s in {-1,1} do b(19.2*s,17.65,4.52,1.6,35.35,9.04,oak,wood) end
	for _,y in {12.9,34.66} do b(0,y,4.49,41,1.35,9.6,honey,wood) end
	for j=-1,1 do
		b(12.1*j,6.11,4.5,11.86,11.9,8.35,oak,wood)
		b(12.1*j,8.4,8.74,5,2,.4,brass,metal)
		b(12.1*j,8.4,8.98,4.22,1.36,.15,ivory)
		b(12.1*j,4.7,9.24,4.15,1,1.55,umber,metal)
	end
	for j=-4,4 do
		local h=13+(j+seed)%4*1.72
		b(4*j,13.58+.5*h,4.54,3.89,h,7.84,colors[(j+seed)%5+1])
		b(4*j,16.76,8.5,3.9,.65,.14,ivory)
	end
end

local function notebooks(m,base,seed)
	for i=0,2 do
		local cover=colors[(i+seed)%5+1]
		local q=base*F(0,i*3.02,0)*R(0,.08*i-.06,0)
		box(m,"Paper",q*F(0,1.5,0),21,2.56,13.6,ivory)
		for _,y in {.115,2.885} do box(m,"Cloth",q*F(0,y,0),21.84,.23,14.4,cover) end
		box(m,"Spine",q*F(-10.68,1.5,0),.83,2.89,14.42,cover)
		box(m,"Bookmark",q*F(7.5,1.5,0),1.04,3.04,14.5,ink)
	end
end

local function bay(seed)
	local m=C.model(nil,"Studio bay")
	window(m,F(24,0,-49.56))
	plant(m,F(6,0,-36))
	notebooks(m,F(31,0,-32)*R(0,-.17,0),seed)
	cabinet(m,F(85,0,-48.9),seed)
	window(m,F(84,0,49.56)*R(0,math.pi,0))
	cabinet(m,F(1,0,48.9)*R(0,math.pi,0),seed+2)
	-- The cabinet and books sit beyond the player's walking lanes.
	-- A large pennant is visible above the shaft when approaching a milestone.
	box(m,"Post",F(0,12.6,-25),.57,25.2,.57,ink,metal)
	box(m,"Top",F(0,25.56,-25),1.12,1.12,1.12,brass,metal)
	local flag=box(m,"Pennant",F(-6.48,21.14,-25)*R(0,-.23,0),13,6,.47,"207465")
	local number=C.label(flag,"0 м",ivory,Enum.NormalId.Back,16)
	local back=C.label(flag,"0 м",ivory,Enum.NormalId.Front,16)
	m.WorldPivot=F()
	return m,function(i)
		local label=if i==20 then "1 КМ" else tostring(i*50).." м"
		number.Text=label back.Text=label
		flag.Color=Color3.fromHex(if i==20 then "D44539" elseif i%2==0 then "207465" else "BA5140")
	end
end

-- One tile spans exactly twenty metres. Labels are oriented towards the
-- player's starting side and use integer distances even at a tile boundary.
local function marks()
	local m=C.model(nil,"Graduations")
	local labels={}
	for k=0,19 do
		local h=if k%5==0 then 3.04 else 1.48
		local tick=box(m,"Tick",F(k*3.6,.107,18+h/2),if k%5==0 then .19 else .114,.044,h,ink)
		tick.CastShadow=false
		if k%5==0 then
			local p=box(m,"Stamp",F(k*3.6,.107,22.37)*R(-math.pi/2,0,0),7.8,2.37,.022,ivory)
			p.Transparency=1
			local label=C.label(p,"0",ink,Enum.NormalId.Back,22)
			label.Parent.MaxDistance=125
			labels[k]=label
		end
	end
	m.WorldPivot=F()
	return m,function(i)
		for k,lab in pairs(labels) do lab.Text=tostring(i*20+k) end
	end
end

local function pool(parent,make,count,pitch,last)
	local slots={}
	for index=1,count do
		local group,rename=make(index)
		slots[index]={model=group,rename=rename}
	end
	local previous
	return function(x)
		local first=math.clamp(math.floor(x/pitch)-(count-1)//2,0,last-count+1)
		if previous==first then return end
		previous=first
		for i=first,first+count-1 do
			local slot=slots[i%count+1]
			if slot.index~=i then
				slot.index=i slot.rename(i)
				slot.model:PivotTo(F(i*pitch,0,0))
				slot.model.Parent=parent
			end
		end
	end
end

return function(preview)
	local client=game:GetService("RunService"):IsClient()
	if preview or not client then room() end
	if not client and not preview then return end
	local root=workspace
	if preview then root=workspace:FindFirstChild("EditorPreview") or C.model(workspace,"EditorPreview") end
	local old=root:FindFirstChild("Desk details")
	if old then old:Destroy() end
	local detail=C.model(root,"Desk details")
	local bays=pool(detail,bay,3,180,20)
	local ticks=pool(detail,marks,3,72,49)
	local function update(x)
		bays(x) ticks(x)
	end
	update(0)
	return update
end
