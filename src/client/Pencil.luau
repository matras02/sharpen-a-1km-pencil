-- Shared edges all the way from the fractured graphite face to the eraser.
-- The conical cutter intersects a real polygon, leaving scallops in the paint.
local kit=game:GetService("ReplicatedStorage").Pencil
local C,B=require(kit.Craft),require(kit.Balance)
local Mesh=require(script.Parent.Mesh)
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local tau=math.pi*2
local N=48
local function blank(spec)
	local raw={v={},f={},c={
		0x25212A,0x413947,0x1B1A21,0x575360,
		0xF5C27E,0xEAA963,0xF8CD8D,0xFEDB9F,0xE9AC68,0xD78A46,
		spec.body,spec.edge,spec.stripe,0xFFE198,0xC58139,spec.cap,
		0x9E7D59,0xD9B383,0xFFE9BF,spec.rubber,0xBA5140,
	}}
	local function vertex(p)
		local v=raw.v
		v[#v+1]=p.X v[#v+1]=p.Y v[#v+1]=p.Z
		return #v/3
	end
	local function tri(a,b,c,k)
		local f=raw.f
		f[#f+1]=a f[#f+1]=b f[#f+1]=c f[#f+1]=k
	end
	local edge=N/spec.sides
	local half=math.pi/spec.sides
	local flat=math.cos(half)*B.stock
	local lanes={}
	local rng=Random.new(514+spec.sides)
	local front=vertex(V(B.tip,0,0))
	for j=0,N-1 do
		local t=tau*j/N
		local d=(t+half)%(half*2)-half
		local r=math.min(B.stock-.019,flat/math.cos(d))
		lanes[j]={normal=V(0,math.sin(t),math.cos(t)),r=r,
			barrel=math.floor((j+edge/2)/edge)%spec.sides,channel=(j+edge/2)%edge,
			cut=rng:NextNumber(.23,.82),tint=rng:NextInteger(5,9),ids={}}
	end
	local function cut(turn,place)
		local left=spec.wood+spec.lead-turn
		for j=0,N-1 do
			local l=lanes[j]
			local function put(i,x,r)
				local pos=V(x,0,0)+l.normal*r
				if place then place(l.ids[i],pos) else l.ids[i]=vertex(pos) end
			end
			-- A shallow helical cut trails the rotating edge. Fade it out on
			-- each material boundary so that the core cannot bleed into wood.
			local phase=math.min(turn,left,math.abs(spec.wood-turn),.65)
			local dt=.22*math.sin(j*tau/N-tau*turn-math.pi/2)*phase
			local r=B.radius(spec,turn+dt)
			local start=B.tip
			local x=start+math.max(.001,(spec.core-r)/B.slope)
			local final=start+(l.r-r)/B.slope
			local rad=math.max(spec.core+.003,r)
			put(1,start,math.min(r,spec.core))
			put(2,x,spec.core)
			put(3,x+.002,rad)
			put(4,x+(final-x)*l.cut,rad+(l.r-rad)*l.cut)
			put(5,final,l.r)
		end
	end
	cut(0)
	local function ring(x,mul,round)
		local index=#lanes[0].ids+1
		for j=0,N-1 do
			local l=lanes[j]
			l.ids[index]=vertex(V(x,0,0)+l.normal*(if round then mul else l.r*mul))
		end
	end
	-- Gold rings, a dipped end, a knurled ferrule and a cut rubber plug.
	local details={
		{8.18,1,11},{8.27,1,15},{8.37,1,14},{8.47,1,12},{8.53,1,14},
		{13.11,1,11},{13.2,1,14},{13.36,1,16},{13.43,1,14},
		{13.99,1,16},{14.04,1.79,17,true},{14.12,1.8,19,true},{14.22,1.71,18,true},
		{14.39,1.71,17,true},{14.48,1.78,19,true},{14.56,1.76,18,true},
		{14.64,1.71,17,true},{15.15,1.71,18,true},{15.21,1.78,19,true},
		{15.32,1.78,18,true},{15.38,1.51,17,true},{16.76,1.51,20,true},
		{16.9,1.38,20,true},
	}
	for _,s in ipairs(details) do ring(s[1],s[2],s[4]) end
	local back=vertex(V(16.9,0,0))
	for j=0,N-1 do
		local l=lanes[j]
		local a,b=l.ids,lanes[(j+1)%N].ids
		tri(front,a[1],b[1],3)
		tri(back,b[#b],a[#a],20)
		local function band(i,k,k2)
			tri(a[i],a[i+1],b[i+1],k)
			tri(a[i],b[i+1],b[i],k2 or k)
		end
		band(1,({1,1,2,2,1,3,2,1,4,2,3,1})[math.floor(j/4)+1])
		band(2,if j%4==0 then 6 else 7)
		band(3,l.tint,if j%7==0 then 8 else l.tint)
		band(4,l.tint,if j%6==0 then 6 else l.tint)
		for i,s in ipairs(details) do
			local k=s[3]
			if k==11 then
				if l.channel==0 then k=12
				elseif l.channel==edge-1 or (spec.grade=="4B" and l.barrel%2==1) then k=13 end
			end
			if i==18 and j%2==1 then k=17 end
			band(i+4,k)
		end
	end
	return raw,cut,flat
end

local function blade(parent)
	local m=C.model(parent,"Tool carriage")
	-- A fixed back-rail anchors the sliding knife when the collet opens.
	C.part(parent,"Knife guide",V(.72,4.87,1.09),F(-4.37,5.48,-1.59),"26364A",Enum.Material.Metal)
	C.part(parent,"Brass runner",V(.18,4.56,.17),F(-4.1,5.47,-1.03),"D79639",Enum.Material.Metal)
	local function part(name,size,cf,color)
		return C.part(m,name,size,cf,color,Enum.Material.Metal)
	end
	-- Local origin is the point of first contact. The polished lip lies
	-- on the tangent plane while the heavier spine sits behind the stock.
	local tilt=R(0,0,math.atan(B.slope))
	part("Clamp",V(1.48,.76,1.39),F(-1.06,.16,-.51),"253448")
	part("Slide",V(.63,1.95,.8),F(-1.42,-.57,-.66),"879DA4")
	part("Fixed dovetail",V(.74,2.1,1),F(-1.45,-1.14,-.94),"253448")
	part("Brass toe",V(.23,.87,1.51),F(-.5,.18,-.51),"DA923E")
	part("Blade",V(8.35,.2,1.11),tilt*F(3.43,.123,-.39),"657887")
	part("Cutting edge",V(8.35,.091,.35),tilt*F(3.43,.045,.193),"F3F4E6")
	part("Backing",V(7.98,.2,.77),tilt*F(3.3,.315,-.46),"2F4456")
	part("Pinstripe",V(7.8,.046,.054),tilt*F(3.3,.302,-.063),"ECAE4C")
	for _,x in ipairs({.13,3.38,6.63}) do
		local f=tilt*F(x,.45,-.42)
		C.round(m,V(.17,.48,.48),f*R(0,0,math.pi/2),"EFB957",Enum.Material.Metal)
		part("Slot",V(.31,.03,.067),f*F(0,.086,0)*R(0,.5,0),"333242")
	end
	m.WorldPivot=F()
	return m
end

return function(parent)
	local cutter=blade(parent)
	local api={cutter=cutter}
	function api:load(spec)
		local raw,cut,flat=blank(spec)
		local part,em,ids,center=Mesh.build(raw,"Hand cut "..spec.grade,true)
		if self.model then self.model:Destroy() self.mesh:Destroy() end
		self.spec=spec
		self.mesh=em
		self.model=C.model(parent,spec.grade)
		part:PivotTo(F())
		part.Parent=self.model
		for j=0,spec.sides-1,2 do
			local pose=R(j*tau/spec.sides,0,0)*F(10.82,0,flat+.009)
			local plate=C.part(self.model,"Stamp",V(4.05,.785,.012),pose,"FFFFFF")
			plate.Transparency=1
			local lab=C.label(plate,"ATELIER  •  "..spec.grade,spec.foil,Enum.NormalId.Back,85)
			lab.Parent.MaxDistance=80
		end
		self.model.WorldPivot=F()
		self.cut=function(turn)
			cut(turn,function(i,p) em:SetPosition(ids[i],p-center) end)
		end
		self.last=0
	end
	function api:step(turn,spin,lift,slide)
		if turn~=self.last then self.cut(turn) self.last=turn end
		local r=B.radius(self.spec,turn)
		cutter:PivotTo(F(B.tip,B.axis+r+lift*1.77,-lift*1.04)*R(-lift*.35,0,0))
		self.model:PivotTo(F(slide,B.axis,0)*R(spin,0,0))
	end
	return api
end
