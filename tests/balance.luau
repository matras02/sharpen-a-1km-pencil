-- Run from project root with .\tests\balance.ps1 or luau tests/balance.luau
-- Synthetic timing only. These tests use no Roblox objects or debug commands.
local B = require("../src/shared/Balance")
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
local function choose(g, k, side)
	local sec = g.sections[k]
	local origin = V((sec.x0 + sec.x1)/2, 4.9, side * (if k == 1 then 7.5 else 10))
	local options = {}
	for _, id in sec.ids do
		local n = g.nodes[id]
		if n.r <= n.floor + .00001 or n.pos.Z*side < -.05 then continue end
		local margin = math.min(1, n.pos.X - sec.x0, sec.x1 - n.pos.X)
		local score = (n.r - n.floor) * (.1 + margin) * (1 + .1*side*n.dir.Z)
		table.insert(options, { n = n, score = score })
	end
	table.sort(options, function(a, b)
		if a.score == b.score then return a.n.id < b.n.id end
		return a.score > b.score
	end)
	for _, item in options do
		local dir = vector.normalize(item.n.pos + V(0, 5.2, 0) - origin)
		local hit = G.hit(g, origin, dir)
		if hit and hit.kind == "cut" and hit.section == k and hit.id == item.n.id then
			return hit
		end
	end
end

-- Seconds per action are modelling assumptions. Only the cooldown, swipe
-- length, tool effects, prices and transactions come from the game code.
local timing = {
	aim = .4, drag = .75, approach = 3, extraPickup = 1, toSeller = 4,
	sell = 1, returnTrip = 5, purchase = 7, turn = 1.5, walkSpeed = 15,
}

local function simulate(plan, seed, pace, trace, swapEvery)
	local g, s = G.new(B), L.new()
	local piles, strokes = {}, {}
	local seconds, pickups, sales, bought, spent = 0, 0, 0, 0, 0
	local side, switches, run = 1, 0, 0
	local first, affordable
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

	for k, sec in g.sections do
		local start = s.strokes
		local firstFace = true
		if k > 1 then seconds += B.sectionSize/timing.walkSpeed end
		while sec.pct < 100 do
			-- Normally work one face until halfway to the collapse threshold.
			-- Compare with a player who walks around the pencil more often.
			if (swapEvery and run >= swapEvery) or (not swapEvery and firstFace and sec.pct >= 50*B.collapse) then
				switchSide(sec)
				firstFace = false
			end
			local hit = choose(g, k, side)
			if not hit then
				switchSide(sec)
				firstFace = false
				hit = assert(choose(g, k, side), "No accessible surface in section "..k)
			end
			local drag = timing.drag * B.effect(s, "Speed") / B.upgrades.Speed.effects[1]
			seconds += math.max((timing.aim + drag) * pace, B.cooldown(s))
			local blade, width = B.effect(s, "Blade"), B.effect(s, "Width")
			local result = assert(G.cut(g, hit.id, blade, width))
			assert(result.amount >= 1 and result.amount <= blade * width)
			assert(result.material == hit.material and result.section == k)
			if result.collapse then
				assert(result.collapse.percent >= B.collapse and result.percent == 100)
			else
				assert(result.percent < B.collapse * 100)
			end
			local previous = s.progress
			local drops = L.cut(s, if seed then math.random() else 1, result)
			assert(s.progress > previous and count(drops) == result.amount)
			assert(drops[hit.material] + drops.Gold == result.amount)
			if hit.material == "Graphite" then assert(drops.Graphite == result.amount) end
			-- Match Work.pilePoint without loading the engine's camera types.
			local pos = V(math.max(2, hit.point.X), .38, if side < 0 then -8 else 8.5)
			Piles.add(piles, s.strokes, pos, drops, 14)
			run += 1
			if not s.done then collect(false) end
			local floor = 0
			for _, p in piles do floor += count(p.counts) end
			assert(#piles <= 14 and s.removed == floor + s.sold + s.used)
			assert(s.collected == s.sold + s.used)
		end
		strokes[k] = s.strokes - start
		assert(s.sections[k] == 100 and s.finished == k)
	end
	assert(s.done and s.progress == 1)
	if not seed then assert(s.gold == 0) end
	if trace then print("  Strokes by section: " .. table.concat(strokes, ", ")) end
	return {
		seconds = seconds, first = first, affordable = affordable, strokes = s.strokes, gold = s.gold,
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
show("Cutting, no gold", simulate(plans.cutting, nil, 1))
show("Carrying, no gold", simulate(plans.carrying, nil, 1))
for _, seed in { 1, 7, 17, 42 } do
	show("Balanced, seed "..seed, simulate(plans.balanced, seed, 1))
end
show("Seed 42, -25% time", simulate(plans.balanced, 42, .75))
show("Seed 42, +25% time", simulate(plans.balanced, 42, 1.25))
show("Swap every 32, no gold", simulate(plans.balanced, nil, 1, false, 32))
print("PASS: visible contacts, section completion, material conservation, purchases and proceeds")
