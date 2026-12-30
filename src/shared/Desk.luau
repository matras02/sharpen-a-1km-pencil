-- All authored scenery can be rebuilt in an empty place or previewed in Studio.
return function()
	local C=require(script.Parent.Craft)
	local lighting=game:GetService("Lighting")
	lighting.ClockTime=14.3
	lighting.GeographicLatitude=31
	lighting.Brightness=2.2
	lighting.Ambient=Color3.fromRGB(119,111,118)
	lighting.OutdoorAmbient=Color3.fromRGB(160,166,173)
	lighting.GlobalShadows=true
	lighting.EnvironmentDiffuseScale=.45
	lighting.EnvironmentSpecularScale=.35
	lighting.ShadowSoftness=.33
	lighting.ExposureCompensation=.03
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
		box(v(170,.42,10.42),cf(38,-.21,j*10.44),({"DA945E","E4A36B","D8965E","E1A06B"})[j%4+1],wood,true)
	end
	-- Painted classroom walls, recessed windows, rails and distant shelves.
	for _,sign in ipairs({1,-1}) do
		box(v(200,114,2),cf(38,40,sign*51),"96C5C6")
		box(v(200,21,1),cf(38,1,sign*49.8),"427D80",wood)
		box(v(200,1.5,2),cf(38,12,sign*49),"336468")
		box(v(200,.48,2.1),cf(38,12.95,sign*49),cream)
		for j=-6,6 do box(v(.52,22,1),cf(40+j*14,1,sign*49),"326366") end
		box(v(162,2,4.2),cf(35,16,sign*47),cream)
		for j=-2,2 do
			local x=35+30*j
			box(v(30,40,.8),cf(x,37,sign*48),"FBE6B5")
			box(v(27.5,38,1),cf(x,37,sign*47.7),"BDE6F4",Enum.Material.SmoothPlastic)
			box(v(1.05,40,1.3),cf(x,37,sign*46.9),cream)
			box(v(30,1.05,1.3),cf(x,35,sign*46.9),cream)
		end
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
	for _,px in ipairs({-35,40,98}) do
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
