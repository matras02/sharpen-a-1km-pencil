-- Shared, deterministic cutter. Positions in this module are relative to the axis.
-- The local mesh and the authoritative ray test consume the very same triangles.
local G={}
local V,dot,cross,length,unit=vector.create,vector.dot,vector.cross,vector.magnitude,vector.normalize
local axis=V(0,5.2,0)
local N=72
G.lanes=N
-- Equal angular steps, with a tangent-continuous shoulder into a round barrel.
-- The graphite and cedar share the same ring. No inner overlapping cylinder.
local function profile(x,j)
	local a=2*math.pi*j/N
	local at=x
	if x==14.7 or x==14.82 then at+=.29*math.sin(3*a)^2 end
	local r=if at<=11 then at*.4 elseif at>=15 then 5.2 else 5.2-.05*(15-at)^2
	return V(at,math.sin(a)*r,math.cos(a)*r)
end
local function setRadius(n,r)
	n.r=math.clamp(r,n.floor,n.rest)
	n.pos=V(n.base.X,0,0)+n.dir*n.r
end
local function material(g,n)
	if n.tip or n.r<=g.guard+.0001 then return "Graphite" end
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
	g.revision=(g.revision or 0)+1
	local changed={}
	for i=1,#patch,2 do
		for _,box in ipairs(g.nodes[patch[i]].boxes) do changed[box]=true end
	end
	for box in pairs(changed) do bounds(g,box) end
end

-- Slope is measured in the undeformed surface coordinates (studs), not grid
-- cells. A depth d needs ~2d of worked surface on EACH side of its centre.
local SLOPE=.48
local EPS=1e-5
-- Clip the proposed depth field against fixed surroundings. This only ever
-- REDUCES a requested cut. No material is taken from an unrequested neighbour.
local function project(g,values,witness)
	local queue,inQ={},{}
	for id in pairs(values) do queue[#queue+1]=id inQ[id]=true end
	local head=1
	while head<=#queue do
		local id=queue[head]
		head+=1
		inQ[id]=nil
		local n=g.nodes[id]
		local limit=values[id]
		local nextLimit=limit
		local source
		for i=1,#n.links,2 do
			local j=n.links[i]
			local other=g.nodes[j]
			local od=values[j]
			if od==nil then
				od=other.rest-other.r
			end
			local allowed=od+n.links[i+1]
			if allowed<nextLimit then nextLimit,source=allowed,j end
		end
		if nextLimit<limit-EPS then
			values[id]=nextLimit
			if witness then witness[id]=witness[source] or source end
			for i=1,#n.links,2 do
				local j=n.links[i]
				if values[j] and not inQ[j] then queue[#queue+1]=j inQ[j]=true end
			end
		end
	end
end

function G.new(B)
	local g={B=B,nodes={},faces={},sections={},rows={},boxes={},strips={}}
	-- Even flat chords between neighbouring samples stay outside the protected core.
	local stop=B.coreRadius/math.cos(math.pi/N)
	g.guard=stop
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
				dir=unit(radial),floor=if k==0 then r else math.min(r,if x<=3.38 then stop*.5 else stop),
				tip=x<=3.38,lacquer=x>=14.82,boxes={},faces={},links={}}
			g.nodes[id]=n
			row[j]=id
			if sec then table.insert(sec.ids,id) end
		end
	end
	ring(.08,0)
	ring(1.65,0)
	local original={2.40,2.95,3.38,3.55,4.6,5.8,7.1,8.4,9.7,11,12.3,13.55,14.7,14.82,15.55,15.7}
	for k=1,B.count do
		local a=B.sectionStart+(k-1)*B.sectionSize
		local b=a+B.sectionSize
		local sec={x0=a,x1=b,ids={},faces={},rows={},pct=0}
		g.sections[k]=sec
		-- One row at a junction, shared by triangles on both sides. A stroke
		-- can therefore cross the section boundary without creating a wall.
		ring(a,k)
		if a<15.7 then
			for _,x in ipairs(original) do if x>a+.0001 and x<b-.0001 then ring(x,k) end end
		end
		for i=1,B.sectionSize-1 do
			if a+i>=16 then ring(a+i,k) end
		end
	end
	local finish=B.sectionStart+B.studs
	ring(finish,0)
	for _,x in ipairs(original) do if x>finish then ring(x,0) end end
	g.barrel=g.rows[#g.rows].x
	ring(78.85,0)
	for i=2,#g.rows do
		local a,b=g.rows[i-1],g.rows[i]
		local sec=g.sections[a.section]
		local strip={first=#g.boxes+1,lo=math.huge,hi=-math.huge}
		table.insert(g.strips,strip)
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
				strip.last=#g.boxes
				strip.lo=math.min(strip.lo,box.lo.X)
				strip.hi=math.max(strip.hi,box.hi.X)
			end
			local nextJ=(j+1)%N
			local function triangle(u,v,w)
				local f={u,v,w,index=#g.faces+1,j=j,x=b.x,section=a.section}
				table.insert(g.faces,f)
				table.insert(box.faces,f)
				if sec then table.insert(sec.faces,f) end
				for _,id in ipairs(f) do table.insert(g.nodes[id].faces,f) end
			end
			triangle(a[j],b[j],b[nextJ])
			triangle(a[j],b[nextJ],a[nextJ])
		end
	end
	local maxDepth={}
	for _,n in ipairs(g.nodes) do
		local row=g.rows[n.row]
		if n.section>0 and n.section>1 and row==g.sections[n.section].rows[1] then n.peer=n.section-1 end
		for i=math.max(1,n.row-1),math.min(#g.rows,n.row+1) do
			for j=-1,1 do
				local other=g.nodes[g.rows[i][(n.j+j)%N]]
				if other~=n then
					table.insert(n.links,other.id)
					table.insert(n.links,length(n.base-other.base)*SLOPE)
				end
			end
		end
		maxDepth[n.id]=n.rest-n.floor
	end
	-- End collars meet the immutable unworked shaft smoothly. Integrate the
	-- actual removable volume, including those collars, for every section.
	project(g,maxDepth)
	for _,sec in ipairs(g.sections) do sec.initial=volume(g.nodes,sec.faces) end
	for _,n in ipairs(g.nodes) do n.floor=n.rest-maxDepth[n.id] setRadius(n,n.floor) end
	for _,sec in ipairs(g.sections) do
		sec.floorVolume=volume(g.nodes,sec.faces)
		assert(sec.initial>sec.floorVolume)
	end
	for _,n in ipairs(g.nodes) do setRadius(n,n.rest) end
	g.preview={}
	g.guideView={}

	return g
end

-- Nearest front-facing triangle. A small AABB per strip also covers narrow pit walls.
local function trace(g,o,d)
	local best,which,u,v=12.5,nil,0,0
	local inv=V(1/(if math.abs(d.X)<1e-8 then 1e-8 else d.X),
		1/(if math.abs(d.Y)<1e-8 then 1e-8 else d.Y),1/(if math.abs(d.Z)<1e-8 then 1e-8 else d.Z))
	local nodes=g.nodes
	local x0,x1=o.X,o.X+12.5*d.X
	if x0>x1 then x0,x1=x1,x0 end
	for _,strip in ipairs(g.strips) do
		if strip.hi<x0-.001 or strip.lo>x1+.001 then continue end
		for i=strip.first,strip.last do
		local box=g.boxes[i]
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
	end
	return which,best,u,v
end
local function normalAt(g,node)
	local sum=V(0,0,0)
	for _,f in ipairs(node.faces) do
		local a,b,c=g.nodes[f[1]].pos,g.nodes[f[2]].pos,g.nodes[f[3]].pos
		sum+=cross(b-a,c-a)
	end
	return unit(sum)
end

function G.contact(g,origin,d)
	local f,dist,u,v=trace(g,origin-axis,d)
	if not f then return end
	local a,b,c=g.nodes[f[1]],g.nodes[f[2]],g.nodes[f[3]]
	local node=if 1-u-v>=math.max(u,v) then a elseif u>=v then b else c
	return node,origin+dist*d,f,dist,u,v
end
function G.hit(g,origin,d,blade,width,needGuide)
	local node,point,f,dist,u,v=G.contact(g,origin,d)
	if not node then return end
	local a,b,c=g.nodes[f[1]],g.nodes[f[2]],g.nodes[f[3]]
	local normal=unit(normalAt(g,a)*(1-u-v)+normalAt(g,b)*u+normalAt(g,c)*v)
	local section=f.section
	local kind,edge=G.check(g,node.id,blade,width,needGuide)
	local hidden
	if kind=="widen" and needGuide~=false then
		edge,hidden=G.visibleGuide(g,origin,edge,blade or 4,width or 3)
	end
	if (not section or section==0) and node.section==0 then kind="spent" end
	local depth=if node.rest>node.floor then (node.rest-node.r)/(node.rest-node.floor) else 1
	return {kind=kind,point=point,normal=normal,section=G.live(g,node) or (section>0 and section or nil),id=node.id,
		edgeId=edge,edgeHidden=hidden,edgePoint=edge and (g.nodes[edge].pos+axis),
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
	table.clear(g.preview)
	table.clear(g.guideView)
end

function G.live(g,n)
	if n.section>0 and g.sections[n.section].pct<100 then return n.section end
	if n.peer and g.sections[n.peer].pct<100 then return n.peer end
end

-- Compact quartic brush; never sweep the entire mesh for a pass.
local function propose(g,n,blade,width)
	local key=material(g,n)
	local half=g.B.brushRadius+g.B.brushUpgrade*(width-3)
	local step=g.B.cutDepth*blade/4
	local values,witness={},{}
	local function visit(row)
		-- Dot-product chord in undeformed pencil space follows the brush across
		-- the round barrel and wraps lane 71 -> 0 without a seam.
		local center=g.nodes[row[n.j]]
		local span=math.min(N/2,math.ceil(half*15/math.max(.3,math.min(center.rest,n.rest))))
		for dj=-span,math.min(span,N/2-1) do
			local o=g.nodes[row[(n.j+dj)%N]]
			if not G.live(g,o) or o.r<=o.floor+EPS or material(g,o)~=key then continue end
			local offset=o.base-n.base
			local q=dot(offset,offset)/(half*half)
			if q>=1 then continue end
			local bottom=o.floor
			if key=="Paint" then bottom=math.max(bottom,o.rest-g.B.paintThickness)
			elseif key=="Graphite" and not o.tip then continue end
			local gain=math.min(o.r-bottom,step*(1-q)^2)
			if gain>EPS then values[o.id]=o.rest-o.r+gain end
		end
	end
	for i=n.row,1,-1 do
		if n.base.X-g.rows[i].x>half+.65 then break end
		visit(g.rows[i])
	end
	for i=n.row+1,#g.rows do
		if g.rows[i].x-n.base.X>half+.65 then break end
		visit(g.rows[i])
	end
	-- A finished shoulder can yield just enough to support the new brush.
	-- Include those samples in the SAME projection with the real live edges
	-- as boundary conditions. Assuming a neighbouring shoulder was already
	-- at its deepest floor would incorrectly permit steep section seams.
	local queue={}
	for id in pairs(values) do queue[#queue+1]=id end
	local hop=1
	while hop<=#queue do
		local id=queue[hop]
		hop+=1
		local o=g.nodes[id]
		for i=1,#o.links,2 do
			local j=o.links[i]
			local other=g.nodes[j]
			if other.section>0 and not G.live(g,other) then
				local required=math.min(other.rest-other.floor,values[id]-o.links[i+1])
				if required>(values[j] or other.rest-other.r)+EPS then
					values[j]=required
					queue[#queue+1]=j
				end
			end
		end
	end
	project(g,values,witness)
	local delta=(values[n.id] or (n.rest-n.r))-(n.rest-n.r)
	local bottom=if key=="Paint" then math.max(n.floor,n.rest-g.B.paintThickness) else n.floor
	-- Discard microscopic repeat cuts (no changes, no pay, no hidden smoothing).
	if delta<math.min(.025,math.max(EPS,n.r-bottom))-.000001 or delta<=EPS then
		local edge=witness[n.id]
		if not edge or not G.live(g,g.nodes[edge]) or g.nodes[edge].r<=g.nodes[edge].floor+.001 then
			local best=-math.huge
			for i=math.max(1,n.row-8),math.min(#g.rows,n.row+8) do
				local row=g.rows[i]
				for j=0,N-1 do
					local o=g.nodes[row[j]]
					if o==n or not G.live(g,o) or o.r-o.floor<.03 then continue end
					local d=length(o.base-n.base)
					if d>.4 and d<=half*2.5 then
						local score=(n.rest-n.r)-(o.rest-o.r)-math.abs(d-half)*.32
						if score>best then edge,best=o.id,score end
					end
				end
			end
		end
		return nil,edge
	end
	return values
end

-- Near a deep lip the correct support point can be on the far side. If
-- possible guide the player to a visible brush centre whose footprint helps
-- that exact witness. Otherwise identify it through the mesh as a walk-around
-- target, not as a point the player can currently cut from inside the desk.
function G.visibleGuide(g,eye,id,blade,width)
	if not id then return nil,true end
	local cache=g.guideView
	if cache.id==id and cache.blade==blade and cache.width==width and length(eye-cache.eye)<.14 then
		return cache.target,cache.hidden
	end
	local edge=g.nodes[id]
	local function visible(o)
		local dest=axis+o.pos
		local delta=dest-eye
		local range=length(delta)
		if range<.01 or range>12.45 or dest.Y<.10 then return false end
		local f,t=trace(g,eye-axis,delta/range)
		return f~=nil and math.abs(t-range)<.035 and (f[1]==o.id or f[2]==o.id or f[3]==o.id)
	end
	local target,hidden=id,not visible(edge)
	if hidden then
		local options={}
		local brush=g.B.brushRadius+g.B.brushUpgrade*(width-3)
		for ri=math.max(1,edge.row-5),math.min(#g.rows,edge.row+5) do
			local row=g.rows[ri]
			for dj=-14,14 do
				local o=g.nodes[row[(edge.j+dj)%N]]
				local d=length(o.base-edge.base)
				if o~=edge and d<brush and G.live(g,o) and o.r>o.floor+.025
					and axis.Y+o.pos.Y>.10 and material(g,o)==material(g,edge) then
					table.insert(options,{o,d})
				end
			end
		end
		table.sort(options,function(a,b)
			if a[2]==b[2] then return a[1].id<b[1].id end
			return a[2]<b[2]
		end)
		local tried=0
		for _,opt in ipairs(options) do
			local o=opt[1]
			if visible(o) then
				local values=propose(g,o,blade,width)
				if values and values[id] and values[id]>edge.rest-edge.r+.003 then
					target,hidden=o.id,false
					break
				end
				tried+=1
				if tried>=12 then break end
			end
		end
	end
	cache.id,cache.eye,cache.blade,cache.width=id,eye,blade,width
	cache.target,cache.hidden=target,hidden
	return target,hidden
end

-- A support witness can itself sit at the bottom of a neighbouring dip.
-- Follow the chain on this same revision: highlight a real, legal next pass,
-- not another red reticle. The result is cached while the player aims.
local function guideTarget(g,n,blade,width,first)
	local id,seen=first,{[n.id]=true}
	for i=1,20 do
		if not id or seen[id] then break end
		seen[id]=true
		local o=g.nodes[id]
		if not G.live(g,o) or o.r<=o.floor+EPS then break end
		local values,nextId=propose(g,o,blade,width)
		if values then return id end
		id=nextId
	end
	-- Alternate rim direction for tight corners / disconnected material bands.
	local candidates={}
	for ri=math.max(1,n.row-8),math.min(#g.rows,n.row+8) do
		local row=g.rows[ri]
		for dj=-18,18,2 do
			local o=g.nodes[row[(n.j+dj)%N]]
			if not seen[o.id] and G.live(g,o) and o.r>o.floor+.025 then
				local dist=length(o.base-n.base)
				if dist>.35 then table.insert(candidates,{o,(o.rest-o.r)+dist*.28}) end
			end
		end
	end
	table.sort(candidates,function(a,b) return a[2]<b[2] end)
	for i=1,math.min(#candidates,16) do
		local o=candidates[i][1]
		if propose(g,o,blade,width) then return o.id end
	end
end

function G.check(g,id,blade,width,needGuide)
	local n=g.nodes[id]
	if not n or not G.live(g,n) then return "spent" end
	if n.r<=n.floor+EPS or (not n.tip and material(g,n)=="Graphite") then return "limit" end
	blade,width=blade or 4,width or 3
	local cache=g.preview
	if cache.id~=id or cache.blade~=blade or cache.width~=width then
		cache.values,cache.edge=propose(g,n,blade,width)
		cache.id,cache.blade,cache.width,cache.resolved=id,blade,width,false
	end
	if cache.values then return "cut" end
	if needGuide~=false and not cache.resolved then cache.edge=guideTarget(g,n,blade,width,cache.edge) cache.resolved=true end
	return "widen",cache.edge
end

local function commit(g,id,blade,width,values)
	local n=g.nodes[id]
	local k=G.live(g,n)
	local key=material(g,n)
	local changed,sections,affected,collapses={},{},{},{}
	local applied=0
	local weights={Wood=0,Paint=0,Graphite=0}
	local function sink(other,depth)
		local dest=math.max(other.floor,other.rest-depth)
		if dest>=other.r-EPS then return 0 end
		local diff=other.r-dest
		setRadius(other,dest)
		changed[other.id]=other.r
		if other.section>0 then affected[other.section]=true end
		if other.peer then affected[other.peer]=true end
		return diff
	end
	for j,depth in pairs(values) do
		local other=g.nodes[j]
		local band=material(g,other)
		local diff=sink(other,depth)
		if G.live(g,other) then
			applied+=diff
			weights[band]+=diff
		end
	end
	local function pct(s)
		return math.clamp((s.initial-volume(g.nodes,s.faces))/(s.initial-s.floorVolume),0,1)
	end
	local collapse
	for region in pairs(affected) do
		local s=g.sections[region]
		if s.pct<100 then
			local fraction=pct(s)
			if fraction>=g.B.collapse then
				s.pct=100
				local c={x0=s.x0,x1=s.x1,percent=fraction,section=region}
				collapses[region]=c
				collapse=collapse or c
			else s.pct=math.max(s.pct,100*fraction) end
			sections[region]=s.pct
		end
	end
	-- A cleared section retains its smooth shoulder under adjacent live wood.
	-- Only already-cleared interiors may settle as that shoulder is worked.
	local loose={}
	for i=1,#g.sections do
		if not (affected[i] or affected[i-1] or affected[i+1]) then continue end
		local s=g.sections[i]
		if s.pct==100 then
			for _,j in ipairs(s.ids) do
				local o=g.nodes[j]
				if not G.live(g,o) and o.r>o.floor+EPS then loose[j]=o.rest-o.floor end
			end
		end
	end
	if next(loose) then
		project(g,loose)
		for j,depth in pairs(loose) do sink(g.nodes[j],depth) end
	end
	local patch={}
	for j,r in pairs(changed) do table.insert(patch,j) table.insert(patch,r) end
	updateBounds(g,patch)
	table.clear(g.preview)
	table.clear(g.guideView)
	local amount=math.max(1,math.round(blade*width*math.min(1,applied/(g.B.cutDepth*blade*1.25))))
	-- One reward budget per sweep, including strokes across a material seam.
	local counts={Wood=0,Paint=0,Graphite=0}
	local left=amount
	for _,band in ipairs({"Graphite","Paint"}) do
		if weights[band]>0 then
			counts[band]=math.clamp(math.round(amount*weights[band]/applied),1,left)
			left-=counts[band]
			if left==0 then break end
		end
	end
	counts.Wood=left
	return {patch=patch,counts=counts,section=k,percent=g.sections[k].pct,sections=sections,
		material=key,amount=amount,collapse=collapse,collapses=collapses}
end

function G.cut(g,id,blade,width)
	if G.check(g,id,blade,width,false)~="cut" then return end
	return commit(g,id,blade,width,g.preview.values)
end

-- Rays are sampled BEFORE changing any vertex. A maximum of individually legal
-- depth fields is still slope-limited. Never stack brush depth on a turn or
-- bridge through empty space. A blocked centre cannot erode its own rim.
function G.sweep(g,origin,dirs,blade,width,eye)
	local seen,values={},{}
	local last,point
	local function sample(o,d)
		local n,p=G.contact(g,o,d)
		if not n or seen[n.id] then return end
		seen[n.id]=true
		if G.check(g,n.id,blade,width,false)~="cut" then return end
		last,point=n.id,p
		for j,depth in pairs(g.preview.values) do
			values[j]=math.max(values[j] or 0,depth)
		end
	end
	local walk=(eye or origin)-origin
	local total,along=0,0
	for i=2,#dirs do total+=length(dirs[i]-dirs[i-1]) end
	if total<g.B.minTravel or total>g.B.maxTravel then return end
	sample(origin,dirs[1])
	for i=2,#dirs do
		local a,b=dirs[i-1],dirs[i]
		-- At full reach the spacing is less than a quarter stud.
		local segment=length(b-a)
		local steps=math.ceil(segment/.018+length(walk)*segment/(total*.2))
		for j=1,steps do
			local t=j/steps
			local o=origin+walk*((along+t*segment)/total)
			sample(o,if j==steps then b else unit(a+(b-a)*t))
		end
		along+=segment
	end
	if last then return commit(g,last,blade,width,values),point end
end
return G
