-- Run from project root with .\tests\balance.ps1 or luau tests/balance.luau
-- Synthetic timing only. These tests use no Roblox objects or debug commands.
local B = require("../src/shared/Balance")
local mode,radius,depth,upgrade = ...
if mode=="--calibrate" then
    B=table.clone(B)
    B.brushRadius,B.cutDepth,B.brushUpgrade = assert(tonumber(radius)),assert(tonumber(depth)),tonumber(upgrade) or B.brushUpgrade
    print(string.format("Isolated calibration only: radius %.3f step %.3f width upgrade %.3f", B.brushRadius,B.cutDepth,B.brushUpgrade))
end
local G = require("../src/shared/Surface")
local L = require("../src/server/Ledger")(B)
local Piles = require("../src/server/Piles")

local function count(pile)
	local sum = 0
	for key, amount in pile do
		assert(B.prices[key] > 0 and amount >= 0 and amount % 1 == 0)
		sum += amount
	end
	return sum
end

local function value(pile)
	local sum = 0
	for key, amount in pile do
		sum += amount * B.prices[key]
	end
	return sum
end

local function checkLedger()
	local s = L.new()
	local fresh = L.new()
	assert(s.levels ~= fresh.levels and s.inventory ~= fresh.inventory and s.sections ~= fresh.sections)
	assert(L.buy(s, "Blade", 0) == "poor" and L.sell(s) == 0)
	assert(L.buy(s, "Coins", 0) == "invalid" and L.buy(s, {}, 0) == "invalid")
	assert(L.buy(s, "Bag", 1) == "invalid")
	assert(L.buy(s, "Width", nil) == "invalid")

	-- L.cut accepts a committed surface change once, even for replayed requests.
	local contact = { section = 1, percent = 5, material = "Graphite", amount = 12 }
	local black = L.cut(s, 0, contact)
	assert(count(black) == 12 and black.Graphite == 12 and s.gold == 0)
	assert(count(L.cut(s, 0, contact)) == 0 and s.strokes == 1)
	contact.percent = 4
	assert(count(L.cut(s, 0, contact)) == 0 and s.sections[1] == 5)
	contact.percent, contact.material = 10, "Paint"
	local lucky = L.cut(s, 0, contact)
	assert(lucky.Gold == 1 and lucky.Paint == 11 and count(lucky) == 12 and s.gold == 1)
	assert(s.removed == 24 and s.strokes == 2 and not s.done)
	for k = B.count, 1, -1 do
		local drop = L.cut(s, 1, { section = k, percent = 100, material = "Wood", amount = 3 })
		assert(drop.Wood == 3 and s.finished == B.count-k+1 and s.done == (k == 1))
	end
	assert(s.progress == 1 and count(L.cut(s, 0, contact)) == 0)
	assert(fresh.sections[1] == 0 and fresh.removed == 0 and fresh.progress == 0 and not fresh.done)
	s = L.new()
	local pile = { Wood = 100, Paint = 5, Graphite = 4, Gold = 1 }
	local expected = value(pile)
	assert(L.collect(s, pile) == 110 and count(pile) == 0)
	assert(L.collect(s, pile) == 0 and s.used == 110 and count(s.inventory) == 110)
	assert(L.sell(s) == expected and L.sell(s) == 0 and s.earned == expected)
	assert(s.sold == 110 and s.used == 0 and count(s.inventory) == 0)
	assert(s.coins == B.startingCoins + expected)

	-- A partial scoop must leave all overflow collectible after a sale.
	local capacity = B.effect(s, "Bag")
	pile.Wood = capacity + 1
	assert(L.collect(s, pile) == B.effect(s, "Scoop"))
	while s.used < capacity do
		assert(L.collect(s, pile) > 0)
	end
	assert(s.used == capacity and L.collect(s, pile) == 0 and pile.Wood == 1)
	assert(L.sell(s) == capacity * B.prices.Wood)
	assert(L.collect(s, pile) == 1 and pile.Wood == 0)
	assert(s.collected == s.used + s.sold)

	-- Isolated purchase tests with exact funds, then stale and max-level requests.
	for _, key in B.order do
		local upgrade = B.upgrades[key]
		assert(#upgrade.effects == #upgrade.costs + 1)
		for i, price in upgrade.costs do
			local old = B.effect(s, key)
			local cooldown = B.cooldown(s)
			s.coins = price - 1
			assert(L.buy(s, key, i - 1) == "poor" and s.coins == price - 1)
			s.coins += 1
			assert(L.buy(s, key, i - 1) == "bought" and s.coins == 0)
			s.coins = price * 10
			assert(L.buy(s, key, i - 1) == "invalid" and s.coins == price * 10)
			assert(s.levels[key] == i)
			if key == "Speed" then
				assert(B.effect(s, key) < old and B.cooldown(s) < cooldown)
			else
				assert(B.effect(s, key) > old)
			end
		end
		assert(L.buy(s, key, s.levels[key]) == "max")
	end
	pile.Wood = B.effect(s, "Bag")
	assert(L.collect(s, pile) == B.effect(s, "Scoop"))
	s.done = true
	assert(count(L.cut(s, 0, contact)) == 0 and L.sell(s) == 0 and L.collect(s, pile) == 0)
	assert(L.buy(s, "Blade", s.levels.Blade) == "invalid")
	assert(fresh.levels.Bag == B.startingLevels.Bag and fresh.used == 0)
end

local plans = {
	balanced = {
		"Blade", "Bag", "Width", "Speed", "Scoop",
		"Width", "Blade", "Bag", "Speed", "Scoop",
		"Blade", "Width", "Speed", "Bag", "Scoop",
	},
	cutting = {
		"Width", "Blade", "Speed", "Bag", "Blade",
		"Width", "Scoop", "Speed", "Bag", "Width",
		"Blade", "Speed", "Scoop", "Bag", "Scoop",
	},
	carrying = {
		"Bag", "Scoop", "Width", "Blade", "Speed",
		"Bag", "Scoop", "Blade", "Width", "Speed",
		"Bag", "Blade", "Scoop", "Width", "Speed",
	},
}

local function stamp(seconds)
	if not seconds then return "--:--" end
	seconds = math.round(seconds)
	return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end

-- Pick a substantial, exposed part of the current face. Each candidate must
-- actually be reachable by a ray from eye height on this side of the pencil.
local V = vector.create
local function chooseAt(g, k, side, blade, width, dx, z, y)
	local sec = g.sections[k]
	local origin = V((sec.x0 + sec.x1)/2+dx, y, side*z)
	local options = {}
	for _, id in sec.ids do
		local n = g.nodes[id]
		if n.r <= n.floor + .00001 or n.pos.Z*side < -.05 then continue end
		local margin = math.min(1, n.pos.X - sec.x0, sec.x1 - n.pos.X)
		local score = (n.r - n.floor) * (.4 + .6*margin) * (1 + .1*side*n.dir.Z)
		table.insert(options, { n = n, score = score })
	end
	table.sort(options, function(a, b)
		if a.score == b.score then return a.n.id < b.n.id end
		return a.score > b.score
	end)
	for _, item in options do
		local dir = vector.normalize(item.n.pos + V(0, 5.2, 0) - origin)
		local hit = G.hit(g, origin, dir, blade, width, false)
		if hit and hit.kind == "cut" and hit.section == k and hit.id == item.n.id then
			hit.eye,hit.dir=origin,dir
			return hit
		end
	end
end

-- Baseline standing sightline; if obstructed, move along the aisle/farther from
-- the pencil. No overhead or under-table origin; secondary positions cost time.
local function choose(g,k,side,blade,width)
	local baseZ=if k==1 then 7.5 else 10
	for _,eye in {{0,baseZ,4.9},{-2.6,10.5,4.9},{2.6,10.5,4.9},{0,12,4.9},{-2.8,7.65,4.9},{2.8,7.65,4.9}} do
		local hit=chooseAt(g,k,side,blade,width,eye[1],eye[2],eye[3])
		if hit then return hit,eye[1],eye[2] end
	end
end

-- Seconds per action are modelling assumptions. Only the cooldown,
-- tool effects, prices and transactions come from the game code.
local timing = {
	aim = .23, drag = .25, approach = 3, extraPickup = 1, toSeller = 4,
	sell = 1, returnTrip = 5, purchase = 7, turn = 1.5, walkSpeed = 15,
}

local function simulate(plan, seed, pace, trace, swapEvery)
	local g, s = G.new(B), L.new()
	local piles, strokes = {}, {}
	local seconds, pickups, sales, bought, spent = 0, 0, 0, 0, 0
	local gestureSeconds=0
	local side, switches, run = 1, 0, 0
	local first, affordable
	local thresholds={}
	local waits=0
	if seed then math.randomseed(seed) end

	local function sell()
		seconds += timing.toSeller + timing.sell
		local expected = value(s.inventory)
		assert(L.sell(s) == expected and expected > 0)
		sales += 1
		if not affordable then
			for _, key in B.order do
				if B.upgrades[key].costs[1] <= s.coins then affordable = seconds end
			end
		end
		local key = plan[bought + 1]
		if key then
			local level = s.levels[key]
			local price = B.upgrades[key].costs[level + 1]
			if s.coins >= price then
				assert(L.buy(s, key, level) == "bought")
				bought += 1
				spent += price
				seconds += timing.purchase
				first = first or seconds
				if trace then
					print(string.format("  %s  %5.1f%%  %-6s %d   paid %4d   balance %4d",
						stamp(seconds), s.progress * 100, key, level + 1, price, s.coins))
				end
			end
		end
		assert(s.coins == B.startingCoins + s.earned - spent)
		seconds += timing.returnTrip
	end

	-- Gather before leaving a side or when the loose stock here fills the bag.
	local function collect(leaving)
		local capacity = B.effect(s, "Bag")
		local loose = 0
		for _, pile in piles do
			if pile.pos.Z*side > 0 then loose += count(pile.counts) end
		end
		if not leaving and loose + s.used < capacity then return end
		local presses = 0
		while loose > 0 and s.used < capacity do
			local largest, size = nil, 0
			for _, p in piles do
				local n = count(p.counts)
				if p.pos.Z*side > 0 and n > size then largest, size = p, n end
			end
			local n = Piles.take(piles, largest.id, L, s)
			assert(n > 0 and n <= B.effect(s, "Scoop") and s.used <= capacity)
			assert(count(s.inventory) == s.used)
			loose -= n
			presses += 1
			seconds += if presses == 1 then timing.approach else timing.extraPickup
		end
		pickups += presses
		if s.used == capacity then sell() end
	end

	local function switchSide(sec)
		collect(true)
		-- Approximate a U-shaped walk around the nearer end, including clearance.
		local x = (sec.x0 + sec.x1)/2
		local distance = 2*(math.min(x, 96-x) + 2) + 20
		seconds += distance/timing.walkSpeed + timing.turn
		side, switches, run = -side, switches + 1, 0
	end

	-- A wide basin may span a section boundary. If neither side has a legal
	-- cut here, work another section and return on a later pass. Account for
	-- every walk, turn, deposit and upgrade; no cuts at hidden vertices.
	local lastX,lastDX,lastZ=0,0,10
	while not s.done do
		local progressAtStart=s.progress
		for k, sec in ipairs(g.sections) do
			if sec.pct>=100 then continue end
			local x=(sec.x0+sec.x1)/2
			seconds+=math.abs(x-lastX)/timing.walkSpeed
			lastX=x; lastDX,lastZ=0,if k==1 then 7.5 else 10
			local firstFace=sec.pct<50*B.collapse
			while sec.pct < 100 do
				if (swapEvery and run>=swapEvery) or (not swapEvery and firstFace and sec.pct>=50*B.collapse) then
					switchSide(sec); firstFace=false
				end
				local blade,width=B.effect(s,"Blade"),B.effect(s,"Width")
				local hit,dx,z=choose(g,k,side,blade,width)
				if not hit then
					switchSide(sec); firstFace=false
					-- A deposit on the way round can buy a different blade width.
					blade,width=B.effect(s,"Blade"),B.effect(s,"Width")
					hit,dx,z=choose(g,k,side,blade,width)
					if not hit then waits+=1; break end
				end
				seconds+=math.sqrt((dx-lastDX)^2+(z-lastZ)^2)/timing.walkSpeed
				lastDX,lastZ=dx,z
				local drag=timing.drag*B.effect(s,"Speed")/B.upgrades.Speed.effects[1]
				assert(.75*(timing.aim+drag)>=B.cooldown(s),"pace sensitivity crossed the real cooldown")
				local gesture=math.max((timing.aim+drag)*pace,B.cooldown(s))
				gestureSeconds+=gesture; seconds+=gesture
				local before=s.progress
				-- A short pass across 1.6 studs, ending on the verified target.
				local dir=hit.dir
				local start=vector.normalize(hit.point-hit.eye+V(if hit.point.X>x then -1.6 else 1.6,0,0))
				local result=assert(G.sweep(g,hit.eye,{start,dir},blade,width),"authorised visible stroke did not cut")
				assert(result.amount>=1 and result.amount<=blade*width)
				assert(result.sections[k])
				assert(result.material~="Graphite" or g.nodes[hit.id].tip,"black shavings from the barrel")
				for index,collapse in pairs(result.collapses or {}) do
					assert(not thresholds[index] and s.sections[index]<100*B.collapse and collapse.percent>=B.collapse and result.sections[index]==100)
					thresholds[index]=collapse.percent
				end
				local drops=L.cut(s,if seed then math.random() else 1,result)
				assert(s.progress>before and count(drops)==result.amount)
				assert(drops.Graphite==result.counts.Graphite)
				for index,pct in pairs(result.sections or {[k]=result.percent}) do
					assert(math.abs(s.sections[index]-g.sections[index].pct)<1e-4 and pct==s.sections[index])
					if pct<100 then
						local touched=g.sections[index]
						local measured=(touched.initial-G.volume(g.nodes,touched.faces))/(touched.initial-touched.floorVolume)
						assert(math.abs(pct*.01-measured)<2e-5 and measured<B.collapse,"volume ledger drift")
					end
				end
				local pos=V(math.max(2,hit.point.X),.38,if side<0 then -8 else 8.5)
				Piles.add(piles,s.strokes,pos,drops,14)
				run+=1; strokes[k]=(strokes[k] or 0)+1
				if not s.done then collect(false) end
				local floor=0
				for _,p in ipairs(piles) do floor+=count(p.counts) end
				assert(#piles<=14 and s.removed==floor+s.sold+s.used)
				assert(s.collected==s.sold+s.used)
			end
		end
		if not s.done and s.progress<=progressAtStart then
            local nums={}
            for i,sc in ipairs(g.sections) do
                local legal,hidden=0,0
                for _,id in ipairs(sc.ids) do
                    local kind=G.check(g,id,7,6)
                    if kind=="cut" then legal+=1 elseif kind=="widen" then hidden+=1 end
                end
                table.insert(nums,string.format("%d:%.2f%% (cut=%d/widen=%d)",i,sc.pct,legal,hidden))
            end
            error("no reachable legal cut on either side: "..table.concat(nums,", ").."; strokes "..s.strokes.." time "..stamp(seconds))
        end
	end
	assert(s.finished==B.count)
	for _,n in ipairs(g.nodes) do
		assert(n.r>=n.floor-1e-5 and (n.section==0 or n.r<=n.floor+.002),"finished stage left an unsupported wooden ridge")
	end
	for k=1,B.count do
		assert(thresholds[k] and s.sections[k]==100,"missing real 80% threshold in section "..k)
		strokes[k]=strokes[k] or 0
	end
	assert(s.done and s.progress == 1)
	if not seed then assert(s.gold == 0) end
	if trace then
		print("  Strokes by section: "..table.concat(strokes,", "))
		local t={}
		for k=1,B.count do t[k]=string.format("%.3f%%",thresholds[k]*100) end
		print("  Volumes at collapse: "..table.concat(t,", ").."; delayed sections: "..waits)
	end
	return {
		seconds = seconds, gestureSeconds=gestureSeconds, first = first, affordable = affordable, strokes = s.strokes, gold = s.gold,
		earned = s.earned, bought = bought, sales = sales, pickups = pickups, switches = switches,
		units = s.removed, left = s.removed - s.sold,
	}
end

local function show(label, result)
	print(string.format("%-22s total %s   affordable %s   buy %s   strokes %d   side changes %d   scoops %d   sales %d   upgrades %d   earned %d   gold %d   units %d   unsold %d",
		label, stamp(result.seconds), stamp(result.affordable), stamp(result.first), result.strokes,
		result.switches, result.pickups, result.sales, result.bought, result.earned, result.gold, result.units, result.left))
end

checkLedger()
print("PASS: ledger transactions, pure contact material, progression, replay, capacity and restart")
print(string.format("Simulated %g m across %d section%s. Balanced purchase timeline without gold:",
	B.meters, B.count, if B.count == 1 then "" else "s"))
local baseline = simulate(plans.balanced, nil, 1, true)
show("Balanced, no gold", baseline)
if mode=="--estimate" or mode=="--calibrate" then return end
if B.meters==50 then assert(baseline.seconds>=1800 and baseline.seconds<=2400,"50 m outside 30-40 minute reference window") end
show("Cutting, no gold", simulate(plans.cutting, nil, 1))
show("Carrying, no gold", simulate(plans.carrying, nil, 1))
for _, seed in { 1, 7, 17, 42 } do
	local r=simulate(plans.balanced,seed,1)
	show("Balanced, seed "..seed,r)
	if seed==42 then
		-- A faster gesture changes neither aiming order, pile transactions nor
		-- simulated RNG; the production cooldown bound is asserted every stroke.
		print("Seed 42, -25% time: "..stamp(r.seconds-r.gestureSeconds*.25))
		print("Seed 42, +25% time: "..stamp(r.seconds+r.gestureSeconds*.25))
		print("Seed 42, one 1.15s failed/re-aim attempt each 10 accepted: "..stamp(r.seconds+r.strokes*.115))
	end
end
show("Swap every 32, no gold", simulate(plans.balanced, nil, 1, false, 32))
print("PASS: visible contacts, section completion, material conservation, purchases and proceeds")
