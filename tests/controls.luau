-- Continuous rays, seams and transaction boundaries. Run with tools/luau.
local G=require("../src/shared/Surface")
local B=require("../src/shared/Balance")
local L=require("../src/server/Ledger")(B)
local P=require("../src/server/Piles")
local V=vector.create
local g=G.new(B)
local function ray(eye,point) return vector.normalize(point-eye) end
local function checkMesh()
	for i,row in ipairs(g.rows) do
		for j=0,G.lanes-1 do
			local n=g.nodes[row[j]]
			if row.x>=15 and n.section>0 then assert(math.abs(n.rest-5.2)<.00001) end
			if i>1 then assert(n.pos.X>g.nodes[g.rows[i-1][j]].pos.X) end
			local o=g.nodes[row[(j+1)%G.lanes]]
			if row.x>=3.55 then
				assert(vector.magnitude((n.pos+o.pos)*.5-V((n.pos.X+o.pos.X)*.5,0,0))>=B.coreRadius-.00001)
			end
			for k=1,#n.links,2 do
				local other=g.nodes[n.links[k]]
				assert(math.abs(n.rest-n.r-other.rest+other.r)<=n.links[k+1]+.00004)
			end
		end
	end
end
checkMesh()
local eye=V(27,5.2,11)
local first=ray(eye,V(22,5.2,5.2))
local last=ray(eye,V(32,5.2,5.2))
assert(not G.sweep(g,eye,{first,first},4,3,eye+V(1,0,0)))
assert(#G.snapshot(g)==0)
local hit=assert(G.sweep(g,eye,{first,last},4,3))
local samples=0
for _,row in ipairs(g.rows) do
	if row.x>=22 and row.x<=32 then
		local n=g.nodes[row[0]]
		assert(n.r<n.rest-.10,"gap in fast pass at "..row.x)
		samples+=1
	end
end
assert(samples==10 and hit.amount<=12)
local replica=G.new(B)
G.apply(replica,hit.patch)
for i,n in ipairs(g.nodes) do assert(math.abs(n.r-replica.nodes[i].r)<.00001) end
local turn=G.new(B)
local back=assert(G.sweep(turn,eye,{first,last,first},4,3))
for i,n in ipairs(g.nodes) do assert(math.abs(n.r-turn.nodes[i].r)<.0001,"overpaid turn") end
assert(back.amount==hit.amount)
checkMesh()
local a=V(3,5.2,7)
local mixed=assert(G.sweep(g,a,{ray(a,V(2.4,5.2,1)),ray(a,V(5.8,5.2,2.32))},4,3))
local state=L.new()
local counts=L.cut(state,1,mixed)
assert(counts.Wood>0 and counts.Graphite>0 and counts.Graphite+counts.Wood==mixed.amount)
local piles={}
local wood,black=P.add(piles,1,V(4,.38,8.5),counts,14)
assert(#piles==2 and vector.magnitude(wood-black)>3.3)
assert(piles[1].counts.Graphite==0 and piles[2].counts.Wood==0)
checkMesh()
print("PASS: stationary cursor, ten rows of fast motion, turn, patch replay, round profile, slopes, tip seam and separate graphite piles")

-- The real render and the ray test share these faces. Every edge inside
-- the body must be owned twice, with opposite winding on the adjoining face.
local edges={}
for _,face in ipairs(g.faces) do
	for j=1,3 do
		local a,b=face[j],face[j%3+1]
		local id=math.min(a,b)*#g.nodes+math.max(a,b)
		local e=edges[id]
		if e then
			assert(e[1]==b and e[2]==a and not e.paired,"bad winding or extra surface")
			e.paired=true
		else edges[id]={a,b} end
	end
end
for _,e in pairs(edges) do
	if not e.paired then
		local row=g.nodes[e[1]].row
		assert(g.nodes[e[2]].row==row and (row==1 or row==#g.rows),"internal crack")
	end
end
for _,row in ipairs(g.rows) do
	if row.x~=3.38 then continue end
	for j=0,G.lanes-1 do
		local n=g.nodes[row[j]]
		local p=n.pos+V(0,5.2,0)
		for _,distance in ipairs({.3,1,6,12.4}) do
			local node,q=G.contact(g,p+n.dir*distance,-n.dir)
			assert(node==n and vector.magnitude(q-p)<.00025,"deformed seam not watertight")
		end
	end
end
print("PASS: shared edge winding and deformed lead/cedar seam from 72 angles at four distances")
