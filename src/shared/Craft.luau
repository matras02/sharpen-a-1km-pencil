-- Small constructors for the desk and the two travelling carts.
local C={}
local v,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
function C.model(parent,name)
	local m=Instance.new("Model")
	m.Name=name
	m.Parent=parent
	return m
end
function C.part(parent,name,size,pose,hex,mat,collide,shape)
	local p=Instance.new("Part")
	p.Name=name
	p.Size=size
	p.CFrame=pose
	p.Anchored=true
	p.CanCollide=collide==true
	p.CanQuery=collide==true
	p.CanTouch=false
	p.Material=mat or Enum.Material.SmoothPlastic
	p.Color=Color3.fromHex(hex)
	if shape then p.Shape=shape end
	p.TopSurface=Enum.SurfaceType.Smooth
	p.BottomSurface=Enum.SurfaceType.Smooth
	p.Parent=parent
	return p
end
function C.round(m,sz,pose,hex,mat)
	return C.part(m,"Turned",sz,pose,hex,mat,false,Enum.PartType.Cylinder)
end
function C.ball(m,sz,pose,hex,mat)
	return C.part(m,"Soft edge",sz,pose,hex,mat,false,Enum.PartType.Ball)
end
function C.rod(m,a,b,r,hex,mat)
	return C.round(m,v((a-b).Magnitude+r*.15,r,r),CFrame.lookAt((a+b)/2,b)*rot(0,math.pi/2,0),hex,mat)
end
function C.label(part,str,hex,side,pps)
	local surface=Instance.new("SurfaceGui")
	surface.Face=side or Enum.NormalId.Back
	surface.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud=pps or 44
	surface.LightInfluence=0.15
	surface.Parent=part
	local lab=Instance.new("TextLabel")
	lab.Size=UDim2.fromScale(.94,.82)
	lab.Position=UDim2.fromScale(.03,.09)
	lab.BackgroundTransparency=1
	lab.TextColor3=Color3.fromHex(hex)
	lab.TextScaled=true
	lab.Font=Enum.Font.GothamBold
	lab.Text=str
	lab.AutoLocalize=false
	lab.Parent=surface
	return lab
end
function C.clip(m,base,hex)
	local last=nil
	local function bend(x,z)
		local point=base*Vector3.new(x,0,z)
		if last then C.rod(m,last,point,.18,hex,Enum.Material.Metal) end
		last=point
	end
	bend(-.42,.65)
	for i=0,9 do local a=i*math.pi/9 bend(-.42*math.cos(a),-1.6-.42*math.sin(a)) end
	for i=0,11 do local a=i*math.pi/11 bend(-.18+.6*math.cos(a),1.65+.6*math.sin(a)) end
	for i=0,13 do local a=i*math.pi/13 bend(-.78*math.cos(a),-1.6-.78*math.sin(a)) end
	bend(.78,1.2)
end
return C
