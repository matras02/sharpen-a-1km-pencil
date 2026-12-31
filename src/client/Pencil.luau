-- Radius is measured from the x axis. Every lacquer, cedar and graphite
-- boundary uses one ring of vertex IDs. Only the leading 40 studs deform.
local core=game.ReplicatedStorage.Pencil
local B,C=require(core.Balance),require(core.Craft)
local Mesh=require(script.Parent.Mesh)
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local pi=math.pi
local sides,each=6,8
local N=sides*each
local pitch=pi/3
local flat=B.radius*math.cos(pi/6)
local length=180
local cap=40
local stock={
	0xCD8126,0xB97122,0xD79846,0x84400F,0xE0B672,
	0xD4A776,0xDCAF7F,0xD8AB7D,0xC79968,0xCFA16F,0xE3B889,0xB57F4E,
	0x353639,0x383A3A,0x292827,0x4C4D50,0x3E4042,
	0xE2B268,0xFFDE91,0x976247,0x283748,0xDF5345,0xF17A68
}
local lanes={}
for j=0,N-1 do
	local a=j*2*pi/N
	local ratio=(j%each)/each
	local f=math.floor(j/each)+1
	local r=math.min(B.radius-.048,flat/math.cos((ratio-.5)*pitch))
	local k=if j%each==0 then 2 elseif j%each==each-1 then 3 else 1
	lanes[j]={normal=V(0,math.sin(a),math.cos(a)),face=f,r=r,k=k,
		neighbour=if ratio<.5 then (f-2)%6+1 else f%6+1,weight=math.max(0,.5-2*math.min(ratio,1-ratio))}
end

local function builder()
	local raw={c=stock,v={},f={}}
	local function vertex(pos)
		local v=raw.v
		local i=#v
		v[i+1],v[i+2],v[i+3]=pos.X,pos.Y,pos.Z
		return i/3+1
	end
	local function tri(a,b,c,k)
		local f=raw.f
		local n=#f
		f[n+1],f[n+2],f[n+3],f[n+4]=a,b,c,k
	end
	local function band(a,b,colors)
		for j=0,N-1 do
			local nx=(j+1)%N
			local k,q
			if type(colors)=="number" then k=colors else k,q=colors(j) end
			tri(a[j],b[j],b[nx],k)
			tri(a[j],b[nx],a[nx],q or k)
		end
	end
	local function ring(x,r)
		local t={}
		for j=0,N-1 do
			t[j]=vertex(V(x,0,0)+lanes[j].normal*(r or lanes[j].r))
		end
		return t
	end
	return raw,vertex,tri,band,ring
end
local function paint(j) return lanes[j].k end
local function barrel()
	local raw,_,_,band,ring=builder()
	band(ring(0),ring(length),paint)
	return raw
end
local function tail()
	local raw,vertex,tri,band,ring=builder()
	local last=ring(0)
	local centre=vertex(V(0,0,0))
	for j=0,N-1 do tri(centre,last[j],last[(j+1)%N],21) end
	for _,s in ipairs({
		{.58,nil,21},{.88,8.07,18},{1.15,8.15,19},{1.36,8.15,18},{1.6,7.77,20},
		{2.1,7.77,18},{2.34,8.03,19},{2.69,8.03,18},{2.93,7.72,20},
		{5.67,7.72,0},{5.87,8.03,19},{6.13,8.03,18},{6.32,7.68,20},
		{6.69,7.68,18},{6.91,8.07,19},{7.26,8.07,18},{7.53,7.02,20},
		{14.9,7.02,22},{15.48,6.53,23},
	}) do
		local row=ring(s[1],s[2])
		band(last,row,if s[3]==0 then function(j) return if j%2==0 then 18 else 20 end else s[3])
		last=row
	end
	local endPt=vertex(V(15.48,0,0))
	for j=0,N-1 do tri(endPt,last[(j+1)%N],last[j],23) end
	return raw
end

local function makeTip()
	local raw,vertex,tri,band,ring=builder()
	local endPt=vertex(V(0,0,0))
	local rows={ring(0,.13),ring(5.6,B.core),ring(5.61,B.core),ring(10,4.4),
		ring(21),ring(21.3),ring(cap)}
	for j=0,N-1 do tri(endPt,rows[1][j],rows[1][(j+1)%N],15) end
	local function lead(j)
		return ({13,14,13,16,14,17,13,15,14,13,14,17})[math.floor(j/4)+1]
	end
	band(rows[1],rows[2],lead)
	band(rows[2],rows[3],lead)
	local grain={6,6,8,7,10,6,6,9,10,10,6,7,8,8,9,6}
	band(rows[3],rows[4],function(j)
		local k=grain[j%16+1]
		return k,if j%6==0 then 11 else k
	end)
	band(rows[4],rows[5],function(j)
		local k=grain[j%16+1]
		return if j%5==1 then 9 else k,k
	end)
	band(rows[5],rows[6],12)
	band(rows[6],rows[7],paint)
	-- Place the natural fibres along the cut. The lead and lacquer sample a
	-- reserved white patch, so changing the cedar does not tint the lead.
	local blank=Vector2.new(.008,.008)
	raw.uv={[endPt]=blank}
	for i,row in ipairs(rows) do
		for j,id in pairs(row) do
			local u=if i==3 then .035 elseif i==4 then .035+.928*(.23+.56*((j*13)%17)/17) else .963
			raw.uv[id]=if i<3 or i>5 then blank else Vector2.new(u,.035+.92*math.abs(j-N/2)/(N/2))
		end
	end
	local part,em,ids,center=Mesh.build(raw,"Cedar and graphite",true)
	local function set(id,pt) em:SetPosition(ids[id],pt-center) end
	local function deform(start,point,offsets)
		local nose=point-start
		local remain=B.total-start
		local leadX=nose+math.min(5.6,(remain-nose)*.21)
		local wood=0
		for i=1,6 do wood+=offsets[i]/6 end
		local tipRadius=B.nose(point,wood)
		set(endPt,V(nose,0,0))
		for j=0,N-1 do
			local l=lanes[j]
			local wood=offsets[l.face]*(1-l.weight)+offsets[l.neighbour]*l.weight-start
			local from=math.max(leadX+.004,wood+math.min(5.6,(remain-wood)*.21))
			from=math.min(remain-.04,from)
			local ending=from+math.min((l.r-B.core)/.35,(remain-from)*.94)
			local u=.23+.56*((j*13)%17)/17
			local function put(i,x,r)
				set(rows[i][j],V(x,0,0)+l.normal*r)
			end
			put(1,nose,tipRadius)
			put(2,math.min(leadX,from-.004),B.core)
			put(3,from,B.core)
			put(4,from+(ending-from)*u,B.core+(l.r-B.core)*u)
			put(5,ending,l.r)
			put(6,ending+math.min(.19,(remain-ending)*.6),l.r)
			put(7,math.min(remain,cap),l.r)
		end
	end
	return part,em,deform
end

return function(parent,grain)
	local model=C.model(parent,"One kilometre")
	local tip,tipMesh,deform=makeTip()
	if grain then tip.TextureContent=Content.fromObject(grain) end
	tip.Parent=model
	local shaft,barrelMesh=Mesh.build(barrel(),"Hexagonal lacquer")
	local eraser,endMesh=Mesh.build(tail(),"Brass ferrule and eraser")
	eraser:PivotTo(F(B.total,B.axis,0))
	eraser.Parent=model
	local api={model=model,meshes={tipMesh,barrelMesh,endMesh}}
	local barrelSize=shaft.Size
	local blocks={}
	for i=1,B.total/length do
		local part=shaft:Clone()
		part.Parent=model
		blocks[i]=part
	end
	shaft:Destroy()
	-- Only stamp nearby stock. Both sides are legible at the work position.
	local stamps={}
	for i=1,6 do
		local s=C.part(model,"Gold stamp",V(21,2.4,.015),F(),"FFFFFF")
		s.Transparency=1
		local lab=C.label(s,"Nº  01      /      HB     •     1000 M","69310E",Enum.NormalId.Back,24)
		lab.Parent.LightInfluence=.78
		lab.Parent.MaxDistance=145
		lab.Parent.Active=false
		stamps[i]=s
	end
	local thickness=2*flat
	local boxes={}
	for i=1,3 do
		local p=C.part(model,"Solid stock",V(10,thickness,15.2),F(),"FFD660",nil,true)
		p.Transparency=1 p.CastShadow=false
		boxes[i]=p
	end
	-- Sleeves approximate the carved cone without blocking the route under
	-- the elevated lead. Follow the average rim as successive faces recede.
	local sleeves={}
	for i=1,5 do
		local p=C.part(model,"Solid taper",V(1,1,1),F(),"FFFFFF",nil,true,Enum.PartType.Cylinder)
		p.Transparency=1 p.CastShadow=false
		sleeves[i]=p
	end
	local lastRoll,lastStart,stampX,lastWood
	function api:shape(start,point,offsets,roll,done,viewer)
		if done then
			if model.Parent then model.Parent=nil end
			return
		end
		model.Parent=parent
		local turn=R(roll,0,0)
		tip:PivotTo(F(start,B.axis,0)*turn)
		deform(start,point,offsets)
		local wood=0
		for i=1,6 do wood+=offsets[i]/6 end
		local cone=wood+math.min(5.6,(B.total-wood)*.21)
		local join=cone+math.min((flat-B.core)/.35,(B.total-cone)*.94)
		local changed=not lastWood or math.abs(wood-lastWood)>.01 or lastStart~=start
		if changed then
			lastWood=wood
			local step=(join-cone)/#sleeves
			for i,p in ipairs(sleeves) do
				local radius=B.core+(flat-B.core)*(i-.62)/#sleeves
				p.CanCollide=step>.025
				if p.CanCollide then
					p.Size=V(step+.01,2*radius,2*radius)
					p.CFrame=F(cone+step*(i-.5),B.axis,0)
				end
			end
		end
		local base=math.min(B.total,start+cap)
		local nearest=math.floor(math.max(viewer-26,base-2)/54)
		if lastRoll~=roll or changed or stampX~=nearest then
			for i,p in ipairs(blocks) do
				local x1=i*length
				local x0=math.max(x1-length,base)
				if x1<=x0+.0001 then p.Parent=nil continue end
				p.Parent=model
				local width=x1-x0
				p.Size=V(width,barrelSize.Y,barrelSize.Z)
				p.CFrame=F((x1+x0)*.5,B.axis,0)*turn
				p.Reflectance=.028
			end
			for i,s in ipairs(stamps) do
				local x=nearest*54+40+math.floor((i-1)/2)*54
				if x+10>B.total or x<start+37 then s.Parent=nil continue end
				s.Parent=model
				local a=if i%2==1 then -pi/6 else -5*pi/6
				local drift=roll-math.round(roll/pitch)*pitch
				s.CFrame=F(x,B.axis,0)*R(a+drift,0,0)*F(0,0,flat+.038)
				s.SurfaceGui.Enabled=math.abs(drift)<.27
			end
			for i,p in ipairs(boxes) do
				local right=1200*i+(if i==3 then 15 else 0)
				local left=math.max(1200*(i-1),join)
				p.CanCollide=right>left
				if right>left then
					p.Size=V(right-left,thickness,15.2)
					p.CFrame=F((right+left)*.5,B.axis,0)
				end
			end
			lastStart=start lastRoll=roll stampX=nearest
		end
	end
	return api
end
