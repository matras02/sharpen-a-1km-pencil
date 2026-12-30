-- Invariants shared by the 5 m and 50 m presets. Independent from G.cut's
-- percent arithmetic: construct the minimum feasible shell from its geometry.
local G=require("../src/shared/Surface")
local B=require("../src/shared/Balance")
local V=vector.create
local g=G.new(B)
assert(B.meters==(if B.testMode then B.testMeters else B.stageMeters))
assert(B.collapse==.8 and #g.sections==B.count)
assert(math.abs(g.rows[1].x-.08)<1e-4 and math.abs(g.rows[#g.rows].x-78.85)<1e-4)
assert(#G.snapshot(g)==0)
local low,sideFaces,smallest={},0,math.huge
for id,n in ipairs(g.nodes) do
    assert(n.r==n.rest and n.floor<=n.r+1e-5 and n.floor>0)
    local p=V(n.base.X,0,0)+n.dir*n.floor
    low[id]={pos=p}
    if n.section>0 and not n.tip and n.rest>=B.coreRadius+.01 then
        assert(n.floor>=B.coreRadius-1e-5,"below protected graphite")
        -- The immutable ferrule/tip shoulders can impose a higher smooth floor.
        local edge=math.min(n.base.X-B.sectionStart,B.sectionStart+B.studs-n.base.X)
        if edge>12 and n.base.X>17 then assert(n.floor<=B.coreRadius+.006,"mid-barrel floor floats above graphite") end
    end
end
for _,sec in ipairs(g.sections) do
    local calculated=G.volume(low,sec.faces)
    assert(math.abs(calculated-sec.floorVolume)<.001 and calculated<sec.initial,"non-removable volume is invalid")
    local fraction=(sec.initial-G.volume(g.nodes,sec.faces))/(sec.initial-calculated)
    assert(math.abs(fraction)<1e-6 and sec.pct==0)
    for _,f in ipairs(sec.faces) do
        assert(vector.magnitude(vector.cross(g.nodes[f[2]].pos-g.nodes[f[1]].pos,g.nodes[f[3]].pos-g.nodes[f[1]].pos))>1e-7,"degenerate rest triangle")
        for j=1,3 do
            local ai,bi=f[j],f[j%3+1]
            local a,b=g.nodes[ai],g.nodes[bi]
            if a.tip or b.tip or a.rest<B.coreRadius+.01 or b.rest<B.coreRadius+.01 then continue end
            sideFaces+=1
            local p,q=low[ai].pos,low[bi].pos
            p,q=V(0,p.Y,p.Z),V(0,q.Y,q.Z)
            local e=q-p
            local t=math.clamp(-vector.dot(p,e)/math.max(1e-15,vector.dot(e,e)),0,1)
            smallest=math.min(smallest,vector.magnitude(p+t*e))
        end
    end
end
assert(sideFaces>0 and smallest>=B.coreRadius-3e-5,"a facet cuts through protected side graphite")
print(string.format("PASS: fixed ends, %d independent removable volumes, %d triangle edges, min side radius %.6f (%dm)",B.count,sideFaces,smallest,B.meters))