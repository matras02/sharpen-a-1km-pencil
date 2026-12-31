-- Two local meshes. The pose origin is the lowest cutting edge of the drum.
local Mesh=require(script.Parent.Mesh)
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local pi=math.pi
local up=R(-pi/2,0,0)
local radius=.77
local ink,navy,blue,steel,bright,ivory=1,2,3,4,5,6
local wine,oxide,red,coral,bronze,brass,gold=7,8,9,10,11,12,13
local palette={
	0x151618,0x292D2F,0x484F4F,0x818786,0xBEC2BE,0xF5E3BC,
	0x51231B,0x7D2D1E,0xA94529,0xC76039,0x794221,0xC39552,0xDEC092,
}

-- Counterclockwise convex sections in XY, swept along local +Z.
local function builder()
	local data={c=palette,v={},f={}}
	local v,f=data.v,data.f
	local function vertex(p)
		local n=#v
		v[n+1],v[n+2],v[n+3]=p.X,p.Y,p.Z
		return n/3+1
	end
	local function tri(a,b,c,k)
		local n=#f
		f[n+1],f[n+2],f[n+3],f[n+4]=a,b,c,k
	end
	local function cap(row,k,reverse)
		for j=2,#row-1 do
			if reverse then tri(row[1],row[j+1],row[j],k)
			else tri(row[1],row[j],row[j+1],k) end
		end
	end
	local function band(a,b,k)
		for i=1,#a do
			local j=i%#a+1
			local tint=if type(k)=="table" then k[i] else k
			tri(a[i],a[j],b[j],tint)
			tri(a[i],b[j],b[i],tint)
		end
	end
	local function block(cf,x,y,z,bevel,wall,front,back)
		local a,b={},{}
		x*=.5 y*=.5 z*=.5
		local outline={x,y-bevel,x-bevel,y,-x+bevel,y,-x,y-bevel,
			-x,-y+bevel,-x+bevel,-y,x-bevel,-y,x,-y+bevel}
		for i=1,#outline,2 do
			local u,w=outline[i],outline[i+1]
			a[#a+1]=vertex(cf*V(u,w,-z))
			b[#b+1]=vertex(cf*V(u,w,z))
		end
		cap(a,back or front,true) band(a,b,wall) cap(b,front,false)
	end
	local function shaft(cf,sides,sections)
		local last
		for i,s in ipairs(sections) do
			local ring={}
			for j=1,sides do
				local a=(j-.5)*2*pi/sides
				ring[j]=vertex(cf*V(math.cos(a)*s[2],math.sin(a)*s[2],s[1]))
			end
			if last then band(last,ring,s[3]) else cap(ring,s[3],true) end
			if i==#sections then cap(ring,s[4] or s[3],false) end
			last=ring
		end
	end
	local function knife(cf)
		local a,b={},{}
		for j,p in ipairs({{-.13,-.49},{-.10,-.69},{0,-radius},{.08,-.74},{.11,-.49}}) do
			a[j]=vertex(cf*V(p[1],p[2],-1.11))
			b[j]=vertex(cf*V(p[1],p[2],1.11))
		end
		cap(a,steel,true) band(a,b,{steel,ivory,bright,blue,navy}) cap(b,bright,false)
	end
	return data,block,shaft,knife
end

local function housing()
	local data,box,shaft=builder()
	-- Separate toe and heel leave the entire centre of the cutter exposed.
	for _,s in ipairs({-1,1}) do
		box(F(s*1.56,.19,0)*up,1.58,2.77,.16,.17,steel,bright,navy)
		box(F(s*1.54,.35,0)*up,1.54,2.68,.17,.19,navy,ink)
		box(F(s*1.50,.64,0),1.46,.57,2.41,.16,oxide,red)
		box(F(s*1.45,.922,0)*up,1.39,2.28,.13,.14,red,coral)
	end
	-- Cast arches bridge the two shoes above the central arbor.
	box(F(0,1.56,0)*up,2.18,2.18,.19,.16,red,coral)
	for _,s in ipairs({-1,1}) do
		local side=F(0,0,1.2*s)*R(0,if s==1 then 0 else pi,0)
		box(side*F(0,1,0),2.68,1.29,.21,.38,oxide,red)
		box(side*F(0,1.49,.114),1.48,.113,.044,.052,brass,gold)
		shaft(side*F(0,radius,0),12,{
			{.068,.746,wine},{.143,.746,oxide},{.186,.698,coral},
			{.188,.655,ink,navy},
		})
		for _,x in ipairs({-1.84,1.84}) do
			shaft(side*F(x,.67,0),6,{{-.023,.137,ink},{.065,.137,navy},{.097,.106,steel,ivory}})
		end
		for j=0,2 do
			box(side*F((-1.585+j*.158)*s,.692,.066)*R(0,0,-s*.27),.091,.277,.118,.03,wine,ink)
		end
	end
	-- Rear open handle, raised above the motor on two sloping struts.
	box(F(-1.493,1.035,0)*up,1.4,1.36,.2,.13,wine,oxide)
	box(F(-1.798,1.79,0)*R(0,0,.236),.474,1.63,.808,.127,red,coral)
	box(F(-.352,2.005,0)*R(0,0,.29),.39,1.07,.72,.098,oxide,red)
	box(F(-1.27,2.51,0),1.97,.45,.84,.17,blue,navy)
	box(F(-1.239,2.51,0),1.337,.535,.91,.138,navy,ink)
	for _,x in ipairs({-1.913,-.566}) do
		box(F(x,2.51,0)*R(0,pi/2,0),.96,.572,.117,.164,brass,gold)
	end
	box(F(-.759,2.171,0)*R(0,0,.21),.51,.205,.57,.076,bronze,brass)

	-- Brass depth dial and a second palm grip at the toe.
	local dial=F(1.581,0,0)*up
	shaft(dial,10,{
		{.963,.504,oxide},{1.085,.504,bronze},{1.144,.451,gold},
		{1.274,.451,brass},{1.289,.321,bronze},{1.624,.32,blue},
		{1.778,.612,navy},{2.046,.612,ink},{2.169,.494,blue,navy},
	})
	shaft(dial,8,{{2.14,.28,bronze},{2.198,.28,brass,gold}})
	box(dial*F(.471,0,1.192),.151,.147,.145,.041,ivory,ivory)
	return data
end

local function rotor()
	local data,box,shaft,knife=builder()
	shaft(F(),12,{{-1.19,.562,ink},{1.19,.562,navy}})
	for i=0,5 do knife(R(0,0,pi*i/3)) end
	for _,s in ipairs({-1,1}) do
		local side=R(0,if s==1 then 0 else pi,0)
		shaft(side,12,{
			{1.378,.591,ink},{1.429,.591,blue},{1.476,.534,bright,navy},
		})
		for j=0,2 do
			local spoke=side*R(0,0,2*pi*j/3)
			box(spoke*F(.313,.046,1.484)*R(0,0,.31),.368,.173,.066,.059,bronze,brass)
		end
		shaft(side,6,{
			{1.476,.245,bronze},{1.55,.245,brass},{1.6,.184,gold,ivory},
		})
	end
	return data
end

return function(parent)
	local body,bodyMesh=Mesh.build(housing(),"Enamel power planer")
	local head,headMesh=Mesh.build(rotor(),"Six knives")
	local api={bodyMesh=bodyMesh,headMesh=headMesh}
	local baseSize,basePivot=body.Size,body.PivotOffset.Position
	local headSize,headPivot=head.Size,head.PivotOffset.Position
	local oldLevel,offset
	function api:step(pose,angle,level,stowed)
		level=math.clamp(level or 0,0,5)
		local scale=(1+.05*level)*(if stowed then .34 else .91)
		if scale~=oldLevel then
			oldLevel=scale
			body.Size=baseSize*scale
			body.PivotOffset=F(basePivot*scale)
			head.Size=headSize*scale
			head.PivotOffset=F(headPivot*scale)
			offset=F(0,radius*scale,0)
		end
		body:PivotTo(pose)
		head:PivotTo(pose*offset*R(0,0,angle))
	end
	api:step(F(),0,0)
	body.Material=Enum.Material.Metal
	head.Material=Enum.Material.Metal
	body.Parent=parent
	head.Parent=parent
	return api
end
