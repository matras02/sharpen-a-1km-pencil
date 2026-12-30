-- Run with tools/luau.exe tests/black.luau. Uses the same vectors as the game.
local Piles=require("../src/server/Piles")
local graphite={Graphite=24,Wood=0,Paint=0,Gold=0}
local ordinary={Graphite=0,Wood=17,Paint=6,Gold=1}
local V=vector.create

local function check(list)
	assert(#list<=14)
	local seen={}
	for i,p in ipairs(list) do
		assert(not seen[p.id])
		seen[p.id]=true
		local c=p.counts
		assert(c.Graphite==0 or c.Wood+c.Paint+c.Gold==0,"mixed graphite")
		assert(math.abs(p.pos.Z)>=8 and math.abs(p.pos.Z)<44 and p.pos.X>=0 and p.pos.X<=87)
		for j=1,i-1 do
			assert(vector.magnitude(list[j].pos-p.pos)>=3.3,"overlapping targets")
		end
	end
end

for _,first in {graphite,ordinary} do
	local second=if first==graphite then ordinary else graphite
	for _,side in {-1,1} do
		local pos=V(8,.38,side*8)
		local list={}
		assert(Piles.add(list,1,pos,first,14)==pos)
		local elsewhere=Piles.add(list,2,pos,second,14)
		assert(elsewhere~=pos and list[1].pos==pos)
		assert(Piles.add(list,3,pos,second,14)==elsewhere and #list==2)
		check(list)
	end
end

local list,issued={},{}
math.randomseed(17)
for i=1,5000 do
	local counts=if i<=14 or math.random()<.5 then ordinary else graphite
	local pos=if i<=14 then V(5*i,.38,8) else V(math.random(1,74),.38,if math.random()<.5 then -8 else 8.5)
	for k,v in counts do issued[k]=(issued[k] or 0)+v end
	Piles.add(list,i,pos,counts,14)
	check(list)
end
assert(#list==14)
local ledger={}
function ledger.collect(remaining,counts)
	local total=0
	for k,v in counts do
		remaining[k]-=v
		total+=v
		counts[k]=0
	end
	return total
end
while #list>0 do
	local id=list[1].id
	assert(Piles.take(list,id,ledger,issued)>0)
	assert(Piles.take(list,id,ledger,issued)==0)
end
for _,v in issued do assert(v==0,"lost units") end
print("PASS: disjoint graphite targets on both sides, 5000 deposits, compaction and exact pickup totals")
