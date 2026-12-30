-- Shared, deterministic cutter. Positions in this module are relative to the axis.
-- The local mesh and the authoritative ray test consume the very same triangles.
local G={}
local V,dot,cross,length,unit=vector.create,vector.dot,vector.cross,vector.magnitude,vector.normalize
local axis=V(0,5.2,0)
local N=72
G.lanes=N
local function hex(j)
	local k=j/(N/6)
	local a=math.floor(k)*math.pi/3
	local b=a+math.pi/3
	local t=k%1
	return V(0,math.sin(a)*(1-t)+math.sin(b)*t,math.cos(a)*(1-t)+math.cos(b)*t)
end

-- Original rings, including the scalloped join between lacquer and cedar.
local function profile(x,j)
	local h=hex(j)
	local w=math.sin(math.pi*(j%12)/12)
	local at=x
	if x==3.38 or x==3.55 then at+=.17*w+.035*math.cos(j*2.7) end
	if x==14.7 or x==14.82 then at+=.32*w-.28*math.cos(j*math.pi/6) end
	local f=math.clamp(1-(at-3.5)/11.5,0,1)
	return V(at,0,0)+(h*(1-f)+unit(h)*f)*math.min(at*.4,6)
end
local function setRadius(n,r)
	n.r=math.clamp(r,n.floor,n.rest)
	n.pos=V(n.base.X,0,0)+n.dir*n.r
end
local function material(g,n)
	if n.r<=g.B.coreRadius+.0001 then return "Graphite" end
	if n.lacquer and n.r>n.rest-g.B.paintThickness+.0001 then return "Paint" end
	return "Wood"
end
G.material=material

-- Divergence theorem with F=(0,y/2,z/2). End faces perpendicular to X contribute
-- zero, so a section can be integrated using only its sloping outer triangles.
local function volume(nodes,faces)
	local sum=0
	for _,f in ipairs(faces) do
		local a,b,c=nodes[f[1]].pos,nodes[f[2]].pos,nodes[f[3]].pos
		local normal=cross(b-a,c-a)
		sum+=normal.Y*(a.Y+b.Y+c.Y)+normal.Z*(a.Z+b.Z+c.Z)
	end
	return sum/12
end
G.volume=volume
local function bounds(g,box)
	local low,high=V(1e3,1e3,1e3),V(-1e3,-1e3,-1e3)
	for _,id in ipairs(box.ids) do
		local p=g.nodes[id].pos
		low=vector.min(low,p)
		high=vector.max(high,p)
	end
	local eps=V(.0001,.0001,.0001)
	box.lo,box.hi=low-eps,high+eps
end
local function updateBounds(g,patch)
	local changed={}
	for i=1,#patch,2 do
		for _,box in ipairs(g.nodes[patch[i]].boxes) do changed[box]=true end
	end
	for box in pairs(changed) do bounds(g,box) end
end

function G.new(B)
	local g={B=B,nodes={},faces={},sections={},rows={},boxes={}}
	-- Circumscribe the circular guard with the largest angular step of a hex side.
	-- Even flat chords between neighbouring samples stay outside the protected core.
	local stop=B.coreRadius*.5/math.cos(.5*math.atan(1/(6*math.sqrt(3))))
	local function ring(x,k)
		local row={x=x,section=k,index=#g.rows+1}
		table.insert(g.rows,row)
		local sec=g.sections[k]
		if sec then table.insert(sec.rows,row) end
		for j=0,N-1 do
			local p=profile(x,j)
			local radial=V(0,p.Y,p.Z)
			local r=length(radial)
			local id=#g.nodes+1
			local n={id=id,j=j,row=row.index,section=k,base=p,pos=p,r=r,rest=r,
				dir=unit(radial),floor=math.min(r,stop),lacquer=x>=14.82,boxes={},faces={}}
			g.nodes[id]=n
			row[j]=id
			if sec then table.insert(sec.ids,id) end
		end
	end
	ring(.08,0)
	ring(1.65,0)
	local original={3.38,3.55,4.6,5.8,7.1,8.4,9.7,11,12.3,13.55,14.7,14.82,15.55,15.7}
	for k=1,B.count do
		local a=B.sectionStart+(k-1)*B.sectionSize
		local b=a+B.sectionSize
		local sec={x0=a,x1=b,ids={},faces={},rows={},pct=0}
		g.sections[k]=sec
		-- Paired edge rings close the walls, even when only one side has collapsed.
		ring(a+.004,k)
		if a<15.7 then
			for _,x in ipairs(original) do if x>a and x<b then ring(x,k) end end
		end
		for i=1,B.sectionSize-1 do
			if a+i>=16 then ring(a+i,k) end
		end
		ring(b-.004,k)
	end
	local finish=B.sectionStart+B.studs
	ring(finish+.004,0)
	for _,x in ipairs(original) do if x>finish then ring(x,0) end end
	g.barrel=g.rows[#g.rows].x
	ring(78.85,0)
	for i=2,#g.rows do
		local a,b=g.rows[i-1],g.rows[i]
		local sec=if a.section==b.section then g.sections[a.section] else nil
		local box
		for j=0,N-1 do
			if j%6==0 then
				box={ids={},faces={}}
				table.insert(g.boxes,box)
				for m=j,j+6 do
					for _,id in ipairs({a[m%N],b[m%N]}) do
						table.insert(box.ids,id)
						table.insert(g.nodes[id].boxes,box)
					end
				end
				bounds(g,box)
			end
			local nextJ=(j+1)%N
			local function triangle(u,v,w)
				local f={u,v,w,index=#g.faces+1,j=j,x=b.x}
				table.insert(g.faces,f)
				table.insert(box.faces,f)
				if sec then table.insert(sec.faces,f) end
				for _,id in ipairs(f) do table.insert(g.nodes[id].faces,f) end
			end
			triangle(a[j],b[j],b[nextJ])
			triangle(a[j],b[nextJ],a[nextJ])
		end
	end
	for _,sec in ipairs(g.sections) do
		sec.initial=volume(g.nodes,sec.faces)
		assert(sec.initial>0)
	end
	return g
end

-- Nearest front-facing triangle. A small AABB per strip also covers narrow pit walls.
local function trace(g,o,d)
	local best,which,u,v=12.5,nil,0,0
	local inv=V(1/(if math.abs(d.X)<1e-8 then 1e-8 else d.X),
		1/(if math.abs(d.Y)<1e-8 then 1e-8 else d.Y),1/(if math.abs(d.Z)<1e-8 then 1e-8 else d.Z))
	local nodes=g.nodes
	for _,box in ipairs(g.boxes) do
		local a,b=(box.lo-o)*inv,(box.hi-o)*inv
		local lo,hi=vector.min(a,b),vector.max(a,b)
		if math.max(lo.X,lo.Y,lo.Z,0)>math.min(hi.X,hi.Y,hi.Z,best) then continue end
		for _,f in ipairs(box.faces) do
			local p=nodes[f[1]].pos
			local e1,e2=nodes[f[2]].pos-p,nodes[f[3]].pos-p
			local h=cross(d,e2)
			local det=dot(e1,h)
			if det<1e-8 then continue end
			local t=o-p
			local r=dot(t,h)/det
			if r<-.00001 or r>1.00001 then continue end
			local q=cross(t,e1)
			local s=dot(d,q)/det
			if s<-.00001 or r+s>1.00001 then continue end
			local dist=dot(e2,q)/det
			if dist>=.001 and dist<best then best,which,u,v=dist,f,r,s end
		end
	end
	return which,best,u,v
end
function G.hit(g,origin,d)
	local f,dist,u,v=trace(g,origin-axis,d)
	if not f then return end
	local point=origin+dist*d
	local a,b,c=g.nodes[f[1]],g.nodes[f[2]],g.nodes[f[3]]
	local normal=unit(cross(b.pos-a.pos,c.pos-a.pos))
	local node=if 1-u-v>=math.max(u,v) then a elseif u>=v then b else c
	-- On a nearly vertical wall, address the exposed lip instead of the empty side.
	if a.section~=c.section then
		local high=if a.r>c.r then a else c
		if high.section>0 and high.r>node.r+.01 then node=high end
	end
	local sec=g.sections[node.section]
	local depth=if node.rest>node.floor then (node.rest-node.r)/(node.rest-node.floor) else 1
	local kind=if not sec or sec.pct==100 then "spent" elseif node.r<=node.floor+.00001 then "limit" else "cut"
	return {kind=kind,point=point,normal=normal,section=sec and node.section,id=node.id,
		x=point.X,dist=dist,material=material(g,node),depth=depth}
end
function G.snapshot(g)
	local patch={}
	for id,n in ipairs(g.nodes) do
		if n.r~=n.rest then table.insert(patch,id) table.insert(patch,n.r) end
	end
	return patch
end
function G.apply(g,patch)
	for i=1,#patch,2 do setRadius(g.nodes[patch[i]],patch[i+1]) end
	updateBounds(g,patch)
end
function G.cut(g,id,blade,width)
	local n=g.nodes[id]
	local sec=n and g.sections[n.section]
	if not sec or sec.pct==100 or n.r<=n.floor+.00001 then return end
	local B=g.B
	local key=material(g,n)
	local patch={}
	local function sink(other,r)
		setRadius(other,r)
		table.insert(patch,other.id) table.insert(patch,other.r)
	end
	local span=1.48
	local halfWidth=.90+.25*(width-3)
	local step=B.cutDepth*blade/4
	local extent=math.min(10,math.ceil(halfWidth*12/math.max(n.rest,1.3)))
	local applied=0
	for _,row in ipairs(sec.rows) do
		for j=-extent,extent do
			local other=g.nodes[row[(n.j+j)%N]]
			local dx=math.abs(other.pos.X-n.pos.X)
			local across=length(other.dir-n.dir)*n.rest
			if dx>span or across>halfWidth or other.r<=other.floor or material(g,other)~=key then continue end
			local bottom=other.floor
			if key=="Paint" then bottom=math.max(bottom,other.rest-B.paintThickness)
			elseif key=="Wood" then bottom=math.max(bottom,B.coreRadius) end
			local amount=math.min(other.r-bottom,step*(1-.38*(dx/span)^2)*(1-.32*(across/halfWidth)^2))
			if amount>0 then
				sink(other,other.r-amount)
				applied+=amount
			end
		end
	end
	if #patch==0 then return end
	local percent=math.clamp(1-volume(g.nodes,sec.faces)/sec.initial,0,1)
	local collapse
	if percent>=B.collapse then
		sec.pct=100
		collapse={x0=sec.x0,x1=sec.x1,percent=percent}
		table.clear(patch)
		for _,i in ipairs(sec.ids) do
			local other=g.nodes[i]
			sink(other,other.floor)
		end
	else sec.pct=100*percent end
	updateBounds(g,patch)
	local amount=math.max(1,math.round(blade*width*math.min(1,applied/(step*5))))
	return {patch=patch,section=n.section,percent=sec.pct,material=key,amount=amount,collapse=collapse}
end
return G
