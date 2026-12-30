-- Server-only, synchronous transactions. The caller validates reach, stroke
-- direction, pile ownership and station access before calling these functions.
-- Inject Balance so the exact same transactions can run in headless tests.
return function(B)
	local L = {}

	local function empty()
		return { Wood = 0, Paint = 0, Graphite = 0, Gold = 0 }
	end

	function L.new()
		return {
			removed = 0, strokes = 0, gold = 0,
			coins = B.startingCoins, earned = 0, sold = 0,
			inventory = empty(), used = 0, collected = 0,
			levels = table.clone(B.startingLevels),
		}
	end

	function L.cut(state, rng, contact)
		local cuts = empty()
		local amount = math.min(B.total - state.removed, B.effect(state, "Blade") * B.effect(state, "Width"))
		if amount <= 0 or state.done then
			return cuts
		end

		-- Account for strokes that straddle a material seam or end partway.
		for i = 1, amount do
			local key = B.material(state.removed + i, contact)
			if i == 1 and rng < B.goldChance then
				key = "Gold"
			end
			cuts[key] += 1
		end
		state.removed += amount
		state.strokes += 1
		state.gold += cuts.Gold
		return cuts
	end

	function L.collect(state, pile)
		if state.done or pile == state.inventory then
			return 0
		end
		local limit = math.min(B.effect(state, "Bag") - state.used, B.effect(state, "Scoop"))
		local taken = 0
		-- Pick the rarest fragments first. The rest always stay in the same pile.
		for _, key in B.pickupOrder do
			if taken >= limit then
				break
			end
			local amount = math.min(pile[key] or 0, limit - taken)
			if amount > 0 then
				pile[key] -= amount
				state.inventory[key] += amount
				taken += amount
			end
		end
		state.collected += taken
		state.used += taken
		return taken
	end

	function L.sell(state)
		if state.done or state.used <= 0 then
			return 0
		end
		local payment = 0
		for key, amount in state.inventory do
			payment += amount * B.prices[key]
		end
		state.inventory = empty()
		state.sold += state.used
		state.used = 0
		state.coins += payment
		state.earned += payment
		return payment
	end

	function L.buy(state, key, expectedCurrentLevel)
		-- A stale or repeated request cannot buy a second level.
		if state.done or type(key) ~= "string" or not B.upgrades[key] then
			return "invalid"
		end
		local level = state.levels[key]
		if level ~= expectedCurrentLevel then
			return "invalid"
		end
		local price = B.upgrades[key].costs[level + 1]
		if not price then
			return "max"
		end
		if state.coins < price then
			return "poor"
		end
		state.coins -= price
		state.levels[key] = level + 1
		return "bought"
	end

	return L
end

