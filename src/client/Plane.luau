-- Bench sharpener. Three local meshes share a palette, but have independent
-- pivots: the bed, the input shaft (+Z), and the collet (+X).
local Mesh = require(script.Parent.Mesh)
local V, CF, R = Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
local up = R(-pi/2, 0, 0)
local along = R(0, pi/2, 0)
local axle = CF(-7.7, 4.95, 2.2)
local spindle = CF(6.4, 5.4, 0)

-- Dark cut edges, saturated enamel planes and narrow hand-painted highlights.
local palette = {
	0x14202B, 0x25394B, 0x446175, 0x8197A1, 0xC6D5CF,
	0x762422, 0xB33529, 0xD94832, 0xF3714A,
	0x985424, 0xD78A30, 0xFFBD4D, 0xFFE195, 0xFFF0CA,
	0x251F22, 0x202B32,
}
local ink, navy, blue, steel, bright = 1, 2, 3, 4, 5
local wine, oxide, red, coral = 6, 7, 8, 9
local bronze, ochre, brass, gold, ivory = 10, 11, 12, 13, 14
local rubber, slate = 15, 16

-- Profiles run counterclockwise in local XY and advance along Z. No normal
-- sharing across facets: every bevel and every tooth has a distinct edge.
local function builder()
	local data = {c = palette, v = {}, f = {}}
	local v, f = data.v, data.f
	local function vertex(p)
		local i = #v
		v[i+1], v[i+2], v[i+3] = p.X, p.Y, p.Z
		return i/3 + 1
	end
	local function tri(a,b,c,k)
		local i = #f
		f[i+1], f[i+2], f[i+3], f[i+4] = a,b,c,k
	end
	local function band(a,b,k)
		for i=1,#a do
			local j=i%#a+1
			tri(a[i],a[j],b[j],k)
			tri(a[i],b[j],b[i],k)
		end
	end
	local function cap(row,k,reverse)
		for i=2,#row-1 do
			if reverse then tri(row[1],row[i+1],row[i],k)
			else tri(row[1],row[i],row[i+1],k) end
		end
	end
	local function poly(pose,shape,z)
		local row={}
		for i=1,#shape,2 do
			row[#row+1]=vertex(pose*V(shape[i],shape[i+1],z))
		end
		return row
	end
	local function prism(pose,outline,z1,z2,wall,face)
		local a,b=poly(pose,outline,z1),poly(pose,outline,z2)
		cap(a,wall,true)
		band(a,b,wall)
		cap(b,face,false)
	end
	-- Each entry is {depth, width, height, corner clip, incoming band}.
	local function casting(pose,profile)
		local prev
		for i,s in ipairs(profile) do
			local x,y,c=s[2]*.5,s[3]*.5,s[4]
			local row=poly(pose,{x,y-c, x-c,y, -x+c,y, -x,y-c,
				-x,-y+c, -x+c,-y, x-c,-y, x,-y+c},s[1])
			if prev then band(prev,row,s[5]) else cap(row,s[5],true) end
			if i==#profile then cap(row,s[6] or s[5],false) end
			prev=row
		end
	end
	local function panel(pose,w,h,d,clip,wall,face)
		casting(pose,{{-d/2,w,h,clip,wall},{d/2,w,h,clip,wall,face}})
	end
	-- A closed path in the axial section produces a hollow ring, including
	-- its end faces and bore. A free path is capped to produce a solid.
	local function turn(pose,n,section,hollow)
		local first,prev
		for i,s in ipairs(section) do
			local row={}
			for j=0,n-1 do
				local a=(j+.5)*2*pi/n
				row[j+1]=vertex(pose*V(s[2]*math.cos(a),s[2]*math.sin(a),s[1]))
			end
			if prev then band(prev,row,s[3]) else first=row end
			if i==#section then
				if hollow then band(row,first,section[1][3])
				else cap(first,section[1][3],true) cap(row,s[4] or s[3],false) end
			end
			prev=row
		end
	end
	local function bolt(pose,r,face)
		turn(pose,6,{{0,r,ink},{r*.38,r,navy},{r*.56,r*.81,steel,face or bright}})
	end

	-- Machine the toothed rim as one continuous annulus. Each flank is
	-- tapered and the front perimeter has a stepped polished chamfer.
	local function gear()
		local count=18
		local function ring(z,outer,inner)
			local row={}
			for j=0,count-1 do
				for corner,t in ipairs({-.40,-.245,.245,.40}) do
					local a=(j+t)*2*pi/count
					local r=if corner==1 or corner==4 then inner else outer
					row[#row+1]=vertex(V(r*math.cos(a),r*math.sin(a),z))
				end
			end
			return row
		end
		local a=ring(-.235,2.93,2.64)
		local b=ring(.025,2.93,2.64)
		local c=ring(.105,2.85,2.56)
		local d=ring(.105,2.24,2.24)
		local e=ring(.034,2.16,2.16)
		local g=ring(-.235,2.16,2.16)
		band(a,b,ink)
		band(b,c,steel)
		band(c,d,navy)
		band(d,e,blue)
		band(e,g,ink)
		band(g,a,navy)
	end
	return data,casting,panel,turn,prism,bolt,gear
end

local function bench()
	local data,casting,panel,turn,_,bolt=builder()

	-- One cast-iron bed with a gold pinstripe and a broad shadow gap.
	for _,x in ipairs({-10.08,6.42}) do
		for _,z in ipairs({-1.89,1.89}) do
			panel(CF(x,.16,z)*up,1.62,1.24,.32,.21,rubber,slate)
		end
	end
	casting(CF(-1.75,0,0)*up,{
		{.23,18.55,5.61,.39,ink},{.38,18.9,5.9,.45,navy},
		{.52,18.9,5.9,.45,ink},{.59,18.9,5.9,.45,brass},
		{.98,18.9,5.9,.45,navy},{1.12,18.62,5.62,.39,blue,navy},
	})

	-- Removable tray. The landing plane is at y=1.30 and the front
	-- return only rises by .23, so it leaves the cut visible.
	local tray=CF(.54,0,.07)*up
	casting(tray,{
		{1.09,9.33,4.93,.16,ink},{1.25,9.33,4.93,.16,steel},
		{1.30,9.1,4.62,.12,blue,slate},
	})
	for _,z in ipairs({-2.37,2.51}) do
		panel(CF(.54,1.38,z)*up,9.34,.27,.3,.075,navy,bright)
	end
	for _,x in ipairs({-4.1,5.18}) do
		panel(CF(x,1.38,.07)*up,.2,4.64,.3,.055,navy,steel)
	end
	panel(CF(.54,.91,2.977),8.95,.89,.16,.13,ink,blue)
	panel(CF(.54,.91,3.073),8.61,.68,.054,.09,steel,navy)
	for _,s in ipairs({-1,1}) do
		bolt(CF(.54+s*4.02,.91,3.093),.136)
		panel(CF(.54+s*.91,.91,3.22),.27,.39,.39,.075,ochre,brass)
	end
	panel(CF(.54,.91,3.44),2.13,.22,.21,.067,ochre,gold)

	-- Angular motor housing with a tapered cap and a recessed dial.
	local housing=CF(-7.7,0,-.38)*up
	casting(housing,{
		{1.10,6.9,4.78,.42,wine},{1.41,6.9,4.78,.42,oxide},
		{1.64,6.55,4.17,.48,coral},{2.18,6.55,4.17,.48,red},
		{2.70,6.87,4.17,.48,oxide},{6.81,6.87,4.17,.48,red},
		{7.60,6.12,4.17,.46,red},{8.12,5.04,3.73,.37,coral,red},
	})
	casting(housing,{
		{8.10,4.56,3.26,.28,wine},{8.21,4.56,3.26,.28,oxide},
		{8.32,4.33,3.03,.22,coral,red},
	})
	for i=-2,2 do
		panel(CF(-7.7+i*.65,8.329,-.38)*up,.34,1.96,.047,.09,coral,wine)
	end
	for i=0,3 do
		panel(CF(-4.263,3.15+i*.39,-.38)*along,2.44,.18,.049,.072,coral,wine)
	end
	turn(axle,24,{
		{-.8,3.11,wine},{-.43,3.11,oxide},{-.36,3.04,coral},
		{-.36,2.91,ivory},{-.324,2.86,brass},{-.324,2.25,oxide},
		{-.38,2.16,wine,wine},
	})
	for _,side in ipairs({-1,1}) do
		bolt(CF(-7.7+side*2.66,2.33,1.69),.198)
		bolt(CF(-7.7+side*2.49,7.15,1.69),.17)
	end

	-- Flared pedestal. The fixed bearing shell and the rotating collet
	-- are concentric but have clearance both radially and axially.
	local stand=CF(6.4,0,0)*up
	casting(stand,{
		{1.1,2.18,5.13,.29,wine},{1.42,2.18,5.13,.29,oxide},
		{1.62,1.88,4.80,.24,coral},{1.62,1.32,4.22,.22,red},
		{2.08,1.13,3.31,.2,oxide},{3.59,1.13,3.31,.20,red,oxide},
	})
	panel(CF(6.4,2.56,1.656),.62,1.37,.18,.13,oxide,coral)
	bolt(CF(6.4,2.44,1.736),.183)
	turn(spindle*along,20,{
		{-.569,2.46,bronze},{-.48,2.55,coral},{.48,2.55,red},
		{.569,2.46,oxide},{.569,2.2,brass},{-.569,2.2,ink},
	},true)
	-- Brass oil port with a slotted screw.
	panel(CF(6.4,5.4,2.53),.78,.78,.09,.16,wine,brass)
	bolt(CF(6.4,5.4,2.565),.254)
	panel(CF(6.4,5.4,2.713)*R(0,0,-.64),.343,.068,.025,.02,navy,ink)
	return data
end

local function flywheel()
	local data,_,_,turn,prism,bolt,gear=builder()
	gear()
	for i=0,5 do
		local ray=R(0,0,(i+.5)*pi/3)
		prism(ray,{.45,-.29, 2.26,-.175, 2.26,.175, .45,.29},-.195,-.015,ink,blue)
		bolt(ray*CF(2.38,0,.097),.115,bright)
	end
	turn(CF(),24,{
		{-.42,.75,ink},{.026,.75,navy},{.116,.66,steel},
		{.116,.565,ivory},{.22,.565,blue,navy},
	})

	-- A forged crank with an inset brass fillet, steel pin and a dark
	-- counterweight opposite the handle.
	turn(CF(-1.83,0,0),12,{{-.045,.52,ink},{.201,.52,navy},{.264,.46,steel,blue}})
	prism(CF(),{-1.85,-.22, 0,-.415, 2.45,-.32, 2.45,.32, 0,.415, -1.85,.22},.17,.43,bronze,ivory)
	prism(CF(),{.25,-.183, 2.39,-.115, 2.39,.115, .25,.183},.42,.451,ochre,brass)
	bolt(CF(-1.83,0,.422),.184,navy)
	turn(CF(),16,{{.125,.53,ink},{.44,.53,bronze},{.502,.47,brass,navy}})
	bolt(CF(0,0,.486),.31,ivory)

	-- Axis-aligned grip centre is at local (2.4,0,1.05), i.e. z=3.25.
	local grip=CF(2.4,0,1.05)
	turn(grip,16,{
		{-.90,.435,bronze},{-.6,.435,ochre},{-.56,.39,gold},
		{-.51,.39,navy},{-.48,.573,blue},{-.412,.64,ivory},
		{-.287,.64,brass},{-.22,.575,ochre},{.22,.575,brass},
		{.321,.697,gold},{.482,.697,brass},{.571,.61,ivory,brass},
	})
	turn(grip,16,{{.54,.383,bronze},{.602,.383,ochre},{.638,.334,gold,navy}})
	bolt(grip*CF(0,0,.63),.205,bright)
	return data
end

local function collet()
	local data,_,panel,turn=builder()
	-- Even halfway across a flat, 1.81*cos(pi/36) > 1.80. No facet
	-- intersects the revolving pencil corners, including on the end caps.
	turn(along,36,{
		{-1.1,2.24,brass},{-1,2.355,gold},{-.673,2.355,navy},
		{-.618,2.28,steel},{-.618,2.12,blue},{.618,2.12,ink},
		{.618,2.28,blue},{.673,2.355,steel},{1,2.355,navy},
		{1.1,2.24,brass},{1.1,1.946,ochre},{1.02,1.81,gold},
		{-1.02,1.81,ink},{-1.1,1.946,ochre},
	},true)
	for i=0,11 do
		local ray=along*R(0,0,i*pi/6)
		for _,s in ipairs({-1,1}) do
			local key=i%3==0
			panel(ray*CF(2.388,0,s*.838),.136,.406,.314,.043,
				key and brass or blue, key and gold or steel)
		end
	end
	return data
end

return function(parent)
	local api={keep={}}
	local function mount(raw,name,pose)
		local part,em=Mesh.build(raw,name)
		table.insert(api.keep,em)
		part:PivotTo(pose)
		part.Parent=parent
		return part
	end

	mount(bench(),"Enamel sharpener and tray",CF())
	local wheel=mount(flywheel(),"Crank and flywheel",axle)
	local chuck=mount(collet(),"Rotary chuck",spindle)
	function api:step(angle,spin)
		wheel:PivotTo(axle*R(0,0,angle))
		chuck:PivotTo(spindle*R(spin,0,0))
	end
	return api
end
