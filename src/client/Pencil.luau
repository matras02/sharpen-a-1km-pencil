-- A fixed ferrule, barrel with a stationary far end and a swept, deformable point.
-- The longitudinal removal frontier only travels in +X. Each channel stores how
-- far the blade has cut into its facet. Fresh cedar catches up as the tip recedes.
local Core=game:GetService("ReplicatedStorage").Pencil
local C=require(Core.Craft)
local Mesh=require(script.Parent.Mesh)
local Pencil={}
local V,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
local segments=72
local half=5.2
local function hex(j)
	local k=j/(segments/6)
	local a=math.floor(k)*math.pi/3
	local b=a+math.pi/3
	local t=k%1
	return V(0,math.sin(a)*(1-t)+math.sin(b)*t,math.cos(a)*(1-t)+math.cos(b)*t)
end
local function vertex(raw,pt)
	table.insert(raw.v,pt.X) table.insert(raw.v,pt.Y) table.insert(raw.v,pt.Z)
	return #raw.v/3
end
local function face(raw,a,b,c,k)
	table.insert(raw.f,a) table.insert(raw.f,b) table.insert(raw.f,c) table.insert(raw.f,k)
end
local function strip(raw,prev,ring,fn)
	for j=0,segments-1 do
		local n=(j+1)%segments
		local k=fn(j)
		face(raw,prev[j],ring[j],ring[n],k)
		face(raw,prev[j],ring[n],prev[n],k)
	end
end
local function barrel(model)
	local raw={v={},f={},c={0xFFB914,0xF5A609,0xFEC21A,0xFFD254,0xFFBA11}}
	local a,b={},{}
	for j=0,segments-1 do
		a[j]=vertex(raw,hex(j)*6)
		b[j]=vertex(raw,hex(j)*6+V(1,0,0))
	end
	strip(raw,a,b,function(j) return if j%12==0 then 4 else (if j%12==11 then 2 else 1) end)
	local body,em=Mesh.build(raw,"Yellow lacquer • HB")
	body.Parent=model
	return body,em
end
local function point(model)
	local raw={v={},f={},c={
		0x313347,0x494958,0x242638,0x53566A,0x3B3D51,
		0xDD9451,0xEAA466,0xF9BF7F,0xEFAE70,0xFFCE8D,0xF5B371,
		0xFFBB10,0xF6A709,0xFFD254,0xCB7737,0xFFE0A0}}
	local prev={}
	local coords={}
	local rn=Random.new(870)
	local grain={}
	for j=0,segments-1 do grain[j]=rn:NextInteger(1,6) end
	for row,x in ipairs({.08,1.65,3.38,3.55,4.6,5.8,7.1,8.4,9.7,11,12.3,13.55,14.7,14.82,15.2,15.7}) do
		local ring={}
		for j=0,segments-1 do
			local h=hex(j)
			local frac=j%12/12
			local w=math.sin(math.pi*frac)
			local at=x
			if row==3 or row==4 then at+=.17*w+.035*math.cos(j*2.7) end
			if row>=13 and row<=14 then at+=.32*w-.28*math.cos(j*math.pi/6) end
			if row==15 then at=15.55 end
			local dir=h:Lerp(h.Unit,math.clamp(1-(at-3.5)/11.5,0,1))
			local r=math.min(at*.4,6)
			local idx=vertex(raw,V(at,0,0)+dir*r)
			ring[j]=idx
			coords[idx]={dir=dir,x=at,r=r,j=j,row=row}
		end
		if row==1 then
			local center=vertex(raw,V(0,0,0))
			for j=0,segments-1 do face(raw,center,ring[j],ring[(j+1)%segments],3) end
		else
			strip(raw,prev,ring,function(j)
				if row<=3 then return 1+grain[j]%5 end
				if row==4 then return 15 end
				if row==14 then return 16 end
				if row>=15 then return if j%12==0 then 14 elseif j%12==11 then 13 else 12 end
				return if grain[j]==1 and row%4==0 then 7 else grain[j]+5
			end)
		end
		prev=ring
	end
	local part,em,ids,center=Mesh.build(raw,"Cut surface")
	part.Parent=model
	return part,em,ids,center,coords
end
function Pencil.new()
	local model=C.model(workspace,"Sharpen • 01")
	local body,barrelMesh=barrel(model)
	local part,em,ids,center,coords=point(model)
	local tail=Mesh.clone("Tail",model,cf(0,half,0))
	-- A fixed stamp, beyond the limit of the manual stage.
	local stamp=C.part(model,"Grade",V(12,1.3,.018),cf(71.3,half+1.5,5.15)*rot(-math.pi/6,0,0),"FFB914")
	stamp.Transparency=1
	C.label(stamp,"✦   01      /      HB     ✦","714027")
	local stops={}
	for i=1,8 do
		local collision=C.part(model,"Solid cedar",V(2,1,1),cf(),"FFFFFF",nil,true)
		collision.Transparency=1
		stops[i]=collision
	end
	local collider=C.part(model,"Barrel",V(1,9.9,11.3),cf(),"FFFFFF",nil,true)
	collider.Transparency=1
	local channel={}
	local last=-1
	local api={keep={barrelMesh,tail}}
	function api:update(tip,fx,width,blade)
		if last==tip and not fx then return end
		local reset=tip<last
		if reset then table.clear(channel) end
		if fx then
			local radial=(fx.point-V(fx.point.X,half,0)).Unit
			local radius=.115+.045*width
			local along=fx.point.X-fx.tip
			for i,p in pairs(coords) do
				local dist=math.abs(p.x-along)
				local slope=math.acos(math.clamp(radial:Dot(p.dir.Unit),-1,1))
				if slope<radius and dist<2.6 and p.row>1 and p.row<15 then
					local depth=(.12+.023*blade)*(1-(slope/radius)^2)*(1-(dist/2.6)^2)
					channel[i]=math.max(channel[i] or 0,tip+depth/.4)
				end
			end
		end
		for i,untilTip in pairs(channel) do
			local p=coords[i]
			local depth=math.max(0,untilTip-tip)*.4
			em:SetPosition(ids[i],V(p.x,0,0)+p.dir*(p.r-depth)-center)
			if depth==0 then channel[i]=nil end
		end
		if reset then
			for i,p in pairs(coords) do em:SetPosition(ids[i],V(p.x,0,0)+p.dir*p.r-center) end
		end
		part:PivotTo(cf(tip,half,0))
		local span=78.85-(tip+15.7)
		body.Size=V(span,body.Size.Y,body.Size.Z)
		body.CFrame=cf(78.85-span/2,half,0)
		stamp.Transparency=1
		stamp.SurfaceGui.Enabled=tip<49.4
		collider.Size=V(81-tip,9.9,11.3)
		collider.CFrame=cf((tip+15+96)/2,half,0)
		for i,s in ipairs(stops) do
			local r=(i-.5)*.8
			s.Size=V(2,r*1.65,r*1.98)
			s.CFrame=cf(tip+i*2-1,half,0)
		end
		last=tip
	end
	api:update(0)
	return api
end
return Pencil
