-- Build each species once. Branches, shoots and every crown are solid
-- three-dimensional geometry. The trees keep their orientation in the wind.
local C=require(script.Parent.Craft)
local pine=require(script.Parent.Pine)
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local up=V(0,1,0)
local tau=2*math.pi
local AS=game:GetService("AssetService")
local Grove={}
local function radial(a)
	return V(math.cos(a),0,math.sin(a))
end
local function broadleaf(rng,stem,tuft,birch)
	local function range(lo,hi) return rng:NextNumber(lo,hi) end
	local bark=if birch then "C7C4AF" else "69533E"
	local palette=if birch then {"5F722C","798C3F","92A043","A8B359"} else {"405226","53682F","6B7F36","899642"}
	local function brush(at,dir,span)
		local size=span*range(.75,1.15)
		local radius=if birch then V(.82,1.44,.73) else V(1,.62,.89)
		local tilt=if birch then .25 else range(-.36,.33)
		tuft(at,radius*size,palette[1],dir,tilt)
		for j=1,if birch then 3 else 4 do
			local a=dir+j*2.39
			local side=radial(a)
			local f=range(.46,.79)
			local p=at+(side*range(.56,.94)+up*range(-.28,.72))*radius*size
			tuft(p,radius*size*f,palette[if p.Y<at.Y then 2 else rng:NextInteger(2,4)],-a,tilt+range(-.25,.25))
		end
	end
	local prev=V(0,-2,0)
	local wide=if birch then .86 else 1.94
	local trunk={}
	for j=1,10 do
		local y=j*4.43
		local b=V(.85*math.sin(y*.21),y,math.sin(y*.27)*.73)
		local r=wide*(1.015-.091*j)
		stem(prev,b,if j==1 then wide*1.52 else wide*(1.125-.091*j),r,bark,8)
		if birch then
			stem(prev:Lerp(b,.55),prev:Lerp(b,.64),r*1.13,r*1.1,"50483F",7)
		end
		trunk[j]=b prev=b
	end
	for i=1,6 do
		local n=radial(i*2.4)
		stem(trunk[1]*.55,n*wide*2-up*.65,wide*.57,.28,"584738",5)
	end
	local limbs=if birch then 12 else 15
	for j=1,limbs do
		local dir=j*2.4+range(-.27,.27)
		local side=radial(dir)
		local t=(j-1)/limbs
		local origin=trunk[2+math.floor(t*8)]
		local span=(if birch then 8 else 19.2)*range(.87,1.28)*math.sqrt(1-t*.87)
		local elbow=origin+side*span*.44+radial(dir+1.57)*range(-1.85,1.9)+up*range(2,5)
		local endPt=elbow+side*span*.52+up*range(2,6)
		local r=wide*(.49-.31*t)
		stem(origin,elbow,r,r*.75,bark,6)
		stem(elbow,endPt,r*.78,r*.27,bark,5)
		brush(endPt+up*1.3,dir,if birch then 3.28 else 5.38)
		local fork=elbow+radial(dir+1.12)*span*.37+up*range(4.7,8)
		stem(elbow,fork,r*.51,.17,bark,5)
		brush(fork,dir+1,if birch then 2.56 else 4.65)
	end
	brush(prev,1,if birch then 3.4 else 6)
end

local function build(kind)
	local mesh=assert(AS:CreateEditableMesh(),"Tree geometry allocation")
	local simple=kind==4
	local rng=Random.new(8902+kind)
	local detail=Random.new(kind*911)
	local colors={}
	local function shade(hex,k)
		local n=math.floor(k*14+.5)
		local key=hex..n
		if colors[key] then return colors[key] end
		local rgb=Color3.fromHex(hex)
		local f=n/14
		local foliage=rgb.G>rgb.R
		local c=mesh:AddColor(Color3.new(rgb.R*f,rgb.G*f*(if foliage then 1.31 else 1),rgb.B*f),1)
		colors[key]=c
		return c
	end
	local normals={}
	local function point(p,hex,d,normal)
		local id
		if normal then
			local key=math.round(normal.X*9)*1024+math.round(normal.Z*9)*32+math.round(normal.Y*9)
			if not normals[key] then normals[key]=mesh:AddNormal(normal) end
			id=normals[key]
		else id=mesh:AddNormal() end
		return {mesh:AddVertex(p),shade(hex,d),id}
	end
	local function tri(a,b,c)
		local f=mesh:AddTriangle(a[1],b[1],c[1])
		mesh:SetFaceColors(f,{a[2],b[2],c[2]})
		mesh:SetFaceNormals(f,{a[3],b[3],c[3]})
	end
	local function connect(bottom,top)
		for j=1,#bottom do
			local k=j%#bottom+1
			tri(bottom[j],top[j],top[k])
			tri(bottom[j],top[k],bottom[k])
		end
	end
	local function stem(a,b,r,s,hex,n)
		local d=(b-a).Unit
		local u=d:Cross(if math.abs(d.X)<.76 then Vector3.xAxis else up).Unit
		local v=u:Cross(d)
		local bottom,top={},{}
		for j=1,n do
			local phi=tau*j/n
			local ax=u*math.cos(phi)+v*math.sin(phi)
			local k=detail:NextNumber(.74,1.11)
			bottom[j]=point(a+ax*r,hex,k)
			top[j]=point(b+ax*s,hex,k)
		end
		connect(bottom,top)
	end
	local function tuft(p,size,hex,yaw,tilt)
		local frame=F(p)*R(0,yaw,0)*R(0,0,tilt)
		local boost=if simple then 1.4 elseif kind==3 then 1.54 else 1.47
		-- An opaque crown core interspersed with many smaller sunlit
		-- sprays. Bias their normals upwards for transmitted skylight.
		local function leaf(d,tone)
			local pos=frame*(size*d)
			return point(pos,hex,tone*boost,(up*.68+(pos-p).Unit).Unit)
		end
		local base=leaf(-up*.65,.52)
		local tip=leaf(up*.78,.95)
		local a,b={},{}
		local n=if simple then 4 else 5
		for i=1,n do
			local angle=i*tau/n
			a[i]=leaf(radial(angle)*detail:NextNumber(.52,.84)-up*.32,.56)
			b[i]=leaf(radial(angle+.4)*detail:NextNumber(.59,.79)+up*.37,.78)
		end
		connect(a,b)
		for i=1,n do
			local j=i%n+1
			tri(base,a[i],a[j])
			tri(tip,b[j],b[i])
		end
		-- Each spray is a closed, irregular tetrahedron. There are no
		-- camera-facing surfaces or texture cutouts.
		local count=if simple then 7 elseif kind==3 then 12 else 11
		for i=1,count do
			local theta=i*2.4+detail:NextNumber(-.6,.6)
			local slope=detail:NextNumber(-.69,.92)
			local normal=radial(theta)*math.sqrt(1-slope*slope)+up*slope
			local side=radial(theta+math.pi/2)
			local tangent=side:Cross(normal)
			local tipHeight=detail:NextNumber(.88,1.29)
			local origin=normal*detail:NextNumber(.54,.87)
			local span=detail:NextNumber(.22,.47)
			local tint=detail:NextNumber(.71,1.13)+slope*.26
			local v1=leaf(origin-side*span-tangent*span*.44,tint*.74)
			local v2=leaf(origin+side*span-tangent*span*.36,tint*.88)
			local v3=leaf(origin+tangent*span,tint)
			local v4=leaf(normal*tipHeight+side*.17,tint*1.31)
			tri(v1,v2,v3)
			tri(v1,v4,v2)
			tri(v2,v4,v3)
			tri(v3,v4,v1)
		end
	end
	if kind==3 then
		pine(rng,stem,tuft)
	elseif simple then
		stem(-up*2,up*42,1.4,.4,"5F4A38",5)
		for j=1,19 do
			local a=j*2.4
			local width=(1-j/25)*10+2
			local p=up*(12+j*1.87)+radial(a)*width*.82
			tuft(p,V(width,width*.6+1.65,width*.82),if j<7 then "40532F" else "61743D",-a,.18)
		end
	else
		broadleaf(rng,stem,tuft,kind==2)
	end
	local center=mesh:GetCenter()
	for _,v in mesh:GetVertices() do mesh:SetPosition(v,mesh:GetPosition(v)-center) end
	local fixed=AS:CreateEditableMeshAsync(Content.fromObject(mesh),{FixedSize=true})
	mesh:Destroy()
	assert(fixed,"Static tree geometry allocation")
	local part=AS:CreateMeshPartAsync(Content.fromObject(fixed),{CollisionFidelity=Enum.CollisionFidelity.Box})
	part.Name=({"Field oak","Silver birch","Scots pine","Woodland"})[kind]
	part.Anchored=true part.CanCollide=false part.CanQuery=false part.CanTouch=false
	part.CastShadow=not simple part.Material=Enum.Material.LeafyGrass
	return {part=part,mesh=fixed,center=center}
end
function Grove.create()
	local types={}
	for _,kind in {4,1,2,3} do
		local ok,entry=pcall(build,kind)
		if ok then types[kind]=entry else warn("Tree geometry fallback",entry) types[kind]=types[4] end
	end
	return types
end
-- Studio's static editor and devices where editable meshes are unavailable.
function Grove.native(model,base,h,kind)
	local trunk=base.Position
	local leaf=Enum.Material.LeafyGrass
	local w=if kind==2 then .19 else .32
	C.rod(model,trunk-up*1.5,trunk+up*h*.76,h*.045,"635144",Enum.Material.Wood)
	for j=1,5 do
		local pos=base*(radial(j*2.4)*(h*w*.39)+up*(h*(.34+.1*j)))
		if kind~=4 then C.rod(model,trunk+up*h*.32,pos,h*.026,"5C4531",Enum.Material.Wood) end
		C.ball(model,V(h*w,h*.34,h*w),F(pos)*R(.23*j,0,.32),"586835",leaf)
	end
end
return Grove
