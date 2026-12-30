-- The joiner's studio. The shipped place contains the baked model, so this
-- builder also works in a clean Studio scene without rebuilding it at spawn.
return function()
	local C = require(script.Parent.Craft)
	local lighting = game:GetService("Lighting")
	local rgb = Color3.fromRGB
	lighting.ClockTime = 14.45
	lighting.GeographicLatitude = -34
	lighting.Brightness = 2.85
	lighting.Ambient = rgb(123, 119, 115)
	lighting.OutdoorAmbient = rgb(150, 152, 162)
	lighting.ColorShift_Top = rgb(125, 103, 87)
	lighting.EnvironmentDiffuseScale = .22
	lighting.EnvironmentSpecularScale = .64
	lighting.GlobalShadows = true
	lighting.ShadowSoftness = .4
	lighting.ExposureCompensation = .045
	lighting.FogColor = rgb(197, 210, 206)
	lighting.FogStart, lighting.FogEnd = 117, 438
	-- LightingStyle is a Studio setting, baked in the place, not writable in Play.
	if not game:GetService("RunService"):IsRunning() then
		lighting.LightingStyle = Enum.LightingStyle.Realistic
	end
	local grade = lighting:FindFirstChildOfClass("ColorGradingEffect")
	if grade then grade.TonemapperPreset = Enum.TonemapperPreset.Default end
	local bloom = lighting:FindFirstChildOfClass("BloomEffect")
	if bloom then
		bloom.Intensity, bloom.Size, bloom.Threshold = .12, 24, 1.65
	end
	if workspace:FindFirstChild("DrawingDesk") then return end

	local v, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
	local pi, half = math.pi, math.pi / 2
	local wood, metal, paint = Enum.Material.Wood, Enum.Material.Metal, Enum.Material.SmoothPlastic
	local plaster, linen, glow = Enum.Material.Concrete, Enum.Material.Fabric, Enum.Material.Neon
	local walnut, oak, ash, black = "573829", "98603B", "CD995E", "24262A"
	local green, enamel, brass, page = "253C38", "22564D", "C4914C", "F1DEC0"
	local wallTone, trim = "CEC1A6", "E6D7BC"
	local random = Random.new(2718)
	local scene = C.model(nil, "DrawingDesk")
	local group
	local function section(name)
		if group then
			group.Parent = scene
			if not game:GetService("RunService"):IsRunning() then task.wait() end
		end
		group = C.model(nil, name)
	end
	local function box(b,x,y,z,w,h,d,col,material,angle,shadow)
		local p = C.part(group, "Joinery", v(w,h,d), b*cf(x,y,z)*(angle or CFrame.identity), col, material)
		p.CastShadow = if shadow ~= nil then shadow else math.min(w,h,d) >= .31
		return p
	end
	local function drum(b,x,y,z,diam,h,col,mat,axis)
		local p = C.round(group, v(h,diam,diam), b*cf(x,y,z)*axis, col, mat)
		p.CastShadow = diam > .7 and h > .18
		return p
	end
	local function disc(b,x,y,z,d,t,c,m)
		return drum(b,x,y,z,d,t,c,m,rot(0,half,0))
	end
	local function can(b,x,y,z,d,h,c,m)
		return drum(b,x,y,z,d,h,c,m,rot(0,0,half))
	end
	local function rod(b,ax,ay,az,bx,by,bz,d,c,m)
		local p = C.rod(group,b*v(ax,ay,az),b*v(bx,by,bz),d,c,m)
		p.CastShadow = d > .34
		return p
	end
	local function oval(pose,w,h,d,c,m)
		local p = C.part(group,"Turned profile",v(w,h,d),pose,c,m)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		p.CastShadow = math.min(w,h,d) > .3
		return p
	end
	local function lamp(part,brightness,range,isSpot)
		local light = Instance.new(if isSpot then "SpotLight" else "PointLight")
		if isSpot then
			light.Face = Enum.NormalId.Left
			light.Angle = 98
		end
		light.Color = rgb(255,210,149)
		light.Brightness, light.Range, light.Shadows = brightness, range, false
		light.Parent = part
	end
	local function floorPart(size,pose,col,mat)
		return C.part(group, "Joinery", size, pose, col, mat, true)
	end

	-- The tabletop, perimeter, spawn and low rule retain their original
	-- transforms. The travelling carts on the far side rest at y = .51.
	section("Quarter-sawn top")
	local desk = cf(38,0,0)
	floorPart(v(170,3.8,94),desk*cf(0,-2.16,0),walnut,wood)
	for j=-4,4 do
		local c = ({"BA7948","BC804E","B77647","C18656","B87D4F"})[j%5+1]
		floorPart(v(170,.42,10.42),desk*cf(0,-.21,j*10.44),c,wood)
		if j < 4 then box(desk,0,-.012,(j+.5)*10.44,170,.026,.043,"513124",wood) end
	end
	for _,s in ipairs({-1,1}) do
		floorPart(v(170,30,.4),desk*cf(0,13,s*46),"FFFFFF").Transparency = 1
		floorPart(v(.4,30,94),desk*cf(s*84,13,0),"FFFFFF").Transparency = 1
		box(desk,0,-1.96,s*47,171,4,1.4,walnut,wood)
		box(desk,s*84,-1.92,0,2.1,3.97,94,walnut,wood)
		box(desk,0,-7,s*42,160,6.4,2.8,walnut,wood)
		box(desk,s*79,-7,0,3.2,6.4,84,walnut,wood)
		for _,i in ipairs({0,.42}) do
			box(desk,0,.014,s*(44-i),164-2*i,.026,.095,brass,metal)
			box(desk,s*(82-i),.014,0,.095,.026,88-2*i,brass,metal)
		end
		for _,t in ipairs({-1,1}) do
			box(desk,s*78,-25,t*40,6,43,6,walnut,wood)
			box(desk,s*78,-12,t*40,7,2,7,oak,wood)
		end
	end
	local ruler = cf(36,.26,-12)*rot(0,-.012,0)
	floorPart(v(86,.5,5),ruler,"CD9551",wood)
	for _,s in ipairs({-1,1}) do
		box(ruler,0,.251,s*2.39,86,.024,.22,brass,metal)
		box(ruler,42*s,.258,0,2,.027,5,"AD7738",metal)
		for _,j in ipairs({-1,1}) do can(ruler,42*s,.29,j*1.6,.38,.07,walnut,metal) end
	end
	for i=0,80 do
		local n = if i%5==0 then 2.26 else 1.04
		box(ruler,-40+i,.264,2.25-n/2,.081,.026,n,"38291F",wood)
		if i%5==0 then
			local label = box(ruler,-40+i,.263,-1.3,2,.03,1.65,"CD9551",wood)
			C.label(label,tostring(i/5),"392C22",Enum.NormalId.Top,32)
		end
	end
	local spot = Instance.new("SpawnLocation")
	spot.Name = "At the point"
	spot.Anchored, spot.CanCollide, spot.Transparency, spot.Duration = true,false,1,0
	spot.Size, spot.Position, spot.Parent = v(2,.2,2),v(6,.05,15),scene

	-- A walk-in room around the desk. All four walls have a dado, a
	-- picture rail and a cornice. Local +Z points into the room.
	section("Plaster and paneling")
	local center = cf(38,0,4)
	local back = center*cf(0,0,-79)
	local front = center*cf(0,0,79)*rot(0,pi,0)
	local left = center*cf(-124,0,0)*rot(0,half,0)
	local right = center*cf(124,0,0)*rot(0,-half,0)
	box(center,0,-48,0,250,3,162,"7E5338",Enum.Material.WoodPlanks)
	box(center,0,99,0,252,4,164,wallTone,plaster)
	for i,b in ipairs({back,front,left,right}) do
		local w = if i<=2 then 248 else 158
		if i==1 then
			box(b,0,-24,0,w,46,3,wallTone,plaster)
			for _,s in ipairs({-1,1}) do box(b,100*s,36,0,48,74,3,wallTone,plaster) end
			box(b,0,85,0,w,24,3,wallTone,plaster)
		else
			box(b,0,25,0,w,144,3,wallTone,plaster)
		end
		box(b,0,-24,1.9,w,45,1.5,green,wood)
		for j=-math.floor(w/36),math.floor(w/36) do
			box(b,j*18,-24,2.92,1.55,45,.8,"38534C",wood)
		end
		for _,y in ipairs({-43,-2,85,95}) do
			box(b,0,y,2.8,w,2.4,2.7,walnut,wood)
			box(b,0,y+1.4,3,w,.55,2.95,oak,wood)
		end
	end
	for j=-3,3 do
		box(center,j*36,91,0,5,11,156,walnut,wood)
		for _,s in ipairs({-1,1}) do
			if s == -1 and math.abs(j) <= 2 then continue end
			box(center,j*36,44,s*74,5,95,5,walnut,wood)
			box(center,j*36,74.5,s*64,4,33,4,walnut,wood,rot(-.785*s,0,0))
			box(center,j*36,85,s*51,5.25,4,3.2,black,metal)
		end
	end
	section("North light")
	-- Clear opening, thin bronze astragals and projecting sill.
	for _,s in ipairs({-1,1}) do
		box(back,76*s,36,2,4,79,6,walnut,wood)
		box(back,78.5*s,36,3.3,1.2,80,2.6,oak,wood)
		box(back,74.4*s,36,4,1.2,75,3,trim,wood)
	end
	box(back,0,74.5,2.5,161,5,5,walnut,wood)
	box(back,0,-.4,4.4,162,3,14,oak,wood)
	box(back,0,.7,10.7,163,1.5,2.4,walnut,wood)
	for i=-5,5 do
		local thick = i%3==0
		box(back,i*12.5,36,1,if thick then 2.1 else .79,73,if thick then 3.2 else 1.4,green,metal,nil,true)
	end
	for _,y in ipairs({18,36,54}) do
		box(back,0,y,1.2,151,if y==36 then 1.75 else .83,2,green,metal,nil,true)
	end
	for j=-1,1 do
		local x = j*49
		for i=0,4+j do
			box(back,x,70-i*1.48,5,48.5,.57,3.9,"886140",wood,rot(-.51,0,0))
		end
		for _,s in ipairs({-1,1}) do box(back,x+s*18.6,67-j*.7,7,.68,9+j*1.4,.15,"AD865D",linen) end
	end
	rod(back,68,72,8,68,35,8,.18,walnut,linen)
	oval(back*cf(68,34.3,8),1.1,2.2,1.1,brass,metal)
	-- Outside: a deliberately low-contrast succession of ridges and trees.
	section("Wooded valley")
	for i=1,3 do
		local depth = -232+i*52
		local col = ({"829FA9","61878F","577D77"})[i]
		for j=-4,4 do
			local x = j*79+random:NextNumber(-22,22)
			local top = random:NextNumber(34,58)-11*i
			local ridge = oval(back*cf(x,top-55,depth+j*1.5)*rot(0,0,random:NextNumber(-.24,.24)),
				random:NextNumber(162,266),110,15,col,paint)
			ridge.CastShadow = false
		end
	end
	for i=-12,12 do
		local x = i*15+random:NextNumber(-4,4)
		local z = random:NextNumber(-66,-24)
		local h = random:NextNumber(1,21)+math.abs(i)*.78
		local col = ({"3C5943","596A41","5A7653","4F6755","75793E"})[i%5+1]
		local stem = rod(back,x,-22,z,x,h,z,.94,walnut,wood)
		stem.CastShadow = false
		for k=-1,1 do
			local canopy = back*cf(x+k*7,h-math.abs(k)*8,z+k*3)*rot(.12,0,-.36*k)
			oval(canopy,21,random:NextNumber(12,21),19,col,Enum.Material.Grass).CastShadow = false
		end
	end

	-- Casework, shelving and fittings, built in wall-local coordinates.
	section("Cabinetry")
	local function chest(b,columns,rows,pitch,rise)
		local w,h = pitch*columns,rise*rows
		box(b,0,h/2,0,w+3,h+2,14,walnut,wood)
		box(b,0,h+1,0,w+5,2.1,16,oak,wood)
		box(b,0,h-.3,7.1,w+4,.82,1.3,walnut,wood)
		-- Below the line of sight the solid cabinet carcass is sufficient.
		for j=rows-1,rows do
			for i=1,columns do
				local x,y = pitch*(i-(columns+1)/2),rise*(j-.5)
				box(b,x,y,7.35,pitch-.45,rise-.48,1,"885336",wood)
				box(b,x,y+.25,8.05,4.8,1.85,.58,brass,metal)
				box(b,x,y+.35,8.36,3.55,.93,.12,page,linen)
				box(b,x,y-.95,8.4,4.85,.64,1.18,"392E23",metal)
			end
		end
	end
	local function jar(b,x,y,z,h,d,col)
		can(b,x,y+h*.45,z,d,h*.9,col,metal)
		can(b,x,y+h*.93,z,d*1.03,h*.14,black,metal)
		can(b,x,y+h*.45,z,d+.07,h*.43,"DEC69A",linen)
		can(b,x,y+h*.28,z,d+.09,h*.056,walnut,paint)
	end
	local function shelf(b,w,y)
		box(b,0,y,8,w,1.65,14,oak,wood)
		box(b,0,y-.74,14.4,w,.78,1.4,walnut,wood)
		for _,s in ipairs({-1,1}) do
			box(b,w*.38*s,y-5.3,3.45,1.7,10,1.25,black,metal)
			box(b,w*.38*s,y-5,8,1.3,1.3,13,black,metal,rot(-.72,0,0))
		end
	end
	local function books(b,count)
		local colors = {"773E33","334A46","5D493C","9D703B","46484B"}
		local x = 0
		for i=1,count do
			local w,h = random:NextNumber(2.4,4.2),random:NextNumber(11.6,17)
			local col = colors[random:NextInteger(1,#colors)]
			x += w*.5
			box(b,x,h/2,0,w,h,8.8,col,linen)
			box(b,x,h*.73,4.44,w*.83,2.46,.11,walnut,wood)
			for _,y in ipairs({1.7,h*.73}) do box(b,x,y,4.54,w*.9,.44,.12,brass,metal) end
			x += w*.5+.09
		end
	end
	local function dial(b)
		disc(b,0,0,0,29,4,walnut,wood)
		disc(b,0,0,2,27.7,1.3,brass,metal)
		disc(b,0,0,2.8,26.2,1.1,black,metal)
		disc(b,0,0,3.34,25,.45,page,paint)
		for i=0,11 do
			box(b*rot(0,0,i*pi/6),0,10.48,3.6,.72,if i%3==0 then 3.2 else 1.94,.18,black,metal)
		end
		box(b*rot(0,0,-1.45),0,2.8,3.83,.98,8,.35,black,metal)
		box(b*rot(0,0,-2.82),0,4.18,4.15,.66,10.8,.26,black,metal)
		disc(b,0,0,4.38,1.6,.4,brass,metal)
	end
	local cabinet = right*cf(-7,0,0)
	chest(cabinet*cf(0,-29,10),5,5,14,7)
	shelf(cabinet,86,33)
	shelf(cabinet,86,55)
	books(cabinet*cf(-39,34,8),8)
	books(cabinet*cf(14,56,8),7)
	for i=1,4 do jar(cabinet,-9+i*10,34,8,8+3*(i%3),8,if i==3 then "783E2C" else green) end
	for j=1,2 do
		box(cabinet,-26,51+j*10,8,23,9.7,11,if j==1 then green else walnut,wood)
		box(cabinet,-26,54+j*10,8,23.5,1.6,11.5,oak,wood)
		box(cabinet,-26,51+j*10,14,5,3,.6,brass,metal)
	end
	for i=0,4 do
		local h = 70+i%3*12
		box(right,45+i*5,h/2-46,8+i,4.62,h,7,if i%2==0 then oak else ash,wood,rot(-.1,0,.065))
	end
	dial(left*cf(19,47,3))
	shelf(left*cf(20,0,0),76,20)
	books(left*cf(-12,21,8),4)
	for i=1,3 do jar(left,31+i*6.8,21,9,7+i,6,green) end
	-- Raised-panel door and brass hardware.
	local door = left*cf(-43,-45,2)
	box(door,0,44,0,44,89,2,walnut,wood)
	for _,s in ipairs({-1,1}) do
		box(door,s*22.2,44,1,3.4,91,5,oak,wood)
		for _,y in ipairs({21,64}) do
			box(door,s*9.7,y,1.1,16,36,.65,"34241E",wood)
			box(door,s*9.7,y,1.65,14.8,34.8,.89,"75452C",wood)
		end
	end
	box(door,0,90,1,50,4,5,oak,wood)
	box(door,16,42,2.45,3,9,1,brass,metal)
	disc(door,16,42,4,2.8,3,brass,metal)
	oval(door*cf(16,42,6),4,4,4,brass,metal)
	chest(front*cf(0,-37,14),6,4,19,9.5)
	for _,s in ipairs({-1,1}) do
		local side = front*cf(88*s,0,6)
		shelf(side,42,22)
		shelf(side,42,41)
		books(side*cf(-18,42,8),7)
		for j=-1,1 do jar(side,j*11,23,7,9-j,9,if j==0 then walnut else green) end
	end
	-- Porcelain fittings and spun metal reflectors.
	section("Enamel pendants")
	local function shade(b,d,col)
		can(b,0,d*.42,0,d*.28,d*.27,black,metal)
		can(b,0,d*.34,0,d*.34,d*.08,brass,metal)
		oval(b*cf(0,d*.16,0),d*.9,d*.4,d*.9,col,metal)
		can(b,0,d*.08,0,d*.93,d*.16,col,metal)
		can(b,0,0,0,d,.08*d,col,metal)
		can(b,0,-d*.04,0,d*1.01,d*.031,brass,metal)
		local diffuser = can(b,0,-d*.056,0,d*.933,.17,"F0C187",paint)
		oval(b*cf(0,-d*.072,0),d*.36,d*.29,d*.36,"FFE7AB",glow)
		return diffuser
	end
	for _,x in ipairs({-34,38,110}) do
		local b = cf(x,43,32)
		can(b,0,25,0,.47,40,black,metal)
		can(b,0,42,0,4.1,1.2,black,metal)
		local lens = shade(b,16,green)
		lamp(lens,1.33,60,false)
	end
	section("Tool wall")
	local wall = front*cf(0,6,7)
	do
		-- Walnut frame, painted back and two continuous hanging cleats.
		local walnut, oak, cherry = "593825", "A56A3D", "853E29"
		local brass, iron, steel = "C69853", "34393A", "A6ACAA"
		box(wall,0,23,.8,108,43,1.6,"354E46",wood)
		for _,s in ipairs({-1,1}) do
			box(wall,s*53.6,23,1.5,2.8,40,3,walnut,wood)
			box(wall,0,23+s*20.8,1.55,110,3.2,3.1,walnut,wood)
			box(wall,0,23+s*19.4,2.92,106,.55,.72,"A97948",wood)
		end
		for _,y in ipairs({14.5,34.5}) do
			box(wall,0,y,2.15,104.4,2.45,1.1,"68432B",wood)
			box(wall,0,y+1.09,2.54,104.4,.36,.38,oak,wood)
			for _,x in ipairs({-51,51}) do disc(wall,x,y,2.74,.65,.16,brass,metal) end
		end
		local function peg(frame,x,y,depth)
			disc(frame,x,y,1.5+depth/2,1.06,depth,walnut,wood)
			disc(frame,x,y,1.55+depth,1.44,.32,brass,metal)
		end

		-- Brass-backed tenon saw. The open grip is built around the tang.
		local saw = wall*cf(-34.5,29.3,0)*rot(0,0,.105)
		box(saw,0,0,4.35,32,8,.6,steel,metal)
		for i=-10,10 do
			box(saw,i*1.50,-3.95,4.35,1.08,1.08,.54,steel,metal,rot(0,0,.785),false)
		end
		box(saw,.2,3.87,4.35,32.7,1.38,1.18,"98703E",metal)
		box(saw,.2,4.34,4.96,32.7,.32,.16,"DFB870",metal)
		box(saw,16.3,-.54,4.35,4.8,8.35,2.7,cherry,wood)
		box(saw,20.45,2.98,4.35,9.85,2.47,2.36,cherry,wood,rot(0,0,-.08))
		box(saw,22.94,-1.15,4.35,2.28,7.42,2.54,cherry,wood,rot(0,0,.19))
		box(saw,20.24,-4.41,4.35,9.4,2.08,2.4,cherry,wood,rot(0,0,-.07))
		disc(saw,15.46,1.42,5.75,.85,.23,brass,metal)
		disc(saw,15.46,-2.36,5.75,.85,.23,brass,metal)
		disc(saw,17.22,-.45,5.75,1.43,.23,brass,metal)
		peg(saw,-12,-5.24,4)
		peg(saw,20.1,-6,5)

		-- Ebony-stocked try square on the lower rail.
		box(wall,-30.8,8.17,3.55,38.3,3.22,.58,steel,metal)
		box(wall,-48.55,13.55,3.55,3.68,13.97,1.64,"3F3027",wood)
		box(wall,-46.61,13.55,4.22,.53,14.04,.45,brass,metal)
		for i=0,6 do
			box(wall,-44+5*i,9.15,3.87,.23,1.28,.09,iron,metal,nil,false)
		end
		for _,y in ipairs({8.2,18.75}) do disc(wall,-48.63,y,4.42,.96,.26,brass,metal) end
		peg(wall,-15,6.03,3.2)

		-- Four firmer chisels, from broad paring blade to narrow mortise blade.
		for i=0,3 do
			local x,tip = -2.35+6.32*i,10+i*1.34
			local grip = if i%2==0 then cherry else oak
			rod(wall,x,28.6,4.65,x,37.9-i*.39,4.65,3.53,grip,wood)
			rod(wall,x,37.7-i*.39,4.65,x,38.63-i*.39,4.65,3.68,walnut,wood)
			rod(wall,x,27,4.65,x,28.9,4.65,2.91,brass,metal)
			rod(wall,x,21,4.65,x,27.15,4.65,1.36,iron,metal)
			box(wall,x,(tip+21.4)/2,4.65,4-.78*i,21.4-tip,.85,"7B8281",metal)
			box(wall,x,tip+.38,4.72,4-.78*i,.76,.9,"CDD0C7",metal)
		end
		for _,x in ipairs({-5.67,19.93}) do
			box(wall,x,25.58,3.62,1.88,2.64,4.13,walnut,wood)
			disc(wall,x,25.58,6.99,.85,.22,brass,metal)
		end
		box(wall,7.13,25.58,6.15,27.74,2.64,1.58,oak,wood)

		-- A beech joiner's mallet and a cross-peen hammer on paired pegs.
		local mallet = wall*cf(29.95,32.55,0)*rot(0,0,-.085)
		box(mallet,0,-12.7,5.35,2.49,21.97,2.28,oak,wood)
		box(mallet,0,0,5.35,12.42,7.36,5.11,"C18C54",wood)
		box(mallet,0,4.06,5.35,2.55,.88,2.4,walnut,wood)
		for _,s in ipairs({-1,1}) do
			box(mallet,s*6.38,0,5.35,.95,7.45,5.19,"85512F",wood,rot(0,0,-s*.058))
			peg(mallet,s*4.12,-4.21,6.45)
		end
		local hammer = wall*cf(44.3,32.4,0)*rot(0,0,.09)
		rod(hammer,0,-22.3,4.85,0,1.93,4.85,2.04,oak,wood)
		rod(hammer,0,-22.5,4.85,0,-13.21,4.85,2.48,cherry,wood)
		rod(hammer,0,-13.4,4.85,0,-12.47,4.85,2.56,brass,metal)
		box(hammer,0,0,4.85,7.34,4.07,3.96,iron,metal)
		box(hammer,-4.2,0,4.85,1.6,2.96,2.89,iron,metal)
		box(hammer,-5.62,0,4.85,1.57,3.95,3.85,"777F7E",metal)
		box(hammer,4.9,.26,4.85,3.29,1.91,3.69,iron,metal,rot(0,0,.17))
		peg(hammer,-2.57,-2.56,5.6)
		peg(hammer,2.57,-2.56,5.6)
	end


	-- Articulated drafting lamp. The yoke, pivot nuts and tension springs
	-- share the same local frame, so the two arms meet at the central pivot.
	section("Drafting lamp")
	local b = cf(-32,0,-27)*rot(0,-.59,0)
	can(b,0,.33,0,15,.66,black,metal)
	can(b,0,.76,0,14.7,.34,brass,metal)
	can(b,0,1.16,0,14.5,.57,enamel,metal)
	oval(b*cf(0,1.45,0),14,2.65,14,enamel,metal)
	can(b,0,2.97,0,4.4,1.68,green,metal)
	can(b,0,3.83,0,4.5,.28,brass,metal)
	can(b,0,4.92,0,2.28,2.1,black,metal)
	can(b,5.25,2.47,0,1.6,.68,black,metal)
	can(b,5.25,2.98,0,1.07,.42,brass,metal)
	for _,s in ipairs({-1,1}) do
		rod(b,0,6,s,-8,24,s,1.01,enamel,metal)
		rod(b,-8,24,s,14,32,s,1.01,enamel,metal)
		rod(b,1.8,7.4,s,-4.65,22,s,.53,brass,metal)
		rod(b,-6.8,21.6,s,14,29.3,s,.73,green,metal)
		rod(b,-1,6,s,2.2,7.75,s,.86,black,metal)
		rod(b,-8,24,s,-4.55,21.3,s,1.25,black,metal)
		rod(b,14,32,s,14,29,s,.85,black,metal)
		rod(b,1.8,7.4,s,-4.6,16.3,s,.46,black,metal)
		for j=0,6 do
			local t = j*.084
			rod(b,1.8-6.4*t,7.4+8.9*t,s,1.57-6.4*t,7.72+8.9*t,s,.74,brass,metal)
		end
	end
	for _,pt in ipairs({{0,6},{-8,24},{14,32}}) do
		local x,y = pt[1],pt[2]
		disc(b,x,y,0,3.24,3.46,black,metal)
		disc(b,x,y,0,2.63,3.83,enamel,metal)
		disc(b,x,y,0,1.42,4.21,brass,metal)
		disc(b,x,y,0,.68,4.49,black,metal)
	end
	local lightHead = b*cf(14,32,0)*rot(0,0,.54)*cf(0,-7.3,0)
	lamp(shade(lightHead,13.4,enamel),2.25,44,true)
	local last = v(-35,1,-27)
	for i=1,12 do
		local p = v(-35-i*.95,.24,-27+11*math.sin(i*.107))
		C.rod(group,last,p,.42,black,paint).CastShadow = false
		last = p
	end
	C.rod(group,last,v(-48,.27,-16.5),.42,black,paint)
	C.rod(group,v(-48,.27,-13.5),v(-49,-21,-17),.42,black,paint)

	-- An enamel coffee cup, thumb handle and a small stack of folios.
	section("Coffee and notebooks")
	local cup = cf(-25,0,11)*rot(0,1.05,0)
	can(cup,0,.15,0,14.4,.29,walnut,wood)
	can(cup,0,.37,0,14.15,.22,"845036",wood)
	can(cup,0,.63,0,9.31,.43,green,metal)
	can(cup,0,5.88,0,10.43,10.28,"E1D2B5",metal)
	for _,y in ipairs({1.12,9.68,10.98}) do
		can(cup,0,y,0,if y>10 then 10.91 else 10.54,if y>10 then .56 else .19,green,metal)
	end
	can(cup,0,11.24,0,9.97,.1,trim,paint)
	can(cup,0,11.31,0,9.52,.07,"382318",paint)
	for i=0,10 do
		local a,beta = (i-5.5)*pi/11,(i-4.5)*pi/11
		rod(cup,4.92+3.46*math.cos(a),5.97+3.33*math.sin(a),0,
			4.92+3.46*math.cos(beta),5.97+3.33*math.sin(beta),0,.95,trim,metal)
	end
	local function book(base,col,w,d,h)
		for _,y in ipairs({.13,h-.13}) do box(base,0,y,0,w,.26,d,col,linen) end
		box(base,0,h*.5,0,w-.53,h-.46,d-.49,page,linen)
		box(base,-w*.5+.2,h*.5,0,1.1,h,d,col,linen)
		for _,z in ipairs({-.39*d,-.3*d,.3*d,.39*d}) do
			box(base,-w*.5+.18,h*.5,z,1.26,h+.05,.32,brass,metal)
		end
		for i=1,3 do box(base,0,.2+(h-.4)*.231*i,0,w-.48,.033,d-.45,"B59971",wood) end
		box(base,w*.37,h*.5,0,.8,h+.1,d+.08,walnut,linen)
		box(base,0,h+.029,-d*.13,w*.42,.056,d*.29,brass,metal)
		box(base,0,h+.063,-d*.13,w*.42-.54,.045,d*.29-.54,col,linen)
		for i=0,2 do box(base,0,h+.1,-d*.13+(i-1)*.84,w*(.27-.04*i),.03,.22,brass,metal) end
		box(base,.14*w,.64,d*.5+.89,1.08,.16,2.5,"922D24",linen)
	end
	book(cf(-29,0,33)*rot(0,.13,0),walnut,20,15,2.96)
	book(cf(-28,2.97,33)*rot(0,-.08,0),enamel,18,14,2.28)
	book(cf(107,0,-24)*rot(0,-.24,0),green,20,24,3.37)
	book(cf(107,3.38,-24)*rot(0,.08,0),"7B3627",18,22,3.18)

	-- Oil brushes in a ribbed tin and a stack of timber samples.
	section("Finishing supplies")
	local tin = cf(76,0,-35)
	can(tin,0,6.1,0,10.65,12.2,green,metal)
	for _,y in ipairs({.36,1.21,10.92,12.22}) do can(tin,0,y,0,11,.4,brass,metal) end
	can(tin,0,12.44,0,10.24,.12,"242625",paint)
	for i=1,7 do
		local h = random:NextNumber(6,14)
		local shaft = tin*rot(0,i*2.39,0)*cf(3,11.75,0)*rot(0,0,-.11-i*.026)
		can(shaft,0,h*.5,0,1.03,h+.6,if i%3==0 then "943D26" elseif i%3==1 then oak else black,wood)
		can(shaft,0,h+.84,0,1.52,2.38,"B4ADA2",metal)
		if i%2==0 then
			oval(shaft*cf(0,h+3.31,0),1.69,4.4,1.69,"A77A4F",linen)
		else
			box(shaft,0,h+1.66,0,2.72,1.53,.81,"B4ADA2",metal)
			box(shaft,0,h+3.81,0,2.58,2.93,.74,"C6955F",linen)
			box(shaft,0,h+5.33,0,2.55,.65,.69,walnut,linen)
		end
	end
	local samples = cf(99,0,32)*rot(0,-.21,0)
	for i=1,4 do
		box(samples,i%2*1.3,i*1.34-.67,0,28-i,1.33,9,({walnut,ash,"884833",oak})[i],wood)
	end
	for _,x in ipairs({-7,7}) do box(samples,x,2.73,0,.48,5.52,9.17,"C8B282",linen) end
	for i=1,3 do
		local z = -31+i*3.28
		local roll = cf(30,if i==3 then 4.63 else 1.64,if i==3 then -33.08 else z-7)*rot(0,.11,0)
		local length = 27-i*2.29
		drum(roll,0,0,0,3.26,length,page,linen,CFrame.identity)
		drum(roll,0,0,0,2.95,length+.08,walnut,wood,CFrame.identity)
		drum(roll,0,0,0,2.64,length+.13,"533F33",paint,CFrame.identity)
		drum(roll,0,0,0,3.4,2.66,"88654B",linen,CFrame.identity)
	end

	-- Working drawing of a cabinet on indigo drafting stock, with a square.
	section("Measured drawing")
	local plan = cf(35,0,35)*rot(0,-.095,0)
	box(plan,0,.046,0,33,.08,14,"DBCBAB",linen)
	box(plan,0,.1,0,32.6,.05,13.65,"365564",linen)
	local function line(x,z,w,d)
		box(plan,x,.14,z,w,.03,d,"BBD0C9",paint)
	end
	for _,s in ipairs({-1,1}) do
		line(0,6.22*s,31.3,.076)
		line(s*15.61,0,.074,12.44)
		line(-4+s*6.8,0,.12,8)
		line(-4+s*6.18,0,.08,8)
		line(-4+3.03*s,0,.07,6.4)
		line(8+s*2.77,0,.1,8)
		for i=0,2 do line(-4,(4-.41*i)*s,14.3,.115) end
		line(8,s*4,5.91,.115)
	end
	for j=-1,1 do
		line(-4,1.6*j,12.3,.08)
		line(8,j*3.18,5.6,.08)
		for i=-1,1 do line(-4+i*4,j*1.6+.7,.83,.14) end
	end
	local square = plan*cf(9,.41,.38)*rot(0,.42,0)
	box(square,0,0,0,13,.4,1.82,"90928B",metal)
	box(square,5.8,0,3.9,1.85,.61,9.62,walnut,wood)
	for _,z in ipairs({.2,7.6}) do can(square,5.8,.33,z,.48,.12,brass,metal) end
	for i=1,21 do box(square,i*.5-6.65,.22,-.64,.064,.03,if i%2==1 then .38 else .55,black,metal) end

	-- Potted foliage catches the window light without occluding the board.
	section("Sill plants")
	local function plant(base,scale)
		local s = scale
		for _,t in ipairs({{.5,1,13,walnut},{4.6,8.2,11,"914D34"},{8.5,2.1,12.3,"AE6140"},{9.6,.2,10.7,"392A23"}}) do
			can(base,0,t[1]*s,0,t[3]*s,t[2]*s,t[4],plaster)
		end
		for i=1,13 do
			local branch = base*rot(0,i*2.4,0)
			local h = random:NextNumber(13,25)*s
			local x = random:NextNumber(4,11)*s
			rod(branch,0,9.2*s,0,x,h,0,.27*s,"43562C",wood)
			local col = ({"496139","668045","385339","75853F"})[i%4+1]
			oval(branch*cf(x+2*s,h+.84*s,0)*rot(.36*i,0,.25+i%4*.21),10*s,1.23*s,4.1*s,col,paint)
		end
	end
	plant(back*cf(55,1.14,9),1.16)
	plant(back*cf(-62,1.14,9),.94)
	group.Parent = scene
	scene.Parent = workspace
end
