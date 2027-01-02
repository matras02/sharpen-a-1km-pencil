-- 1 km sweep benchmark. Follow the same stock and path as giant_distance.
-- Multiplayer estimates divide the measured work evenly. No overlaps, idle
-- time, network delay, walking, visits to the stalls or upgrade ramp-up.
local B=require("../src/shared/Balance")
local E=require("../src/shared/Economy")(B)
local L=require("../src/server/Ledger")(E)
local chance=.02/8 -- Ledger.cut's rare substitution per eligible unit.
local function point(x) return vector.create(x,math.pi/6,0) end
local function noGold() return 1 end
local function expected(q)
	return E.value(q)+chance*(q.Wood*(E.prices.Gold-E.prices.Wood)+q.Paint*(E.prices.Gold-E.prices.Paint))
end
local sweep=require('./rim')
local function run(level)
	local stock,player=B.fresh(),E.new()
	for k,spec in pairs(E.upgrades) do player.levels[k]=if level==0 then 0 else #spec.costs end
	local swipes,old,visits=0,0,0
	local carry,reference=E.empty(),E.empty()
	local actual,plain=E.empty(),E.empty()
	local function sell()
		if E.count(player.inventory)>0 then
			assert(L.sell(player)>0)
			visits+=1
		end
	end
	math.randomseed(7157)
	for x=0,B.total-1 do
		assert(stock.front==x)
		local a,b=point(x+.03),point(math.min(x+10,B.total))
		for i=0,350 do
			local gain,w,g,lo,hi,p
			if x<B.shoulder(stock) then gain,w,g,lo,hi,p=sweep(stock,level,i)
			else gain,w,g,lo,hi,p=B.stroke(stock,{a,b},level,1) end
			swipes+=1
			if lo then
				old+=42*gain+.35*(w+p+2*g)
				local q=L.cut(carry,gain,w,g,p,math.random)
				local r=L.cut(reference,gain,w,g,p,noGold)
				for k in pairs(E.prices) do
					actual[k]+=q[k]
					plain[k]+=r[k]
				end
				while E.count(q)>0 do
					if E.count(player.inventory)==E.effect(player,"Bag") then sell() end
					assert(L.collect(player,q)>0)
				end
			end
			if stock.front>x then break end
			a,b=b,a
		end
		assert(B.progress(stock,x)==1)
	end
	sell()
	assert(stock.meters==B.length and player.coins==E.value(actual))
	assert(E.count(actual)==E.count(plain) and actual.Graphite==plain.Graphite)
	local avg=expected(plain)
	assert(math.abs(avg/old-1)<.01)
	print(string.format("level=%d  length=%d m  swipes=%d  bag sales=%d",level,stock.meters,swipes,visits))
	for _,n in {1,4,8} do
		local hours=swipes/(3*3600*n)
		print(string.format("  players=%d  hours=%.4f  minutes=%.2f",n,hours,60*hours))
	end
	print(string.format("  old=%d  expected sales=%.2f  delta=%.3f%%  seeded sales=%d",math.floor(old),avg,(avg/old-1)*100,player.coins))
	print(string.format("  seeded units: wood=%d  paint=%d  graphite=%d  gold=%d",actual.Wood,actual.Paint,actual.Graphite,actual.Gold))
end
print("1 km. Carve the cone in arcs, then alternate side sweeps up to 10 studs at 3/s per player. Ideal parallelism.")
print("Cutting time only. Full collection. 50 m bonuses excluded in both economies.")
run(0)
run(#B.power-1)

-- A straight run from the nose encounters mainly the receding bare cone.
-- Explicitly check painted stock away from it as a separate sample.
local t=B.fresh()
local gain,w,g,_,_,p=B.stroke(t,{point(200),point(210)},0,1)
assert(w>0 and p>0 and g==0)
local c=E.empty()
local total=E.empty()
for i=1,1000 do
	local q=L.cut(c,gain,w,g,p,noGold)
	for k in pairs(q) do total[k]+=q[k] end
end
assert(total.Paint>0 and total.Wood>0 and total.Graphite==0)
local old=1000*(42*gain+.35*(w+p+2*g))
local avg=expected(total)
assert(math.abs(avg/old-1)<.01)
print(string.format("1,000 identical painted-stock first passes: old=%d  expected sales=%.2f",math.floor(old),avg))
print("PASS: completion, sale totals, material mix and expected sale parity")
