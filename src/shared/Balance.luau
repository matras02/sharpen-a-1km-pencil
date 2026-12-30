--!strict
-- All quantities are integer shaving units. A single unit occupies one bag slot.
-- Effects include level zero. Costs are indexed by the level being purchased.
local B = {}
B.studs = 60
B.meters = 16.8
B.total = 40320
B.startingCoins = 0
B.startingLevels = { Blade = 0, Width = 0, Speed = 0, Bag = 0, Scoop = 0 }

-- A pass crosses the painted face, exposed cedar and the graphite seam.
-- Keep the physical sequence here, independent of the order used by a scoop.
B.layers = {
	{ material = "Paint", units = 72 },
	{ material = "Wood", units = 252 },
	{ material = "Graphite", units = 36 },
}
B.slice = 0
for _, layer in B.layers do
	B.slice += layer.units
end
B.goldChance = 0.02 -- one bonus shaving instead of one ordinary unit per lucky stroke
B.prices = { Wood = 1, Paint = 2, Graphite = 4, Gold = 90 }
B.pickupOrder = { "Gold", "Graphite", "Paint", "Wood" }

B.order = { "Blade", "Width", "Speed", "Bag", "Scoop" }
B.upgrades = {
	Blade = { effects = { 4, 5, 6, 7 }, costs = { 780, 2950, 6800 } },
	Width = { effects = { 3, 4, 5, 6 }, costs = { 810, 3150, 6950 } },
	Speed = { effects = { 96, 82, 70, 60 }, costs = { 730, 2750, 5650 } },
	Bag = { effects = { 576, 960, 1536, 2304 }, costs = { 700, 2350, 4800 } },
	Scoop = { effects = { 144, 288, 576, 1152 }, costs = { 650, 2000, 3950 } },
}
B.strokeIntervals = { 0.38, 0.32, 0.27, 0.23 }

function B.effect(state: { levels: { [string]: number } }, key: string): number
	return B.upgrades[key].effects[state.levels[key] + 1]
end

function B.cooldown(state: { levels: { [string]: number } }): number
	return B.strokeIntervals[state.levels.Speed + 1]
end

-- Interleave the three components within a pass. At either seam the tool catches more of that layer.
B.stride = 107
B.seamFraction = 0.55
function B.material(index: number, contact: string?): string
	local offset = ((index - 1)*B.stride) % B.slice
	if (contact=="Paint" or contact=="Graphite") and (index*47)%100 < 100*B.seamFraction then
		return contact
	end
	for _, layer in B.layers do
		if offset < layer.units then
			return layer.material
		end
		offset -= layer.units
	end
	error("Invalid material cycle")
end

return B

