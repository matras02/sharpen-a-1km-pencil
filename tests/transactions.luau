-- Run tools/luau.exe tests/transactions.luau at the project root.
-- Same synchronous modules used by the server, no DataModel or network.
local B=require("../src/shared/Balance")
local E=require("../src/shared/Economy")(B)
local L=require("../src/server/Ledger")(E)
local P=require("../src/server/Piles")(E,L)
local V=vector.create
local function noGold() return .999 end
local function lucky() return 0 end
local function counts(w,p,g,y)
	return {Wood=w,Paint=p,Graphite=g,Gold=y}
end
local function equal(a,b)
	for _,k in E.stocks do assert(a[k]==b[k],k.." expected "..b[k].." got "..a[k]) end
end
local function sum(list)
	local all=E.empty()
	for _,pile in ipairs(list) do
		for _,k in E.stocks do
			local n=pile.counts[k]
			assert(n>=0 and n%1==0)
			if k~=pile.key then assert(n==0,"materials mixed") end
			all[k]+=n
		end
	end
	return all
end

-- Existing prices and effects must survive the UI changing labels.
equal(E.prices,counts(1,2,4,90))
do
	local d=E.new()
	assert(E.effect(d,"Bag")==576 and E.effect(d,"Scoop")==144)
	assert(d.coins==0 and E.count(d.inventory)==0)
	assert(L.buy(d,"Plane",0)=="poor" and L.buy(d,"Plane",1)=="invalid")
	assert(L.buy(d,"Unknown",0)=="invalid" and L.buy(d,"Bag",-1)=="invalid")
	d.coins=100000
	for _,spec in {
		{"Plane",{100,580,1720,4110,7950},{1,1.20,1.44,1.72,2.06,2.45}},
		{"Scoop",{650,2000,3950},{144,288,576,1152}},
		{"Bag",{700,2350,4800},{576,960,1536,2304}},
	} do
		local key,costs,effects=table.unpack(spec)
		assert(E.effect(d,key)==effects[1])
		for i,price in ipairs(costs) do
			local before=d.coins
			assert(L.buy(d,key,i-1,-1)=="bought") -- bogus client price ignored
			assert(L.buy(d,key,i-1)=="invalid") -- stale replay
			assert(d.coins==before-price and d.levels[key]==i and E.effect(d,key)==effects[i+1])
		end
		local before=d.coins
		assert(L.buy(d,key,#costs)=="max" and d.coins==before)
	end
	assert(E.count(E.new().inventory)==0 and E.new().levels.Plane==0)
end

-- Partial scoops pick high-value items first, leave everything else in
-- the pile, and never award currency before a sale.
do
	local d=E.new()
	local pile=counts(800,100,60,1)
	assert(L.collect(d,pile)==144)
	equal(d.inventory,counts(0,83,60,1))
	equal(pile,counts(800,17,0,0))
	for _=1,3 do assert(L.collect(d,pile)==144) end
	assert(L.collect(d,pile)==0 and d.coins==0)
	equal(d.inventory,counts(415,100,60,1))
	equal(pile,counts(385,0,0,0))
	local expected=415+2*100+4*60+90
	assert(L.sell(d,999999)==expected and L.sell(d)==0)
	assert(d.coins==expected and E.count(d.inventory)==0)
	assert(L.buy(d,"Scoop",0)=="bought")
	assert(L.collect(d,pile)==288 and L.collect(d,pile)==97)
	assert(L.sell(d)==385 and d.coins==expected-650+385)
end

-- Every material gets only its own share. A rare drop replaces an
-- ordinary shaving. Pure graphite is never converted into gold.
do
	local normal=L.cut(E.empty(),1,12,15,12,noGold)
	local jackpot=L.cut(E.empty(),1,12,15,12,lucky)
	assert(normal.Wood>0 and normal.Paint>0 and normal.Graphite>0 and normal.Gold==0)
	equal(jackpot,counts(0,0,normal.Graphite,normal.Wood+normal.Paint))
	equal(L.cut(E.empty(),1,0,0,0,lucky),E.empty())
	local carry=E.empty()
	local t=B.fresh()
	local function draw(x,dx,scale)
		local gain,w,g,_,_,paint=B.stroke(t,{V(x,.523599,0),V(x+dx,.523599,0)},0,scale)
		return L.cut(carry,gain,w,g,paint,noGold)
	end
	local graphite,wood,paint=0,0,0
	for _=1,8 do
		local lead=draw(0,3,1)
		assert(lead.Wood+lead.Paint+lead.Gold==0)
		graphite+=lead.Graphite
		local cedar=draw(9,7,1)
		assert(cedar.Graphite+cedar.Paint+cedar.Gold==0)
		wood+=cedar.Wood
	end
	for i=1,20 do
		local coat=draw(50+i*15,10,.08)
		assert(coat.Wood+coat.Graphite+coat.Gold==0)
		paint+=coat.Paint
	end
	assert(wood>0 and graphite>0 and paint>0)
	print("Typed drops",wood,graphite,paint)
end

-- Spawn protection, range, incomplete pickup, full bag, sale and return.
do
	local list,d={},E.new()
	local p=P.add(list,d.stations,20,1,"Wood",640,10)
	assert(P.add(list,d.stations,21,1,"Wood",8,10)==p and #list==1)
	local here=V(p.x,3,p.z)
	assert(P.pickup(list,d,here,10)==0)
	assert(P.pickup(list,d,V(p.x,15,p.z),12)==0)
	assert(P.pickup(list,d,V(p.x+8,3,p.z),12)==0)
	d.inventory.Paint=551
	assert(P.pickup(list,d,here,12)==25)
	assert(p.counts.Wood==623 and #list==1)
	local amount,near=P.pickup(list,d,here,13)
	assert(amount==0 and near and #list==1 and p.counts.Wood==623)
	assert(L.sell(d)==1127)
	for _=1,4 do assert(P.pickup(list,d,here,14)==144) end
	assert(#list==1 and p.counts.Wood==47)
	assert(L.sell(d)==576 and P.pickup(list,d,here,15)==47 and #list==0)
end

-- Bounded pool with two sides, all four materials and both endpoints.
do
	local list,expected={},E.empty()
	local stations={Sell={x=0,z=12.5},Shop={x=B.total,z=-12.5}}
	for n=1,160 do
		local x=(n-1)%40*B.total/39
		local sign=if n%8<4 then -1 else 1
		local key=E.stocks[(n-1)%4+1]
		local q=1+n%13
		P.add(list,stations,x,sign,key,q,n)
		expected[key]+=q
		assert(#list<=E.maxPiles and E.maxPiles==24)
		equal(sum(list),expected)
		for i,p in ipairs(list) do
			assert(p.x>=-40 and p.x<=3640 and math.abs(p.z)<43 and math.abs(p.z)>10)
			for _,s in pairs(stations) do assert(not E.inside(s,p.x,p.z)) end
			for j=i+1,#list do
				local other=list[j]
				assert(math.abs(p.x-other.x)>=3.35 or math.abs(p.z-other.z)>=3.35)
			end
		end
	end
	assert(#list==E.maxPiles)
	print("Bounded piles",#list,"preserved",E.count(expected))
end

-- Placement authority rejects invalid geometry, out-of-bounds inputs,
-- other personal counters and piles. Missing stock is
-- usable again and repair after a reset must leave both counters valid.
do
	local t=B.fresh()
	local stations=E.new().stations
	local function valid(x,z,piles) return E.valid(t,stations,"Sell",x,z,piles) end
	assert(E.near(V(-10,3,3.5),stations.Sell) and not E.near(V(-40,3,3.5),stations.Sell))
	assert(not E.valid(t,stations,"Bogus",0,15))
	assert(valid(-10,3.5) and valid(-38,42) and valid(3638,-42))
	for _,p in {{-39,15},{3639,15},{90,43},{80,-43},{0/0,15},{80,math.huge},{"X",15},
		{-21.5,3.5},{30,0},{B.total+8,0}} do
		assert(not valid(p[1],p[2]),"placement accepted "..tostring(p[1])..","..tostring(p[2]))
	end
	-- Former lamp, books and cabinet footprints are now clear.
	assert(valid(11,-36.4) and valid(191,-36.4) and valid(30.4,-34.6) and valid(45,40))
	assert(valid(34,15) and not valid(34,15,{{x=34,z=15}}))
	for x=24,36 do buffer.writeu16(t.depth,2*((B.sides+1)*x+B.sides),65535) end
	B.prepare(t)
	assert(valid(30,0))
	stations.Sell={x=30,z=0}
	stations.Shop={x=30,z=34}
	local piles={{x=30,z=12.5},{x=30,z=-12.5},{x=30,z=23.5},{x=30,z=-23.5}}
	assert(not E.repair(t,stations,piles))
	t=B.fresh()
	assert(E.repair(t,stations,piles),"reset left a counter embedded in fresh stock")
	for k,p in pairs(stations) do assert(E.valid(t,stations,k,p.x,p.z,piles)) end
	assert(not E.repair(t,stations,piles))
end
print("PASS: typed shavings, pickup, bag, prices, purchases, relocation and bounded piles")
