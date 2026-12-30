--!strict
-- All quantities are integer shaving units. A single unit occupies one bag slot.
-- Effects include level zero. Costs are indexed by the level being purchased.
local B = {}
-- Represented workload. Geometry and the two ends of the pencil stay fixed.
B.stageMeters = 50
B.testMode = false
B.testMeters = 5
B.meters = if B.testMode then B.testMeters else B.stageMeters
assert(B.meters > 0, "Stage length must be positive")
B.count = math.clamp(math.ceil(B.meters / 5), 1, 10)
B.sectionStart = 1.8
B.sectionSize = 6
B.studs = B.sectionSize * B.count
B.coreRadius = 1.4
B.collapse = 0.80
B.cutDepth = .28 * (B.count * 5 / B.meters)
B.brushRadius = 2.20 -- studs, in uncut surface coordinates
B.brushUpgrade = .22
B.paintThickness = .15
B.startingCoins = 0
B.startingLevels = { Blade = 0, Width = 0, Speed = 0, Bag = 0, Scoop = 0 }

B.goldChance = 0.02 -- one bonus shaving instead of one ordinary unit per lucky stroke
B.prices = { Wood = 1, Paint = 2, Graphite = 4, Gold = 90 }
B.pickupOrder = { "Gold", "Graphite", "Paint", "Wood" }

B.order = { "Blade", "Width", "Speed", "Bag", "Scoop" }
B.upgrades = {
	Blade = { effects = { 4, 5, 6, 7 }, costs = { 780, 2950, 6800 } },
	Width = { effects = { 3, 4, 5, 6 }, costs = { 810, 3150, 6950 } },
	Speed = { effects = { 265, 230, 200, 175 }, costs = { 730, 2750, 5650 } },
	Bag = { effects = { 576, 960, 1536, 2304 }, costs = { 700, 2350, 4800 } },
	Scoop = { effects = { 144, 288, 576, 1152 }, costs = { 650, 2000, 3950 } },
}
B.minTravel = .006 -- ray chord length (about 4 pixels at 1080p)
B.maxTravel = 3.8
B.maxSamples = 24

function B.effect(state: { levels: { [string]: number } }, key: string): number
	return B.upgrades[key].effects[state.levels[key] + 1]
end

function B.cooldown(state: { levels: { [string]: number } }): number
	return B.effect(state,"Speed") / 1000
end

return B
