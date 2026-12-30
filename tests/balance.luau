-- Run from project root with .\tests\balance.ps1 or luau tests/balance.luau
-- Synthetic timing only. These tests use no Roblox objects or debug commands.
local B = require("../src/shared/Balance")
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

-- Supply only the distance operation Piles needs from Vector3 in Studio.
local coords = {
	__sub = function(a, b)
		return { Magnitude = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) }
	end,
}

local function checkPiles()
	local s = L.new()
	local piles, issued, banked = {}, table.clone(s.inventory), table.clone(s.inventory)
	local limit = 14
	local function sell()
		for key, amount in s.inventory do
			banked[key] += amount
		end
		L.sell(s)
	end
	-- Alternate sides across 30 landing spots, forcing repeated compaction.
	for i = 1, 2000 do
		local pos = setmetatable({ x = 4 * (i % 15), z = if i % 2 == 0 then -6 else 6 }, coords)
		local drops = L.cut(s, if i % 50 == 0 then 0 else 1)
		for key, amount in drops do
			issued[key] += amount
		end
		Piles.add(piles, i, pos, drops, limit)
		assert(#piles <= limit)
	end
	assert(#piles == limit)
	while #piles > 0 do
		local id = piles[1].id
		assert(Piles.take(piles, id, L, s) > 0)
		if not piles[1] or piles[1].id ~= id then
			assert(Piles.take(piles, id, L, s) == 0)
		end
		if s.used == B.effect(s, "Bag") then
			sell()
		end
	end
	sell()
	for key, amount in issued do
		assert(amount > 0 and amount == banked[key])
	end
	assert(s.sold == s.removed and s.earned == value(issued))
end

local function checkLedger()
	local s = L.new()
	local fresh = L.new()
	assert(s.levels ~= fresh.levels and s.inventory ~= fresh.inventory)
	assert(L.buy(s, "Blade", 0) == "poor" and L.sell(s) == 0)
	assert(L.buy(s, "Coins", 0) == "invalid" and L.buy(s, {}, 0) == "invalid")
	assert(L.buy(s, "Bag", 1) == "invalid")
	assert(L.buy(s, "Width", nil) == "invalid")

	local mixture = {Wood=0,Paint=0,Graphite=0}
	for i=1,B.slice do
		local mat=B.material(i)
		mixture[mat]+=1
		assert(B.material(i+B.slice)==mat)
	end
	for _,layer in B.layers do assert(mixture[layer.material]==layer.units) end
	s.removed = B.slice - 1
	local seam = L.cut(s, 1)
	assert(count(seam)==12 and seam.Graphite>0 and seam.Paint>0 and seam.Wood>0)
	s.removed = B.total - 1
	local last = L.cut(s, 0)
	assert(count(last) == 1 and last.Gold == 1 and s.removed == B.total)
	assert(count(L.cut(s, 0)) == 0 and s.strokes == 2 and s.gold == 1)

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
	assert(count(L.cut(s, 1)) == B.effect(s, "Blade") * B.effect(s, "Width"))
	pile.Wood = B.effect(s, "Bag")
	assert(L.collect(s, pile) == B.effect(s, "Scoop"))
	s.done = true
	assert(count(L.cut(s, 0)) == 0 and L.sell(s) == 0 and L.collect(s, pile) == 0)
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
	seconds = math.round(seconds)
	return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end

-- Times in seconds. Aim/reset stays fixed, drag varies with required pixels.
-- Collect close to a full load, prioritizing the biggest visible pile.
local timing = {
	aim = 0.4, drag = 0.75, approach = 3, extraPickup = 1,
	toSeller = 4, sell = 1, returnTrip = 5, purchase = 7,
}
local pileCount = 2

local function simulate(plan, seed, pace, trace, contact)
	local s = L.new()
	local seconds, pickups, sales, bought, spent = 0, 0, 0, 0, 0
	local first, affordable, quarter, lastQuarter
	local piles = {}
	for i = 1, pileCount do
		piles[i] = table.clone(s.inventory)
	end
	if seed then
		math.randomseed(seed)
	end
	while s.removed < B.total do
		local dragTime = timing.drag * B.effect(s, "Speed") / B.upgrades.Speed.effects[1]
		seconds += math.max((timing.aim + dragTime) * pace, B.cooldown(s))
		local drops = L.cut(s, if seed then math.random() else 1, contact)
		local pile = piles[(s.strokes - 1) % pileCount + 1]
		assert(count(drops) > 0)
		for key, amount in drops do
			pile[key] += amount
		end
		if not quarter and s.removed >= B.total * 0.25 then
			quarter = seconds
		end
		if not lastQuarter and s.removed >= B.total * 0.75 then
			lastQuarter = seconds
		end
		if s.removed == B.total then
			break -- completion locks transactions as soon as the last shaving falls
		end
		local capacity = B.effect(s, "Bag")
		if s.removed - s.collected < capacity then
			continue
		end
		local presses = 0
		while s.used < capacity do
			local largest = piles[1]
			for _, candidate in piles do
				if count(candidate) > count(largest) then
					largest = candidate
				end
			end
			assert(L.collect(s, largest) > 0)
			assert(count(s.inventory) == s.used and s.used <= capacity)
			presses += 1
		end
		pickups += presses
		seconds += timing.approach + (presses - 1) * timing.extraPickup + timing.toSeller + timing.sell
		local expected = value(s.inventory)
		assert(L.sell(s) == expected and expected > 0)
		sales += 1
		if not affordable then
			for _, key in B.order do
				if B.upgrades[key].costs[1] <= s.coins then
					affordable = seconds
				end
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
						stamp(seconds), s.removed / B.total * 100, key, level + 1, price, s.coins))
				end
			end
		end
		assert(s.coins == B.startingCoins + s.earned - spent)
		seconds += timing.returnTrip
	end
	local floor = 0
	for _, pile in piles do
		floor += count(pile)
	end
	assert(s.removed == B.total and s.removed == floor + s.used + s.sold and s.collected == s.used + s.sold)
	if not seed then
		assert(s.gold == 0)
	end
	return {
		seconds = seconds, first = first, affordable = affordable, strokes = s.strokes, gold = s.gold,
		earned = s.earned, bought = bought, sales = sales, pickups = pickups, early = quarter, late = seconds - lastQuarter,
	}
end

checkLedger()
print("PASS: ledger transactions, material boundaries, conservation, capacity, replay and restart checks")
checkPiles()
print("PASS: 2000 deposits, 14-pile limit, compaction, stale IDs, per-material sales and exact proceeds")
print("Simulated purchase timeline, balanced route without bonus drops")
local baseline = simulate(plans.balanced, nil, 1, true)
local function show(label, result)
	print(string.format("%-22s total %s   affordable %s   buy %s   strokes %d   scoops %d   sales %d   upgrades %d   earned %d   gold %d   Q1 %s   Q4 %s",
		label, stamp(result.seconds), stamp(result.affordable), stamp(result.first), result.strokes, result.pickups,
		result.sales, result.bought, result.earned, result.gold, stamp(result.early), stamp(result.late)))
end
show("Balanced, no gold", baseline)
show("Paint contact, no gold",simulate(plans.balanced,nil,1,false,"Paint"))
show("Graphite, no gold",simulate(plans.balanced,nil,1,false,"Graphite"))
assert(baseline.affordable >= 60 and baseline.first <= 120)
assert(baseline.seconds >= 27 * 60 and baseline.seconds <= 33 * 60)
assert(baseline.bought == #plans.balanced and baseline.late < baseline.early)
show("Cutting, no gold", simulate(plans.cutting, nil, 1))
show("Carrying, no gold", simulate(plans.carrying, nil, 1))
show("Quick swipes, -25%", simulate(plans.balanced, 42, 0.75))
show("Slow swipes, +25%", simulate(plans.balanced, 42, 1.25))
for _, route in { "balanced", "cutting", "carrying" } do
	local seconds, minimum, maximum = 0, math.huge, 0
	for seed = 1, 100 do
		local result = simulate(plans[route], seed, 1)
		seconds += result.seconds
		minimum = math.min(minimum, result.seconds)
		maximum = math.max(maximum, result.seconds)
	end
	print(string.format("%s, 100 seeds with bonus drops   mean %s   min %s   max %s",
		route, stamp(seconds / 100), stamp(minimum), stamp(maximum)))
end
