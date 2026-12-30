-- Pure Luau regression tests for the rendered triangles and saved radii.
local G = require("../src/shared/Surface")
local B = require("../src/shared/Balance")
local V, magnitude = vector.create, vector.magnitude
local model, client = G.new(B), G.new(B)
local start, finish = model.rows[1], model.rows[#model.rows]
assert(B.meters==(if B.testMode then B.testMeters else B.stageMeters))
assert(B.collapse==.8 and #model.sections==B.count)
assert(start.x==.08 and finish.x==78.85 and #G.snapshot(model)==0)

-- The cut acts on only one side of the final section. Never approach
-- from above or from below the desk. A single physical ray goes through
-- every material it encounters until it reaches the half-radius guard.
local k=B.count
local section=model.sections[k]
local row=section.rows[math.ceil(#section.rows/2)]
local probe=model.nodes[row[0]]
local o,d=V(probe.pos.X,5.2,9), V(0,0,-1)
local layers={}
local passes=0
local function trace()
	local a,b=assert(G.hit(model,o,d)),assert(G.hit(client,o,d))
	assert(a.id==b.id and a.kind==b.kind and math.abs(a.dist-b.dist)<.0001)
	return a
end
local center=trace()
assert(center.id==probe.id and center.kind=="cut" and center.section==k)
assert(not G.hit(model,V(o.X,o.Y,22),d) and not G.hit(model,o,-d))
while trace().kind=="cut" do
	local hit=trace()
	local before=section.pct
	local result=assert(G.cut(model,hit.id,4,3))
	assert(result.percent>before and result.percent<80 and not result.collapse)
	assert(result.material==hit.material and result.section==k)
	for i=1,#result.patch,2 do
		local n=model.nodes[result.patch[i]]
		assert(n.section==k and math.abs(n.pos.X-o.X)<=1.481)
		assert(magnitude(probe.dir-n.dir)*probe.rest<=.901)
		assert(n.r<client.nodes[n.id].r and n.r>=n.floor)
	end
	G.apply(client,result.patch)
	layers[hit.material]=true
	passes+=1
	assert(passes<18)
end
assert(layers.Wood and layers.Graphite)
if probe.lacquer then assert(layers.Paint) end
assert(trace().kind=="limit" and math.abs(trace().depth-1)<.00001)
assert(probe.r>=B.coreRadius/2 and probe.r<B.coreRadius/2+.001)
local doneAt=section.pct
for _=1,20 do assert(not G.cut(model,probe.id,7,6)) end
assert(section.pct==doneAt)
for id,n in ipairs(model.nodes) do
	assert(n.r==client.nodes[id].r)
	if n.section~=k or n.pos.Z<0 then assert(n.r==n.rest and n.pos==n.base) end
end
local expanded=false
for i=1,30 do
	local h=G.hit(model,o+V(-i*.1,0,0),d)
	if h and h.section==k and h.kind=="cut" then
		local r=model.nodes[h.id].r
		assert(G.cut(model,h.id,4,3))
		assert(model.nodes[h.id].r<r and probe.r==probe.floor and section.pct>doneAt)
		expanded=true
		break
	end
end
assert(expanded)
local fresh=G.new(B)
G.apply(fresh,G.snapshot(model))
for id,n in ipairs(model.nodes) do
	assert(n.r==fresh.nodes[id].r and magnitude(n.pos-fresh.nodes[id].pos)<.00001)
	assert(n.base.X==n.pos.X)
end
print(string.format("PASS: fixed ends, local footprint, material transitions, depth %.6f, blocked recuts, edge and snapshot (%d m)",probe.r,B.meters))

-- A fully collapsed stage must still have a closed longitudinal wall.
-- For each edge, find the actual nearest point to the axis, including
-- diagonals and chords between two angular lanes.
for _,sec in ipairs(model.sections) do
	local collapse
	for _,id in ipairs(sec.ids) do
		local n=model.nodes[id]
		while n.r>n.floor+.00001 and not collapse do
			local old=sec.pct
			local result=assert(G.cut(model,id,7,6))
			assert(old<80 and sec.pct>old)
			collapse=result.collapse
			if collapse then
				assert(collapse.percent>=B.collapse and sec.pct==100)
				assert(#result.patch==#sec.ids*2)
			else
				assert(math.abs(sec.pct-100*(1-G.volume(model.nodes,sec.faces)/sec.initial))<.00001)
			end
		end
		if collapse then break end
	end
	assert(collapse,"could not complete section")
	for _,id in ipairs(sec.ids) do
		local n=model.nodes[id]
		assert(n.r==n.floor and not G.cut(model,id,7,6))
	end
end
local minR=math.huge
for _,face in ipairs(model.faces) do
	for j=1,3 do
		local a,b=model.nodes[face[j]],model.nodes[face[j%3+1]]
		if a.section==0 or b.section==0 then continue end
		local p,q=V(0,a.pos.Y,a.pos.Z),V(0,b.pos.Y,b.pos.Z)
		local line=q-p
		local t=math.clamp(-vector.dot(p,line)/math.max(1e-12,vector.dot(line,line)),0,1)
		minR=math.min(minR,magnitude(p+line*t))
	end
end
assert(minR>=B.coreRadius*.5-1e-6 and minR<B.coreRadius*.5+.001)
assert(G.hit(model,o,d).kind=="spent" and G.hit(model,V(o.X,5.2,-9),-d).kind=="spent")
assert(start.x==.08 and finish.x==78.85)
print(string.format("PASS: %d collapses at >=80%%, minimum wall radius %.7f, intact end rings",B.count,minR))
