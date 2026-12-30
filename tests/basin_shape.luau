-- Radius guard, visible pit width, deliberate edge work, seam closure and graphite.
-- Uses the production cutter/rays. No radius or progress is set by the test.
local B = require("../src/shared/Balance")
local G = require("../src/shared/Surface")
local V, mag = vector.create, vector.magnitude
local function near(a,b,tol,msg)
    assert(math.abs(a-b) <= tol, (msg or "mismatch")..": "..tostring(a).." vs "..tostring(b))
end
local conf=table.clone(B)
conf.count,conf.meters,conf.studs=10,50,10*B.sectionSize
local g,mirror=G.new(conf),G.new(conf)
local m=g.lanes or G.lanes
local axis=V(0,5.2,0)
local k=6
local sec=g.sections[k]
local row=sec.rows[math.ceil(#sec.rows*.5)]
local probe=g.nodes[row[0]]
local origin,d=V(probe.pos.X,5.2,9),V(0,0,-1)
local function center(model)
    local h=assert(G.hit(model,origin,d),"ray missed surface")
    assert(h.id==probe.id and h.section==k, "ray reached a different surface")
    return h
end
local function replica(result)
    G.apply(mirror,result.patch)
    for _,s in ipairs(g.sections) do mirror.sections[_].pct=s.pct end
    for i=1,#result.patch,2 do
        local id=result.patch[i]
        near(g.nodes[id].r,mirror.nodes[id].r,1e-6)
        local n=g.nodes[id]
        assert(n.pos.X==n.base.X)
        for _,f in ipairs(n.faces) do
            local a,b,c=g.nodes[f[1]],g.nodes[f[2]],g.nodes[f[3]]
            assert(mag(vector.cross(b.pos-a.pos,c.pos-a.pos))>1e-7,"collapsed triangle in working basin")
            for j=1,3 do
                local o=g.nodes[f[j]]
                local step=mag(n.base-o.base)
                assert(math.abs((n.rest-n.r)-(o.rest-o.r))<=.54*step+.001,"steep shelf or seam after stroke")
            end
        end
    end
end
local stages={}
local function carve(id)
    local c=G.cut(g,id,4,3)
    if c and c.amount and c.amount>0 then
        assert(c.material~="Graphite","side cut produced black shavings")
        replica(c)
        return true
    end
    return false
end
local count=0
for i=1,128 do
    local h=center(g)
    if not carve(h.id) then break end
    stages[h.material]=true
    count+=1
end
assert(count>0 and count<128 and stages.Paint,"material was not cut / no stable stop")
local locked=probe.r
assert(locked>probe.floor+.05,"center alone penetrated to graphite")
near(center(g).dist,center(mirror).dist,1e-4)
local oldprogress=sec.pct
local snap=G.snapshot(g)
for i=1,30 do assert(not carve(probe.id),"blocked stroke awarded material") end
assert(sec.pct==oldprogress and probe.r==locked,"stationary strokes altered the pit")
local unchanged=G.snapshot(g)
assert(#snap==#unchanged)
for i=1,#snap do assert(snap[i]==unchanged[i],"unworked rim eroded") end
local fresh=G.new(conf)
G.apply(fresh,snap)
for id,n in ipairs(g.nodes) do
    near(n.r,fresh.nodes[id].r,1e-6)
    if n.base.Z<0 or math.abs(n.base.X-probe.base.X)>10 then assert(n.r==n.rest,"remote erosion") end
end

-- Measure the footprint through the center in both independent surface axes.
-- We count to the FIRST intact vertex on each side (one mesh-cell uncertainty).
local function diameter()
    local delta=probe.rest-probe.r
    local axial=0
    for _,step in {-1,1} do
        for ri=probe.row+step,if step<0 then 1 else #g.rows,step do
            local n=g.nodes[g.rows[ri][probe.j]]
            if n.rest-n.r<=.0001 then axial+=math.abs(n.base.X-probe.base.X); break end
        end
    end
    local circum=0
    for _,step in {-1,1} do
        local prev=probe
        for i=1,m do
            local n=g.nodes[row[(probe.j+i*step)%m]]
            circum+=mag(n.base-prev.base); prev=n
            if n.rest-n.r<=.0001 then break end
        end
    end
    return delta,axial,circum
end
local centerDepth,axial,circum=diameter()
assert(centerDepth>0 and math.min(axial,circum)+.12>=3.35*centerDepth,"stationary footprint too narrow")
print(string.format("  center lock depth %.3f, diameters on resting shell %.3f / %.3f",centerDepth,axial,circum))

-- As players would, follow the suggested rim rather than changing the radii.
-- G.cut is the authoritative geometric operation. CLI timing tests independently
-- require an actual visible ray with reach for EVERY stroke.
local targeted=0
while probe.r>probe.floor+.00001 and targeted<12000 do
    local h=center(g)
    if h.kind=="cut" then assert(carve(h.id),"legal center could not cut")
    else
        assert(h.kind=="widen" and h.edgeId and h.edgePoint,"no actionable rim highlight")
        local id=h.edgeId
        assert(id~=probe.id and G.check(g,id,4,3)=="cut","highlight must point to a usable rim, not a second blocked target")
        assert(carve(id),"rim target failed")
    end
    assert(sec.pct<100,"single basin collapsed before reaching visible side graphite")
    targeted+=1
end
assert(probe.r<locked-.05,"manual widening never unlocked center")
near(probe.r,probe.floor,.001,"side never exposed graphite")
near(probe.floor,conf.coreRadius,.005,"wrong side guard")
assert(center(g).kind=="limit" and not carve(probe.id),"protected side graphite cut")
local dep,dx,ds=diameter()
assert(math.min(dx,ds)+.12>=3.50*dep and math.max(dx,ds)<=6*dep+1,"guided deep basin diameter outside design tolerance")
print(string.format("  limit depth %.3f, diameters %.3f / %.3f (%.2fx / %.2fx), %d intentional rim/center cuts",dep,dx,ds,dx/dep,ds/dep,targeted))
for _,id in ipairs(sec.ids) do
    local n=g.nodes[id]; assert(n.r>=n.floor-.00001)
end

-- Work at a real exposed tip face from the side; it must still pay black only.
local tip=G.new(conf)
local found=false
for _,id in ipairs(tip.sections[1].ids) do
    local n=tip.nodes[id]
    if n.rest>=conf.coreRadius-.0001 or n.rest<=n.floor+.001 or n.dir.Z<.95 then continue end
    local o=n.pos+axis+V(0,0,4)
    local h=G.hit(tip,o,d)
    if h and h.id==id and h.kind=="cut" then
        local c=G.cut(tip,id,4,3)
        if c and c.amount and c.amount>0 then
            assert(h.material=="Graphite" and c.material=="Graphite")
            found=true; break
        end
    end
end
assert(found,"exposed tip did not yield graphite at a legal ray")
print(string.format("PASS: fixed center stopped after %d cuts; %.3f radius before widening, %.3f after; %d deliberate cuts; tip graphite",count,locked,probe.r,targeted))