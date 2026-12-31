-- All authored scenery can be rebuilt in an empty place or previewed in Studio.
return function()
	local C=require(script.Parent.Craft)
	local lighting=game:GetService("Lighting")
	lighting.ClockTime=13.45
	lighting.GeographicLatitude=44
	lighting.Brightness=1.92
	lighting.Ambient=Color3.fromRGB(143,132,126)
	lighting.OutdoorAmbient=Color3.fromRGB(169,163,156)
	lighting.GlobalShadows=true
	lighting.EnvironmentDiffuseScale=.45
	lighting.EnvironmentSpecularScale=.35
	lighting.ShadowSoftness=.33
	lighting.ExposureCompensation=-.035
	lighting.ColorShift_Top=Color3.fromRGB(255,231,201)
	if workspace:FindFirstChild("DrawingDesk") then return end
	local scene=C.model(workspace,"DrawingDesk")
	local v,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
	local wood=Enum.Material.Wood
	local metal=Enum.Material.Metal
	local ink,teal,cream,brass="233E51","158779","FFF2D0","E39B3F"
	local function box(size,pose,col,mat,colEnabled)
		return C.part(scene,"Joinery",size,pose,col,mat,colEnabled)
	end
	local rng=Random.new(702)
	box(v(170,3.8,94),cf(38,-2.16,0),"97543D",wood,true)
	for j=-4,4 do
		box(v(170,.42,10.42),cf(38,-.21,j*10.44),({"B97949","C08650","BC7F4B","C78954"})[j%4+1],wood,true)
	end
	-- Painted classroom walls, recessed windows, rails and distant shelves.
	for _,sign in ipairs({1,-1}) do
		local width=if sign==1 then 200 else 112
		local cx=if sign==1 then 38 else 82
		box(v(width,114,2),cf(cx,40,sign*51),"96C5C6")
		box(v(width,21,1),cf(cx,1,sign*49.8),"427D80",wood)
		box(v(width,1.5,2),cf(cx,12,sign*49),"336468")
		box(v(width,.48,2.1),cf(cx,12.95,sign*49),cream)
		for j=if sign==1 then -6 else -1,6 do box(v(.52,22,1),cf(40+j*14,1,sign*49),"326366") end
		box(v(if sign==1 then 162 else 96,2,4.2),cf(if sign==1 then 35 else 74,16,sign*47),cream)
		for j=if sign==1 then -2 else 0,2 do
			local x=(if sign==1 then 35 else 41)+30*j
			box(v(30,40,.8),cf(x,37,sign*48),"FBE6B5")
			box(v(27.5,38,1),cf(x,37,sign*47.7),"BDE6F4",Enum.Material.SmoothPlastic)
			box(v(1.05,40,1.3),cf(x,37,sign*46.9),cream)
			box(v(30,1.05,1.3),cf(x,35,sign*46.9),cream)
		end
		if sign==-1 then continue end
		box(v(3,110,110),cf(38+sign*90,41,0),"8CB5B5")
		for shelf=0,2 do
			box(v(6,1.2,95),cf(38+sign*86,4+19*shelf,0),"7B4B3A",wood)
			for j=-10,10 do
				local h=rng:NextInteger(9,17)
				local x=38+sign*86
				box(v(5.4,h,4.2),cf(x,4.6+h/2+19*shelf,j*4.4),({"497488","387873","B86650","E9AA5C","566088"})[rng:NextInteger(1,5)])
				box(v(5.5,.7,4.25),cf(x,6+19*shelf,j*4.4),"F3D291")
			end
		end
	end
		-- The joiner's end of the room. Keep every detail non-solid so the
	-- drawing table has exactly the same walkable and collision surfaces.
	local alcove=C.model(scene,"West bench")
	local nut,oak,maple,trim="683D2B","9B5B32","D89B55","F4D6A0"
	local plaster,paint,rail="E9D1A8","44786F","24504F"
	local function board(name,pose,w,h,d,color,mat)
		return C.part(alcove,name,v(w,h,d),pose,color,mat or wood)
	end
	local function upright(name,pose,height,diameter,color,mat)
		local p=C.round(alcove,v(height,diameter,diameter),pose*rot(0,0,math.pi/2),color,mat)
		p.Name=name
		return p
	end
	local function knob(pose,r,d,col)
		return C.round(alcove,v(d,2*r,2*r),pose*rot(0,math.pi/2,0),col,metal)
	end
	-- The end wall is built in elevation with the long axis along -Z.
	local west=cf(-50,0,0)*rot(0,math.pi/2,0)
	board("Limewash",west*cf(0,39,-2),105,114,3,plaster,Enum.Material.Concrete)
	board("Dado",west*cf(0,1,-.05),101,22,1,paint)
	board("Chair rail",west*cf(0,12,0),101,1.44,2.1,rail)
	board("Casing",west*cf(0,13,.1),101,.62,2.4,maple)
	for i=-5,5 do board("Stile",west*cf(i*9,4,.69),.71,15,.53,rail) end
	for _,x in ipairs({-44,44}) do
		board("Post",west*cf(x,29,.7),3.3,66,2.8,nut)
		board("Fillet",west*cf(x,29,2.12),2.6,66,.21,oak)
	end
	board("Top rail",west*cf(0,53,.86),100,4,3.8,nut)
	local back=west*cf(-6,27.5,1.05)
	board("Recess",back,62,28,2.55,nut)
	for i=-7,7 do
		board("Tool board",back*cf(i*3.94,0,1.3),3.88,25.8,.22,if i%2==0 then "365B54" else "395F57")
	end
	for _,s in ipairs({-1,1}) do
		board("Frame",back*cf(0,s*13.47,1.66),63,1.62,1.4,oak)
		board("Bead",back*cf(0,s*12.59,1.84),60,.29,.64,maple)
		board("Frame",back*cf(s*30,0,1.66),1.85,25.6,1.4,oak)
	end
	board("Tool ledge",back*cf(0,-12.97,3.47),63,1.22,5.25,oak)
	board("Lip",back*cf(0,-12.76,6.12),63,.53,.2,maple)
	-- A graduated try square, a turned mallet, and three bevel-edge chisels.
	local square=back*cf(-23,8,2.33)*rot(0,0,-.17)
	board("Steel rule",square*cf(0,-9,0),2.3,18,.5,"AEBDBA",metal)
	board("Rosewood stock",square*cf(4.1,0,0),11.1,2.82,1.4,"BD703A")
	for i=1,16 do
		local w=if i%4==0 then 1.15 else .59
		board("Mark",square*cf(1.15-w/2,-1.34-i,.271),w,.118,.049,ink,metal)
	end
	for _,x in ipairs({-.45,1.21,7.88}) do knob(square*cf(x,0,.72),.33,.16,brass) end
	local hammer=back*cf(-7,6,3.15)*rot(0,0,-.16)
	upright("Handle",hammer*cf(0,-6.99,0),15,1.48,maple,wood)
	upright("Grip",hammer*cf(0,-12.36,0),5.44,2.02,"9A4A27",wood)
	upright("End cap",hammer*cf(0,-15.08,0),.68,2.1,brass,metal)
	C.round(alcove,v(10,4.92,4.92),hammer,"D38A43",wood)
	for _,s in ipairs({-1,1}) do
		C.round(alcove,v(.85,5.02,5.02),hammer*cf(4.24*s,0,0),nut,metal)
		C.round(alcove,v(.28,4.72,4.72),hammer*cf(5*s,0,0),maple,wood)
		knob(hammer*cf(3.12*s,-2.62,-.3),.45,3.6,brass)
	end
	for j=0,2 do
		local h=back*cf(5+j*8,0,3.23)
		local w=1.5+j*.7
		board("Iron",h*cf(0,-4,0),w,11,.48,"A7BCB9",metal)
		board("Honed steel",h*cf(0,-9.3,.25),w,.59,.14,"EFF4E0",metal)
		upright("Turning",h*cf(0,5.39,0),7.65,2.63,if j==1 then oak else "BB6A30",wood)
		upright("Ferrule",h*cf(0,1.33,0),1.52,2.14,brass,metal)
		upright("End grain",h*cf(0,9.12,0),.76,2.81,maple,wood)
	end
	board("Rack",back*cf(13,-.51,4.54),23,1.9,1.42,oak)
	for _,x in ipairs({2.42,23.58}) do
		board("Spacer",back*cf(x,-.51,2.59),1.58,1.9,2.5,nut)
		knob(back*cf(x,-.51,5.24),.32,.19,brass)
	end
	-- A framed opening with a recessed view to a tree line. Sunlight can
	-- pass through the opening. The distant layers cast no extra shadows.
	local win=cf(-12,0,-51)
	board("Parapet",win*cf(0,0,0),76,21,2,paint)
	board("Plaster",win*cf(0,72,0),76,51,2,plaster,Enum.Material.Concrete)
	for _,s in ipairs({-1,1}) do
		board("Plaster",win*cf(34.15*s,28.5,0),7.7,36,2,plaster,Enum.Material.Concrete)
		board("Casing",win*cf(30.42*s,28.5,1.4),3.35,40,4.42,oak)
		board("Fillet",win*cf(29.48*s,28.5,3.92),1.2,38,.68,maple)
		board("Lining",win*cf(28.53*s,28.5,1.55),.87,34.8,3.44,trim)
	end
	board("Sill",win*cf(0,10.43,3.51),66,1.81,10.5,oak)
	board("Front edge",win*cf(0,10.78,8.8),66,.58,.24,maple)
	board("Apron",win*cf(0,8.4,2.28),62,2.37,2.77,nut)
	board("Lintel",win*cf(0,46.6,1.64),65,3.85,4.24,nut)
	board("Trim",win*cf(0,44.38,1.64),60,.88,3.84,trim)
	for j=-1,1 do
		board("Mullion",win*cf(j*14.23,27.59,1.01),if j==0 then 1.8 else .95,32.75,2.15,trim)
	end
	board("Transom",win*cf(0,30.11,1.08),57.6,1.14,2.26,trim)
	local sky=board("Daylight",win*cf(0,32,-53),240,154,2,"B4D4DC",Enum.Material.SmoothPlastic)
	sky.CastShadow=false
	local light=Instance.new("SurfaceGui")
	light.Face=Enum.NormalId.Back light.LightInfluence=0 light.CanvasSize=Vector2.new(256,256)
	light.Parent=sky
	local fill=Instance.new("Frame")
	fill.Size=UDim2.fromScale(1,1) fill.BackgroundColor3=Color3.new(1,1,1) fill.BorderSizePixel=0 fill.Parent=light
	local grad=Instance.new("UIGradient")
	grad.Color=ColorSequence.new({
		ColorSequenceKeypoint.new(0,Color3.fromRGB(85,159,208)),
		ColorSequenceKeypoint.new(.55,Color3.fromRGB(205,232,231)),
		ColorSequenceKeypoint.new(1,Color3.fromRGB(255,230,174))})
	grad.Rotation=90 grad.Parent=fill
	local function oval(size,pose,col)
		local part=C.part(alcove,"Foliage",size,pose,col,Enum.Material.SmoothPlastic)
		local mesh=Instance.new("SpecialMesh")
		mesh.MeshType=Enum.MeshType.Sphere
		mesh.Parent=part
		part.CastShadow=false
		return part
	end
	local function crown(x,y,z,w,h,col)
		return oval(v(w,h,w*.66),win*cf(x,y,z),col)
	end
	for i=-4,4 do
		crown(i*18,5+5*math.cos(i*1.6),-34,39,23,"93B7A2")
		crown(i*14,3+6*math.cos(i*2.7),-20,25,18,"6D9675")
	end
	for _,sign in ipairs({-1,1}) do
		local x=sign*33
		C.rod(alcove,win*v(x,-8,-22),win*v(x+3*sign,48,-22),3,"886444",wood).CastShadow=false
		for i=0,3 do
			local tip=v(x-sign*(i*4.2),25+i*5,-21)
			C.rod(alcove,win*v(x+2*sign,15+4*i,-22),win*tip,1.34,"967548",wood).CastShadow=false
			crown(tip.X,tip.Y,-21,23,17,if i%2==0 then "7B9D53" else "A2BB63")
			crown(tip.X-4,tip.Y+4,-18,14,9,if i%2==0 then "A9BE58" else "C4CF70")
		end
	end
	-- A leafy plant for the window sill. Pots stand clear of the play area.
	local pot=win*cf(-19,11.34,4.2)
	upright("Clay pot",pot*cf(0,3.04,0),6.08,7.56,"BF5F38",Enum.Material.Concrete)
	upright("Lip",pot*cf(0,5.82,0),1.33,8.32,"D4804E",Enum.Material.Concrete)
	upright("Compost",pot*cf(0,6.43,0),.26,7.26,"553A2B",Enum.Material.Ground)
	for i=1,8 do
		local az=i*2.4
		local h=5+(i%3)*3
		local tip=v(5.1*math.sin(az),6.24+h,3.46*math.cos(az))
		C.rod(alcove,pot*v(0,6,0),pot*tip,.33,"47734A",wood)
		local leaf=pot*cf(tip)*rot(-.39,math.sin(az)*.43,-math.sin(az)*1.02)
		oval(v(4.25,8,1.35),leaf,if i%2==0 then "477D45" else "74A34A")
	end

	-- Keep the drawing area on the tabletop.
	for _,side in ipairs({-1,1}) do
		box(v(170,30,.4),cf(38,13,side*46),"FFFFFF",nil,true).Transparency=1
		box(v(.4,30,94),cf(38+side*84,13,0),"FFFFFF",nil,true).Transparency=1
	end
	local function noteBook(base,col,w,d)
		for _,h in ipairs({.13,2.87}) do box(v(w,.26,d),base*cf(0,h,0),col,nil,true) end
		box(v(w-.48,2.55,d-.38),base*cf(0,1.5,0),"FCEBD0",nil,true)
		for i=1,5 do box(v(w-.43,.045,d-.32),base*cf(0,.3+i*.42,0),"DCC7A4") end
		box(v(1,3,d),base*cf(-w/2+.5,1.5,0),col)
		for i=-5,5 do
			local z=i*d/12
			C.round(scene,v(.34,3.85,3.85),base*cf(-w/2+.5,1.65,z)*rot(0,math.pi/2,0),ink,metal)
			C.round(scene,v(.38,3.29,3.29),base*cf(-w/2+.5,1.65,z)*rot(0,math.pi/2,0),col)
		end
		box(v(w*.46,.05,d*.32),base*cf(.2,3.025,-3),cream)
		for j=-1,1 do box(v(w*.34,.02,.08),base*cf(.2,3.06,-3+j*1.25),"8BB8BC") end
		box(v(.86,3.13,d+.1),base*cf(w*.4,1.51,0),ink)
	end
	for _,p in ipairs({{-26,-19,.22,2},{16,-30,-.10,3},{66,-29,.08,2},{103,23,-.31,2},{3,36,-.11,1}}) do
		for i=1,p[4] do noteBook(cf(p[1],(i-1)*3.1,p[2])*rot(0,p[3]+i*.055,0),({"D8583C","277989","E2A033"})[i],30,22) end
	end
	-- Oversized pencils in painted steel tins.
	for _,px in ipairs({40,98}) do
		local z=if px==-35 then 20 else -30
		local base=cf(px,0,z)
		for _,t in ipairs({{7.5,15,12,teal},{.6,.65,12.4,ink},{14.65,1.1,12.5,brass},{15,.25,11,ink},{13,.22,12.1,cream},{3,.28,12.1,cream}}) do
			C.round(scene,v(t[2],t[3],t[3]),base*cf(0,t[1],0)*rot(0,0,math.pi/2),t[4],metal)
		end
		for i=1,8 do
			local h=rng:NextNumber(7,18)
			local pen=base*rot(0,i*math.pi/4,0)*cf(3.65,14,0)*rot(0,0,-.12-(i%3)*.07)
			local col=({"EC6241","343F77","E5AC27","449D83"})[i%4+1]
			C.round(scene,v(h,2.1,2.1),pen*cf(0,h/2,0)*rot(0,0,math.pi/2),col)
			C.round(scene,v(1.35,2.2,2.2),pen*cf(0,h,0)*rot(0,0,math.pi/2),"CFD8CC",metal)
			C.round(scene,v(1.6,2,2),pen*cf(0,h+1.35,0)*rot(0,0,math.pi/2),"FF9B86")
		end
	end
	local ruler=cf(36,.26,-12)*rot(0,-.012,0)
	box(v(86,.5,5),ruler,"EDB458",wood,true)
	for i=0,80 do
		local length=if i%5==0 then 2.45 else 1.15
		box(v(.083,.03,length),ruler*cf(-40+i,.263,2.5-length/2),ink)
		if i%5==0 then
			local label=box(v(2,.03,1.65),ruler*cf(-40+i,.263,-1.3),"EDB458")
			C.label(label,tostring(i/5),ink,Enum.NormalId.Top,32)
		end
	end
	for i,p in ipairs({{-22,8,.27},{39,33,-.28},{67,35,.07},{102,-22,.1}}) do
		local pad=cf(p[1],0,p[2])*rot(0,p[3],0)
		box(v(20,.04,24),pad*cf(0,.04,0),"FFFAE5")
		for j=-7,7 do box(v(19,.02,.052),pad*cf(0,.07,1.4*j),"9FCDDB") end
		box(v(.06,.022,23.5),pad*cf(-7,.075,0),"D45D59")
		local offset=pad*cf(3,.2,1)*rot(0,-.235,0)
		box(v(9,1,9),offset*cf(0,.35,0),({"F7B143","EF8765","94C684","F6C544"})[i],nil,true)
		box(v(9,.04,9),offset*cf(0,.87,0),({"FFDF76","FFA88E","B1E4A1","FFDC7C"})[i])
		C.clip(scene,pad*cf(-3,.18,-9)*rot(0,.6,0),ink)
		C.clip(scene,pad*cf(-5,.18,5)*rot(0,-1.1,0),"D94F39")
	end
	for _,a in ipairs({{2,-15,.17},{82,21,-.37},{-20,25,-.2}}) do
		local base=cf(a[1],1.7,a[2])*rot(0,a[3],0)
		box(v(12,3.4,5.6),base,"F1857A",nil,true)
		box(v(6.6,3.53,5.74),base*cf(.6,0,0),ink)
		box(v(4.5,3.57,5.77),base*cf(.6,0,0),cream)
	end
	local spot=Instance.new("SpawnLocation")
	spot.Name="At the point"
	spot.Anchored=true spot.CanCollide=false spot.Transparency=1 spot.Duration=0
	spot.Size=v(2,.2,2) spot.Position=v(6,.05,15)
	spot.Parent=scene
end
