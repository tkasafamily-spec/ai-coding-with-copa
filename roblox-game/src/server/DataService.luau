-- Loads and saves each player's progress with DataStoreService.
-- In Studio, saving only works after: Game Settings > Security >
-- "Enable Studio Access to API Services". Without it the game still runs,
-- it just doesn't save (players are told).

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local STORE_NAME = "CatchAStar_v1"
local MAX_RECEIPTS = 50

local DataService = {}
DataService.profiles = {} -- [Player] = data table
DataService.savingDisabled = {} -- [Player] = true when the load failed (never overwrite real data)

local store
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[DataService] DataStore unavailable:", result)
	end
end

local function defaultData()
	return {
		version = 1,
		stardust = 0,
		totalEarned = 0,
		starlings = {}, -- array of { id, species, rarity, mutation, size }
		upgrades = { Speed = 0, Radius = 0, Pedestals = 0, Shield = 0 },
		discovered = {}, -- [species] = true
		constellations = {}, -- [name] = true
		playSeconds = 0,
		lastOnline = 0,
		streakDay = 0,
		lastDailyClaim = 0,
		starterBought = false,
		tutorialDone = false,
		luckUntil = 0, -- os.time() when the personal luck boost ends
		stardustBoostUntil = 0,
		receipts = {},
	}
end

local function reconcile(data)
	local defaults = defaultData()
	for key, value in defaults do
		if data[key] == nil then
			data[key] = value
		end
	end
	for key, value in defaults.upgrades do
		if data.upgrades[key] == nil then
			data.upgrades[key] = value
		end
	end
	return data
end

local function keyFor(player)
	return "player_" .. player.UserId
end

-- Yields. Returns the data table, or nil if the player left during loading.
function DataService.load(player)
	local data
	if store then
		local attempts = if RunService:IsStudio() then 1 else 3
		for attempt = 1, attempts do
			local ok, result = pcall(function()
				return store:GetAsync(keyFor(player))
			end)
			if ok then
				data = result or defaultData()
				break
			end
			warn(string.format("[DataService] Load failed for %s (try %d): %s", player.Name, attempt, tostring(result)))
			if attempt < attempts then
				task.wait(2)
			end
		end
	end

	if not data then
		DataService.savingDisabled[player] = true
		data = defaultData()
	end
	reconcile(data)

	if not player.Parent then
		return nil
	end
	DataService.profiles[player] = data
	return data
end

function DataService.get(player)
	return DataService.profiles[player]
end

function DataService.isSaving(player)
	return store ~= nil and not DataService.savingDisabled[player]
end

-- Yields. Returns true on success.
function DataService.save(player)
	local data = DataService.profiles[player]
	if not data or not DataService.isSaving(player) then
		return false
	end
	while #data.receipts > MAX_RECEIPTS do
		table.remove(data.receipts, 1)
	end
	local ok, err = pcall(function()
		store:UpdateAsync(keyFor(player), function()
			return data
		end)
	end)
	if not ok then
		warn("[DataService] Save failed for", player.Name, err)
	end
	return ok
end

-- Call when the player leaves (after other systems have cleaned up).
function DataService.release(player)
	local data = DataService.profiles[player]
	if data then
		data.lastOnline = os.time()
		DataService.save(player)
	end
	DataService.profiles[player] = nil
	DataService.savingDisabled[player] = nil
end

function DataService.startAutosave(interval)
	task.spawn(function()
		while true do
			task.wait(interval)
			for player, data in DataService.profiles do
				data.lastOnline = os.time()
				task.spawn(DataService.save, player)
			end
		end
	end)
end

function DataService.saveAllOnShutdown()
	game:BindToClose(function()
		if RunService:IsStudio() and not store then
			return
		end
		local pending = 0
		for player, data in DataService.profiles do
			pending += 1
			data.lastOnline = os.time()
			task.spawn(function()
				DataService.save(player)
				pending -= 1
			end)
		end
		local started = os.clock()
		while pending > 0 and os.clock() - started < 25 do
			task.wait(0.1)
		end
	end)
end

return DataService
