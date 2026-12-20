-- Shared helpers: odds, rolls, income math and number formatting.
-- Used by both the server (to roll) and the client (to show the same odds).

local Config = require(script.Parent.Config)

local Util = {}

local function findByName(list, name)
	for i, item in list do
		if item.name == name then
			return item, i
		end
	end
	return nil, nil
end
Util.findByName = findByName

local function weightedPick(list, weightOf, rng)
	local total = 0
	for i, item in list do
		total += weightOf(item, i)
	end
	local roll = rng:NextNumber() * total
	for i, item in list do
		roll -= weightOf(item, i)
		if roll <= 0 then
			return item, i
		end
	end
	return list[#list], #list
end

-- Weight of a rarity after luck and an optional minimum rarity.
function Util.rarityWeight(index, luck, minRarity)
	if minRarity and index < minRarity then
		return 0
	end
	local weight = Config.Rarities[index].weight
	if index >= Config.LuckAffectsFromRarity then
		weight *= luck
	end
	return weight
end

-- Returns { {name, chance (0..1), color}, ... } for display.
function Util.rarityOdds(luck, minRarity)
	local total = 0
	for i in Config.Rarities do
		total += Util.rarityWeight(i, luck, minRarity)
	end
	local odds = {}
	for i, rarity in Config.Rarities do
		table.insert(odds, {
			name = rarity.name,
			chance = Util.rarityWeight(i, luck, minRarity) / total,
			color = rarity.color,
		})
	end
	return odds
end

function Util.simpleOdds(list)
	local total = 0
	for _, item in list do
		total += item.weight
	end
	local odds = {}
	for _, item in list do
		table.insert(odds, { name = item.name, chance = item.weight / total, mult = item.mult })
	end
	return odds
end

-- Rolls a new Starling (without an id). Options:
--   luck: number (1 = normal)
--   minRarity: lowest allowed rarity index
--   rarity: force an exact rarity index
--   species / mutation / size: force exact values
function Util.rollStarling(rng, options)
	options = options or {}
	local luck = options.luck or 1

	local rarityIndex = options.rarity
	if not rarityIndex then
		local _, index = weightedPick(Config.Rarities, function(_, i)
			return Util.rarityWeight(i, luck, options.minRarity)
		end, rng)
		rarityIndex = index
	end

	local speciesList = Config.Species[Config.Rarities[rarityIndex].name]
	local species = options.species or speciesList[rng:NextInteger(1, #speciesList)]

	local mutation = options.mutation
	if not mutation then
		mutation = weightedPick(Config.Mutations, function(item)
			return item.weight
		end, rng).name
	end

	local size = options.size
	if not size then
		size = weightedPick(Config.Sizes, function(item)
			return item.weight
		end, rng).name
	end

	return {
		species = species,
		rarity = rarityIndex,
		mutation = mutation,
		size = size,
	}
end

function Util.starlingIncome(starling)
	local rarity = Config.Rarities[starling.rarity]
	local mutation = findByName(Config.Mutations, starling.mutation)
	local size = findByName(Config.Sizes, starling.size)
	return rarity.income * (mutation and mutation.mult or 1) * (size and size.mult or 1)
end

function Util.starlingTitle(starling)
	local parts = {}
	if starling.size ~= "Normal" then
		table.insert(parts, starling.size)
	end
	if starling.mutation ~= "None" then
		table.insert(parts, starling.mutation)
	end
	table.insert(parts, starling.species)
	return table.concat(parts, " ")
end

function Util.upgradeCost(name, level)
	local upgrade = Config.Upgrades[name]
	return math.floor(upgrade.baseCost * upgrade.growth ^ level)
end

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }
function Util.format(n)
	n = math.floor(n or 0)
	if n < 1000 then
		return tostring(n)
	end
	local index = 1
	local value = n
	while value >= 1000 and index < #SUFFIXES do
		value /= 1000
		index += 1
	end
	local text = if value >= 100 then string.format("%d", value) else string.format("%.1f", value)
	text = text:gsub("%.0$", "")
	return text .. SUFFIXES[index]
end

function Util.formatTime(seconds)
	seconds = math.max(0, math.floor(seconds))
	local h = seconds // 3600
	local m = (seconds % 3600) // 60
	local s = seconds % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end
	return string.format("%d:%02d", m, s)
end

function Util.percent(chance)
	local p = chance * 100
	if p >= 10 then
		return string.format("%.1f%%", p)
	elseif p >= 0.1 then
		return string.format("%.2f%%", p)
	end
	return string.format("%.3f%%", p)
end

return Util
