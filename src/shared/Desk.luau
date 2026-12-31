-- Fixed millwork and a travelling set of detailed bays for a 3,600 stud shop.
local C=require(script.Parent.Craft)
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local wood,metal,plaster=Enum.Material.Wood,Enum.Material.Metal,Enum.Material.Plaster
local oak,umber,honey,ivory="775138","392C24","B88852","E3D8C0"
local painted,ink,brass="4A5149","292D2B","BF975E"
local function box(model,name,pose,w,h,d,color,material,solid)
	local p=C.part(model,name,V(w,h,d),pose,color,material,solid)
	return p
end
local function room()
	local l=game:GetService("Lighting")
	l.ClockTime=13.8
	l.GeographicLatitude=-31
	l.Brightness=3.55
	l.Ambient=Color3.fromRGB(127,130,138)
	l.OutdoorAmbient=Color3.fromRGB(142,147,157)
	l.GlobalShadows=true
	l.EnvironmentDiffuseScale=.69
	l.EnvironmentSpecularScale=.73
	l.ShadowSoftness=.25
	l.ExposureCompensation=.27
	l.ColorShift_Top=Color3.fromRGB(255,215,164)
	l.ColorShift_Bottom=Color3.fromRGB(206,184,147)
	local function effect(kind,props)
		local fx=l:FindFirstChild(kind) or Instance.new(kind)
		for k,v in pairs(props) do fx[k]=v end
		fx.Parent=l
	end
	effect("ColorCorrectionEffect",{Saturation=-.10,Contrast=.045,Brightness=.012,TintColor=Color3.fromRGB(255,249,239)})
	effect("BloomEffect",{Intensity=.19,Size=28,Threshold=1.36})
	effect("DepthOfFieldEffect",{FarIntensity=.17,FocusDistance=22,InFocusRadius=24,NearIntensity=.05})
	effect("Atmosphere",{Density=.314,Offset=.18,Color=Color3.fromRGB(212,209,196),Decay=Color3.fromRGB(149,143,133),Haze=1.72,Glare=.15})
	if workspace:FindFirstChild("DrawingDesk") then return end
	local model=C.model(nil,"DrawingDesk")
	local function barrier(pose,w,d)
		local p=box(model,"Boundary",pose,w,75,d,ivory,nil,true)
		p.Transparency=1 p.CastShadow=false p.CanQuery=true
	end
	for i=0,2 do
		local x=570+1230*i
		box(model,"Underframe",F(x,-2.36,0),1230,3.8,98,umber,wood,true)
		for j=-3,3 do
			box(model,"Plank",F(x,-.25,14*j),1230,.5,13.964,"895C3E",wood,true)
		end
		for _,s in {-1,1} do
			barrier(F(x,35,s*46),1230,.35)
			box(model,"Skirting",F(x,-.57,52*s),1230,14.4,1.8,"494339",wood)
			box(model,"Cornice",F(x,62,52*s),1230,20,2.2,"B4ADA0",plaster)
			box(model,"Trim",F(x,5.4,50.7*s),1230,.71,1.16,umber,wood)
		end
		box(model,"Ceiling",F(x,70,0),1230,3.2,107,"797364",wood)
		box(model,"Wall",F(x,29,52),1230,46,2,"8F9289",plaster)
		box(model,"Panel",F(x,13,50.56),1230,14.3,.94,painted,wood)
		box(model,"Chair rail",F(x,20.1,50.04),1230,.8,1.85,umber,wood)
		local off=1200*i+600
		box(model,"Inlaid ruler",F(off,.076,21),1200,.132,4.52,"B99561",wood)
		for _,s in {-1,1} do
			box(model,"Edging",F(off,.11,21+2.25*s),1200,.082,.08,"725539",metal)
		end
	end
	-- Real window openings. Opaque piers and lintels cast the sun pattern.
	for i=0,19 do
		box(model,"Pier",F(101+180*i,29,-52),78,46,2.5,"B7A997",plaster)
	end
	for _,s in {-1,1} do
		local x=1800+1845*s
		barrier(F(x-s,35,0),.35,98)
		box(model,"End wall",F(x+s,36,0),2,90,104,"978F7F",plaster)
		box(model,"Wainscot",F(x-.7*s,4,0),1.5,17,103,painted,wood)
		box(model,"Rail",F(x-1.6*s,12.58,0),2,1.24,103,oak,wood)
	end
	local spawn=Instance.new("SpawnLocation")
	spawn.Anchored=true spawn.Duration=0
	spawn.Transparency=1 spawn.CanCollide=false spawn.CanTouch=false spawn.CanQuery=false
	spawn.Size=V(2,.2,2) spawn.Position=V(-2.5,.07,14) spawn.Parent=model
	model.Parent=workspace
end

local function millwork(m,x)
	local function beam(y,z,w,h,d,col,mat,dx)
		return box(m,"Moulding",F(x+(dx or 0),y,z),w,h,d,col,mat)
	end
	for _,s in {-1,1} do
		beam(29,-51,2.2,48.5,3.7,umber,wood,51*s)
		beam(29,-49.7,.58,48.1,1.67,honey,wood,51.25*s)
		beam(29,-50,1.11,45.4,2.11,ivory,wood,49.5*s)
		beam(29+23.1*s,-51,104.1,2.25,3,oak,wood)
		beam(29+22.1*s,-50,100,.87,2,ivory,wood)
	end
	beam(6,-49.1,108,1.18,7.2,oak,wood)
	beam(5.3,-46.6,107,.36,1.88,umber,wood)
	for j=-2,2 do
		beam(29,-50.55,.84,44.1,1.38,ink,metal,j*16.5)
		beam(29,-49.8,.22,44.1,.18,brass,metal,j*16.5-.22)
	end
	for _,y in {20.4,36.64} do
		beam(y,-50.17,99,.8,1.94,ink,metal)
		beam(y+.3,-49.1,99,.11,.21,"90816B",metal)
	end
	-- Tilted oak blinds at the top of the window, with woven draw cords.
	for j=0,5 do
		box(m,"Blind",F(x,51-j*1.23,-48)*R(-.38,0,0),99,.16,2.47,if j%2==0 then "745439" else "624733",wood)
	end
	for _,d in {-44,-17,17,44} do beam(48,-46.96,.14,7.51,.15,"574431",nil,d) end
	for _,dx in {-40,11,62,115} do
		beam(64,0,2.4,9,104,"453328",wood,dx-11)
		beam(59.3,0,3.2,.92,104,"35271C",wood,dx-11)
	end
end

local function cabinet(m,x,z)
	local frame=F(x,0,z)*R(0,if z>0 then math.pi else 0,0)
	local function slab(x,y,z,w,h,d,c,mat)
		return box(m,"Cabinet",frame*F(x,y,z),w,h,d,c,mat or wood)
	end
	slab(0,23,0,60,46,1.3,"362B23")
	for _,u in {-29.5,0,29.5} do slab(u,23,5,1.22,46,11,umber) end
	for i=0,4 do
		slab(0,11*i+1,5,60,.92,11,oak)
		slab(0,11*i+1,10.48,60,.41,.38,"BC9260")
	end
	for j=-2,1 do
		local dx=j*14.5+7.25
		for i=1,3 do
			slab(dx,i*5.49-1.8,8,13.84,5.31,4,if i%2==0 then "7B5B41" else "694932")
			slab(dx,i*5.49-1.4,10.15,3.94,1.85,.3,brass,metal)
			slab(dx,i*5.49-1.4,10.32,3.2,1.25,.1,ivory)
			slab(dx,i*5.49-2.95,10.66,4.01,.41,1.33,"504330",metal)
		end
	end
	local colors={"49372F","483F39","484E45","794732","B39B69","495552","665040"}
	for s=1,2 do
		for i=1,15 do
			local h=6.25+3.45*math.noise(i*8.15,s*.78)
			local dx=i*2.88-27.5
			slab(dx,12+11*s+h/2,4.75,2.77,h,7.8,colors[(i+2*s)%7+1],Enum.Material.Leather)
			slab(dx,13+11*s,8.7,2.62,.19,.12,brass,metal)
		end
	end
end
local function bay(seed)
	local m=C.model(nil,"Millwork")
	millwork(m,11)
	cabinet(m,101,-49)
	if seed%2==1 then cabinet(m,45,49) end
	for i=0,8 do
		box(m,"Panel",F(20*i-40,13,49.72),.65,14.3,1.21,"383D37",wood)
	end
	local plaque=box(m,"Distance",F(71,32,-50.15),13,5.9,.61,ink,metal)
	local label=C.label(plaque,"","A19784",Enum.NormalId.Back,18)
	label.Parent.LightInfluence=.78
	m.WorldPivot=F()
	return m,function(i) label.Text=tostring(i*50).." м" end
end
local function marks()
	local m=C.model(nil,"Graduations")
	local labels={}
	for k=0,19 do
		local h=if k%5==0 then 1.91 else 1.02
		box(m,"Tick",F(k*3.6,.16,18.9+h/2),if k%5==0 then .135 else .074,.035,h,umber).CastShadow=false
		if k%5==0 then
			local p=box(m,"Stamp",F(k*3.6,.158,21.97)*R(-math.pi/2,0,0),5,1.76,.022,ivory)
			p.Transparency=1
			local label=C.label(p,"0","33291F",Enum.NormalId.Back,30)
			label.Parent.MaxDistance=108 label.Parent.LightInfluence=.82
			labels[k]=label
		end
	end
	m.WorldPivot=F()
	return m,function(i) for k,lab in pairs(labels) do lab.Text=tostring(i*20+k) end end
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
	if preview or not game:GetService("RunService"):IsClient() then room() end
	if not preview and not game:GetService("RunService"):IsClient() then return end
	local root=workspace
	if preview then root=workspace:FindFirstChild("EditorPreview") or C.model(workspace,"EditorPreview") end
	local old=root:FindFirstChild("Desk details")
	if old then old:Destroy() end
	local detail=C.model(root,"Desk details")
	local props=C.model(detail,"Stationery")
	require(script.Parent.Fittings)(props)
	props.WorldPivot=F()
	local bays=pool(detail,bay,3,180,20)
	local ticks=pool(detail,marks,3,72,49)
	local last
	local function update(x)
		bays(x) ticks(x)
		local i=math.clamp(math.floor((x+44)/180),0,19)
		if i~=last then
			props:PivotTo(F(i*180,0,0))
			last=i
		end
	end
	update(0)
	return update
end
