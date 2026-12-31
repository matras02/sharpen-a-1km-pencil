-- Bench plane. Contact frame = sharpened edge at the origin, sole riding
-- on Y=0, toe pointing in +X. The cutting iron and cap have no moving drum.
local Mesh=require(script.Parent.Mesh)
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local pi=math.pi
local up=R(-pi/2,0,0)
local black,japan,blue,lip,gun,satin,silver,bright=1,2,3,4,5,6,7,8
local ochre,brass,gold,root,bark,walnut,polish=9,10,11,12,13,14,15
local palette={
	0x11151A,0x1C272E,0x30414B,0x54676B,0x63696A,0x9EA3A1,0xD5D5C9,0xFFF2D3,
	0x845326,0xC68B3D,0xF5C979,0x421F15,0x6E3320,0x984923,0xB66534,
}
local function builder(wood)
	local data={c=palette,v={},f={},smoothingGroups={},uv=if wood then {} else nil}
	local v,f,g=data.v,data.f,data.smoothingGroups
	local function vertex(p)
		local n=#v
		v[n+1],v[n+2],v[n+3]=p.X,p.Y,p.Z
		local id=n/3+1
		if wood then
			-- The knob was turned end-on. The rear grip follows the grain
			-- of a separate board with its fibres inclined along the tote.
			local u=if p.X>0 then p.Y*.43 else p.Y*.30+(p.X+2.2)*.14
			local a=if p.X>0 then (p.X-1.6)*.43 else (p.X+2.1)*.39
			data.uv[id]=Vector2.new(.035+u,.5+a+p.Z*.31)
		end
		return id
	end
	local function tri(a,b,c,k,normal)
		local n=#f
		f[n+1],f[n+2],f[n+3],f[n+4]=a,b,c,k
		g[#g+1]=normal
	end
	local function cap(row,k,reverse)
		for j=2,#row-1 do
			if reverse then tri(row[1],row[j+1],row[j],k,7)
			else tri(row[1],row[j],row[j+1],k,7) end
		end
	end
	-- Rings advance along local +Z, counterclockwise in the XY plane.
	local function band(a,b,k,group)
		for i=1,#a do
			local j=i%#a+1
			local c=if type(k)=="table" then k[i] else k
			local normal=group or (i%2+1)
			tri(a[i],a[j],b[j],c,normal)
			tri(a[i],b[j],b[i],c,normal)
		end
	end
	-- Machine a thin plate parallel to XZ, with a plan radius and bright
	-- break on the top edge. The mounting frame sits on its lower surface.
	local function plate(cf,length,width,h,r,tint,top,bevel,edge)
		cf=cf*up
		local function ring(at,inset)
			local row={}
			for i=0,3 do
				local x=(if i==0 or i==3 then 1 else -1)*(length*.5-r)
				local y=(if i<2 then 1 else -1)*(width*.5-r)
				for j=0,2 do
					local a=i*pi/2+j*pi/4
					table.insert(row,vertex(cf*V(x+(r-inset)*math.cos(a),y+(r-inset)*math.sin(a),at)))
				end
			end
			return row
		end
		local a,b=ring(0,0),ring(h-(bevel or 0),0)
		cap(a,tint,true) band(a,b,tint)
		if bevel then
			local c=ring(h,bevel)
			band(b,c,edge or top,3)
			b=c
		end
		cap(b,top,false)
	end
	-- Profile stations allow the grip to vary in width, depth and rake.
	-- Each record = height, radius X, tint, offset X, radius Z, normal ID.
	local function lathe(cf,sides,profile)
		local last
		for i,p in ipairs(profile) do
			local row={}
			for j=1,sides do
				local a=2*pi*j/sides
				row[j]=vertex(cf*V((p[4] or 0)+p[2]*math.cos(a),(p[5] or p[2])*math.sin(a),p[1]))
			end
			if last then band(last,row,p[3],p[6] or 1) else cap(row,p[3],true) end
			if i==#profile then cap(row,p[3],false) end
			last=row
		end
	end
	return data,vertex,band,cap,plate,lathe
end

local function casting()
	local data,vertex,band,cap,plate,lathe=builder(false)
	-- The two halves of the ground sole leave an open mouth at the iron.
	for _,s in ipairs({-1,1}) do
		local x0,x1=if s<0 then -2.94 else .225,if s<0 then -.038 else 2.73
		local base=F((x0+x1)/2,0,0)
		plate(base,x1-x0,2.025,.132,.18,satin,silver,.028,bright)
		plate(base*F(0,.122,0),x1-x0-.04,1.976,.105,.17,japan,japan,.032,lip)
	end
	-- A single continuous raised cheek on each side, following the frog.
	local profile={
		{-2.73,.26},{-2.61,.305},{-2.24,.317},{-1.91,.37},
		{-1.58,.48},{-1.27,.68},{-.94,.94},{-.74,1.055},{-.55,1.096},
		{-.31,1.07},{-.15,1.01},{.055,.851},{.284,.61},{.47,.473},
		{.73,.389},{1.17,.348},{2.18,.321},{2.41,.295},{2.51,.252},
	}
	for _,s in ipairs({-1,1}) do
		local last
		for i,p in ipairs(profile) do
			local x,y=p[1],p[2]
			local function corner(h,z) return vertex(V(x,h,.91*s+z)) end
			local row={corner(.061,-.088),corner(y-.042,-.088),corner(y,-.045),
				corner(y,.045),corner(y-.042,.088),corner(.061,.088)}
			if last then
				band(last,row,{if s<0 then blue else japan,lip,satin,lip,if s>0 then blue else japan,black})
			else cap(row,japan,true) end
			if i==#profile then cap(row,japan,false) end
			last=row
		end
	end

	local function fastener(cf,r,h)
		lathe(cf*up,12,{{0,r,ochre},{h*.7,r,brass},{h,.83*r,gold,nil,nil,2}})
		plate(cf*F(0,h,0)*R(0,.48,0),1.49*r,.32*r,.005,.12*r,ochre,black)
	end
	-- Cast iron frog and fine adjuster on the back of the blade.
	plate(F(-.815,.209,0),1.13,1.41,.284,.105,japan,blue,.057,lip)
	local bed=R(0,0,-.96)
	local function seat(rise,thick)
		return bed*F(-rise,thick,0)
	end
	plate(seat(.944,-.338),1.431,1.26,.295,.105,blue,lip,.037,lip)
	local depth=F(-1.04,.91,0)*R(0,0,1.29)
	lathe(depth*up,10,{{-.24,.075,gun},{.354,.075,satin}})
	local nut=depth*F(0,.27,0)
	lathe(nut*up,20,{{0,.251,ochre},{.042,.291,brass},{.211,.291,ochre},
		{.239,.266,gold,nil,nil,2},{.244,.2,brass,nil,nil,3}})
	for j=1,22 do
		local cf=nut*R(0,j*2*pi/22,0)*F(.291,0,0)
		local a,b={},{}
		for i=1,3 do
			local x,z=if i==2 then .024 else -.004,(i-2)*.031
			a[i]=vertex(cf*V(x,.042,z))
			b[i]=vertex(cf*V(x,.211,z))
		end
		band(b,a,{brass,gold,ochre})
	end
	fastener(nut*F(0,.241,0),.105,.034)

	-- Laminated blade, relieved end of the chip breaker and lever cap.
	-- +X along the local plate points down the bed towards the work.
	plate(seat(1.09,-.053),2.157,1.576,.109,.066,gun,satin,.015,silver)
	plate(seat(.051,-.017),.10,1.57,.087,.026,silver,bright,.014,silver)
	plate(seat(.961,.056),1.64,1.535,.092,.057,satin,silver,.024,bright)
	plate(seat(1.122,.145),1.384,1.37,.153,.135,gun,satin,.05,silver)
	plate(seat(.575,.296),.258,1.347,.045,.086,silver,bright,.016,bright)
	plate(seat(1.34,.297),1.094,.943,.062,.157,satin,silver,.028,bright)
	plate(seat(1.277,.356),.674,.4,.018,.167,gun,japan)
	fastener(seat(1.102,.371),.224,.105)
	-- The release cam pivots in a rolled steel socket at the top.
	lathe(seat(1.722,.372),14,{{-.497,.143,gun},{-.464,.159,silver},
		{.464,.159,gun,nil,nil,2},{.497,.143,silver,nil,nil,3}})
	plate(seat(1.98,.388)*R(0,0,-.235),.575,.76,.14,.12,gun,satin,.047,silver)
	for _,s in ipairs({-1,1}) do
		local pin=seat(1.722,.372)*F(0,0,.495*s)*R(s*pi/2,0,0)
		fastener(pin,.088,.035)
	end
	-- Front and rear handle sockets; the raised rings secure the end grain.
	local post=F(1.584,0,0)
	lathe(post*up,18,{{.216,.515,japan},{.324,.515,blue},{.357,.457,lip,nil,nil,2},
		{.392,.437,brass,nil,nil,3}})
	plate(F(-2.024,.213,0),1.418,.93,.124,.234,japan,blue,.039,lip)
	fastener(post*F(0,1.978,0),.142,.055)
	fastener(F(-2.04,2.468,0),.148,.051)
	return data
end

local function grips()
	local data,_,_,_,_,lathe=builder(true)
	-- Bell foot, scooped waist and rounded palm of the front knob.
	lathe(F(1.584,0,0)*up,20,{
		{.385,.413,root},{.427,.463,bark},{.488,.455,walnut},
		{.535,.407,polish},{.552,.372,root,nil,nil,2},{.59,.374,bark,nil,nil,3},
		{.693,.318,walnut},{.846,.265,walnut},{.964,.262,walnut},
		{1.077,.292,walnut},{1.223,.397,bark},{1.348,.463,walnut},
		{1.485,.493,walnut},{1.608,.482,walnut},{1.738,.441,walnut},
		{1.851,.364,polish},{1.939,.27,polish},{1.987,.162,walnut},
	})
	-- One swept oval for the tote, from flared heel to the recurved horn.
	lathe(up,16,{
		{.332,.622,root,-2.015,.411},{.385,.656,bark,-2.015,.424},
		{.474,.631,walnut,-2.027,.417},{.545,.548,walnut,-2.046,.394},
		{.625,.444,polish,-2.084,.358},{.748,.365,walnut,-2.132,.328},
		{.921,.323,walnut,-2.163,.308},{1.16,.314,walnut,-2.14,.309},
		{1.423,.311,walnut,-2.063,.323},{1.663,.314,walnut,-1.972,.323},
		{1.878,.315,walnut,-1.915,.302},{2.014,.365,bark,-1.931,.307},
		{2.138,.444,walnut,-1.994,.327},{2.235,.557,walnut,-2.112,.341},
		{2.318,.627,walnut,-2.217,.343},{2.397,.583,polish,-2.236,.324},
		{2.454,.443,polish,-2.171,.268},{2.484,.229,walnut,-2.067,.191},
	})
	return data
end

return function(parent,grain)
	local body,bodyMesh=Mesh.build(casting(),"Bench plane · iron")
	local handle,handleMesh=Mesh.build(grips(),"Bench plane · walnut")
	body.Material=Enum.Material.Metal
	body.Reflectance=.035
	if grain then handle.TextureContent=Content.fromObject(grain) end
	handle.Reflectance=.014
	local api={bodyMesh=bodyMesh,handleMesh=handleMesh}
	local baseSize,basePivot=body.Size,body.PivotOffset.Position
	local gripSize,gripPivot=handle.Size,handle.PivotOffset.Position
	local oldScale
	function api:step(pose,_angle,level,stowed)
		local scale=if stowed then .33 else 1+.018*math.clamp(level or 0,0,5)
		if scale~=oldScale then
			oldScale=scale
			body.Size=baseSize*scale
			body.PivotOffset=F(basePivot*scale)
			handle.Size=gripSize*scale
			handle.PivotOffset=F(gripPivot*scale)
		end
		-- While carried the incoming frame is the hand, not the mouth.
		if stowed then pose=pose*F(2.05*scale,-1.48*scale,0) end
		body:PivotTo(pose)
		handle:PivotTo(pose)
	end
	api:step(F(),0,0)
	body.Parent=parent
	handle.Parent=parent
	return api
end
