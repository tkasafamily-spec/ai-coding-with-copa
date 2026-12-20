-- Owned Starlings, income, luck, fusing and constellations.
-- Other systems call Economy.refresh(player) after changing a player's data;
-- that recalculates income, updates the base and sends the client a snapshot.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)

local DataService = require(script.Parent.DataService)
local Notify = require(script.Parent.Notify)

local Economy = {}

Economy.rng = Random.new()
Economy.lockedIds = {} -- [starlingId] = true while it is being carried by a thief
Economy.baseIncome = {} -- [Player] = income/s before multipliers (cached)
Economy.serverLuckUntil = 0

local changedCallbacks = {}

function Economy.onChanged(callback)
	table.insert(changedCallbacks, callback)
end

function Economy.newId()
	return HttpService:GenerateGUID(false)
end

function Economy.hasPass(player, key)
	return player:GetAttribute("Pass_" .. key) == true
end

function Economy.pedestalCount(player, data)
	local count = Config.StartPedestals + data.upgrades.Pedestals
	if Economy.hasPass(player, "ExtraPedestals") then
		count += Config.ExtraPedestalsPass
	end
	return count
end

function Economy.maxOwned(player, data)
	return Config.MaxOwned + Economy.pedestalCount(player, data)
end

local function byIncome(a, b)
	local ia, ib = Util.starlingIncome(a), Util.starlingIncome(b)
	if ia ~= ib then
		return ia > ib
	end
	return a.id < b.id
end

-- The Starlings currently earning on pedestals: the best ones, automatically.
function Economy.placed(player, data)
	local list = {}
	for _, starling in data.starlings do
		if not Economy.lockedIds[starling.id] then
			table.insert(list, starling)
		end
	end
	table.sort(list, byIncome)
	local count = Economy.pedestalCount(player, data)
	local placed = {}
	for i = 1, math.min(count, #list) do
		placed[i] = list[i]
	end
	return placed
end

function Economy.constellationBonus(data)
	local stardust, luck = 0, 0
	for _, constellation in Config.Constellations do
		if data.constellations[constellation.name] then
			stardust += constellation.stardustBonus
			luck += constellation.luckBonus
		end
	end
	return stardust, luck
end

function Economy.stardustMultiplier(player, data)
	local bonus = Economy.constellationBonus(data)
	local mult = 1 + bonus
	if Economy.hasPass(player, "VIP") then
		mult *= 1.1
	end
	if Economy.hasPass(player, "DoubleStardust") then
		mult *= 2
	end
	if data.stardustBoostUntil > os.time() then
		mult *= 2
	end
	return mult
end

-- extra: extra multiplier from the event (e.g. Meteor Shower).
function Economy.luck(_player, data, extra)
	local _, constellationLuck = Economy.constellationBonus(data)
	local luck = 1 + constellationLuck
	if data.luckUntil > os.time() then
		luck *= 2
	end
	if Economy.serverLuckUntil > os.time() then
		luck *= 2
	end
	return luck * (extra or 1)
end

function Economy.incomePerSecond(player, data)
	return (Economy.baseIncome[player] or 0) * Economy.stardustMultiplier(player, data)
end

function Economy.addStardust(player, data, amount)
	data.stardust += amount
	data.totalEarned += amount
	player:SetAttribute("Stardust", data.stardust)
end

function Economy.findStarling(data, id)
	for i, starling in data.starlings do
		if starling.id == id then
			return starling, i
		end
	end
	return nil, nil
end

function Economy.removeStarling(data, id)
	local _, index = Economy.findStarling(data, id)
	if index then
		return table.remove(data.starlings, index)
	end
	return nil
end

local function checkConstellations(player, data)
	for _, constellation in Config.Constellations do
		if not data.constellations[constellation.name] then
			local complete = true
			for _, species in constellation.species do
				if not data.discovered[species] then
					complete = false
					break
				end
			end
			if complete then
				data.constellations[constellation.name] = true
				Notify.effect(player, "Constellation", constellation.name)
				Notify.all(player.DisplayName .. " completed the " .. constellation.name .. " constellation! 🌌", Notify.GOLD)
			end
		end
	end
end

-- Gives a Starling to a player. Returns "added" or "sold" (storage full).
-- Does NOT call refresh; callers do that once they're done.
function Economy.giveStarling(player, data, starling)
	starling.id = starling.id or Economy.newId()
	data.discovered[starling.species] = true
	checkConstellations(player, data)

	if #data.starlings >= Economy.maxOwned(player, data) then
		local value = Util.starlingIncome(starling) * Config.OverflowSellSeconds
		Economy.addStardust(player, data, value)
		Notify.player(player, "Storage full! Sold " .. starling.species .. " for " .. Util.format(value) .. " Stardust", Notify.BAD)
		return "sold"
	end
	table.insert(data.starlings, starling)
	return "added"
end

-- Fuse Config.FuseCount Starlings of the same species and rarity into one of the next rarity.
function Economy.fuse(player, data, species, rarity)
	if type(species) ~= "string" or type(rarity) ~= "number" then
		return
	end
	if rarity >= #Config.Rarities then
		Notify.player(player, "Mythics can't be fused any higher!", Notify.BAD)
		return
	end

	local matches = {}
	for _, starling in data.starlings do
		if starling.species == species and starling.rarity == rarity and not Economy.lockedIds[starling.id] then
			table.insert(matches, starling)
		end
	end
	if #matches < Config.FuseCount then
		Notify.player(player, "You need " .. Config.FuseCount .. " of the same Starling to fuse.", Notify.BAD)
		return
	end

	-- Use the weakest copies; keep the best mutation among them.
	table.sort(matches, function(a, b)
		return byIncome(b, a)
	end)
	local bestMutation = "None"
	local bestMult = 1
	for i = 1, Config.FuseCount do
		local mutation = Util.findByName(Config.Mutations, matches[i].mutation)
		if mutation and mutation.mult > bestMult then
			bestMult = mutation.mult
			bestMutation = mutation.name
		end
		Economy.removeStarling(data, matches[i].id)
	end

	local result = Util.rollStarling(Economy.rng, { rarity = rarity + 1, mutation = bestMutation, size = "Normal" })
	Economy.giveStarling(player, data, result)
	local rarityInfo = Config.Rarities[result.rarity]
	Notify.effect(player, "Fuse", { title = Util.starlingTitle(result), rarity = rarityInfo.name })
	Notify.player(player, "Fused into a " .. rarityInfo.name .. " " .. Util.starlingTitle(result) .. "!", rarityInfo.color)
	Economy.refresh(player)
end

-- Recalculates income and tells every listener (base visuals, client snapshot).
function Economy.refresh(player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local total = 0
	for _, starling in Economy.placed(player, data) do
		total += Util.starlingIncome(starling)
	end
	Economy.baseIncome[player] = total
	player:SetAttribute("Stardust", data.stardust)
	player:SetAttribute("Income", Economy.incomePerSecond(player, data))
	for _, callback in changedCallbacks do
		task.spawn(callback, player, data)
	end
end

function Economy.setServerLuck(untilTime)
	Economy.serverLuckUntil = untilTime
	Workspace:SetAttribute("ServerLuckUntil", untilTime)
end

function Economy.cleanup(player)
	Economy.baseIncome[player] = nil
end

-- Re-sends snapshots to everyone (e.g. after server luck changes).
function Economy.refreshAll()
	for _, player in Players:GetPlayers() do
		Economy.refresh(player)
	end
end

return Economy
