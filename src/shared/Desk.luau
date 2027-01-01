-- The outdoor bench and scale keep the original play bounds and height.
local C=require(script.Parent.Craft)
local Valley=require(script.Parent.Valley)
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local wood,metal=Enum.Material.Wood,Enum.Material.Metal
local umber,ivory="392C24","E3D8C0"
local function box(model,name,pose,w,h,d,color,material,solid)
	return C.part(model,name,V(w,h,d),pose,color,material,solid)
end
local function bench()
	local l=game:GetService("Lighting")
	l.ClockTime=15.4
	l.GeographicLatitude=14
	l.Brightness=3.14
	l.Ambient=Color3.fromRGB(90,91,99)
	l.OutdoorAmbient=Color3.fromRGB(118,123,136)
	l.GlobalShadows=true
	l.EnvironmentDiffuseScale=.65
	l.EnvironmentSpecularScale=.6
	l.ShadowSoftness=.26
	l.ExposureCompensation=-.04
	l.ColorShift_Top=Color3.fromRGB(255,217,180)
	l.ColorShift_Bottom=Color3.fromRGB(195,202,210)
	local function effect(kind,props,parent)
		parent=parent or l
		local fx=parent:FindFirstChildOfClass(kind) or Instance.new(kind)
		for k,v in pairs(props) do fx[k]=v end
		fx.Parent=parent
	end
	effect("ColorCorrectionEffect",{Saturation=-.08,Contrast=.055,Brightness=0,TintColor=Color3.fromRGB(255,251,244)})
	effect("BloomEffect",{Intensity=.065,Size=14,Threshold=1.83})
	effect("DepthOfFieldEffect",{FarIntensity=.11,FocusDistance=44,InFocusRadius=56,NearIntensity=0})
	effect("Atmosphere",{Density=.315,Offset=.18,Color=Color3.fromRGB(224,225,222),Decay=Color3.fromRGB(116,139,166),Haze=1.35,Glare=.18})
	effect("Clouds",{Cover=.23,Density=.5,Color=Color3.fromRGB(255,251,244)},workspace.Terrain)
	effect("Sky",{SunAngularSize=7,StarCount=0})
	workspace.GlobalWind=V(5,0,2)
	if workspace:FindFirstChild("DrawingDesk") then return end
	Valley.ground()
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
			box(model,"Oak edging",F(x,-.77,49*s),1230,1.52,.42,"735038",wood)
		end
		local off=1200*i+600
		box(model,"Inlaid ruler",F(off,.076,21),1200,.132,4.52,"B99561",wood)
		for _,s in {-1,1} do
			box(model,"Edging",F(off,.11,21+2.25*s),1200,.082,.08,"725539",metal)
		end
	end
	for _,s in {-1,1} do barrier(F(1800+1844*s,35,0),.35,98) end
	local spawn=Instance.new("SpawnLocation")
	spawn.Anchored=true spawn.Duration=0
	spawn.Transparency=1 spawn.CanCollide=false spawn.CanTouch=false spawn.CanQuery=false
	spawn.Size=V(2,.2,2) spawn.Position=V(-2.5,.07,14) spawn.Parent=model
	model.Parent=workspace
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
	if preview or not game:GetService("RunService"):IsClient() then bench() end
	if not preview and not game:GetService("RunService"):IsClient() then return end
	local root=workspace
	if preview then root=workspace:FindFirstChild("EditorPreview") or C.model(workspace,"EditorPreview") end
	local old=root:FindFirstChild("Desk details")
	if old then old:Destroy() end
	local detail=C.model(root,"Desk details")
	local ticks=pool(detail,marks,3,72,49)
	local landscape=Valley.build(detail,preview)
	local function update(x)
		ticks(x)
		landscape(x)
	end
	update(0)
	return update
end
