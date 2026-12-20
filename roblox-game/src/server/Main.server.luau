-- Starts every system and connects players to them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local Util = require(Shared.Util)

local Server = script.Parent
local MapBuilder = require(Server.MapBuilder)
local DataService = require(Server.DataService)
local Economy = require(Server.Economy)
local BaseService = require(Server.BaseService)
local CarryService = require(Server.CarryService)
local StarService = require(Server.StarService)
local StealService = require(Server.StealService)
local ShopService = require(Server.ShopService)
local RewardService = require(Server.RewardService)
local Notify = require(Server.Notify)

local map = MapBuilder.ensure()
BaseService.init(map)
CarryService.start()
StarService.start()
StealService.start()
ShopService.start()
DataService.startAutosave(120)
DataService.saveAllOnShutdown()

---------------------------------------------------------------------------
-- Snapshot sent to the client whenever a player's data changes
---------------------------------------------------------------------------

local function buildSnapshot(player, data)
	local placedIds = {}
	for _, starling in Economy.placed(player, data) do
		placedIds[starling.id] = true
	end
	local passes = {}
	for key in Config.Passes do
		passes[key] = Economy.hasPass(player, key)
	end
	local _, constellationLuck = Economy.constellationBonus(data)
	return {
		starlings = data.starlings,
		placedIds = placedIds,
		lockedIds = Economy.lockedIds,
		pedestals = Economy.pedestalCount(player, data),
		maxOwned = Economy.maxOwned(player, data),
		upgrades = data.upgrades,
		discovered = data.discovered,
		constellations = data.constellations,
		starterBought = data.starterBought,
		streakDay = data.streakDay,
		passes = passes,
		luckUntil = data.luckUntil,
		stardustBoostUntil = data.stardustBoostUntil,
		constellationLuck = constellationLuck,
		saving = DataService.isSaving(player),
	}
end

Economy.onChanged(function(player, data)
	BaseService.render(player, data)
	if player.Parent then
		Remotes.Snapshot:FireClient(player, buildSnapshot(player, data))
	end
end)

CarryService.onDelivered = function(player)
	StarService.onDelivered(player)
end

---------------------------------------------------------------------------
-- Players
---------------------------------------------------------------------------

local function makeLeaderstats(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local stardust = Instance.new("StringValue")
	stardust.Name = "Stardust"
	stardust.Value = "0"
	stardust.Parent = stats
	local income = Instance.new("StringValue")
	income.Name = "Per Sec"
	income.Value = "0"
	income.Parent = stats
	stats.Parent = player
end

local function onCharacterAdded(player, character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end
	task.wait() -- let the default spawn finish before moving
	if BaseService.getBase(player) then
		character:PivotTo(BaseService.spawnCFrame(player))
	end
	CarryService.onCharacter(player, character)
end

local function onPlayerAdded(player)
	makeLeaderstats(player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)

	local base = BaseService.assign(player)
	if not base then
		player:Kick("This server is full — please join another one!")
		return
	end

	local data = DataService.load(player)
	if not data then
		return -- left while loading
	end

	ShopService.onPlayerReady(player)
	if not player.Parent then
		return
	end
	StealService.onPlayerReady(player, data)
	Economy.refresh(player)
	RewardService.onPlayerReady(player, data)
	Economy.refresh(player)

	if player.Character then
		BaseService.teleportHome(player)
		CarryService.applySpeed(player)
	end
	StarService.onPlayerReady(player, data)

	if not DataService.isSaving(player) then
		Notify.player(
			player,
			"⚠️ Saving is OFF. In Studio: Game Settings > Security > Enable Studio Access to API Services.",
			Notify.BAD
		)
	end
end

local function onPlayerRemoving(player)
	CarryService.onLeave(player)
	StarService.onLeave(player)
	Economy.cleanup(player)
	BaseService.release(player)
	DataService.release(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

---------------------------------------------------------------------------
-- Income tick (every second)
---------------------------------------------------------------------------

task.spawn(function()
	while true do
		task.wait(1)
		for player, data in DataService.profiles do
			if player.Parent then
				local income = Economy.incomePerSecond(player, data)
				Economy.addStardust(player, data, income)
				data.playSeconds += 1
				player:SetAttribute("Income", income)
				player:SetAttribute("Luck", Economy.luck(player, data))
				local stats = player:FindFirstChild("leaderstats")
				if stats then
					stats.Stardust.Value = Util.format(data.stardust)
					stats["Per Sec"].Value = Util.format(income)
				end
			end
		end
	end
end)

---------------------------------------------------------------------------
-- Client actions
---------------------------------------------------------------------------

local lastAction = {}

Remotes.Action.OnServerEvent:Connect(function(player, action, arg)
	if type(action) ~= "string" then
		return
	end
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < 0.15 then
		return
	end
	lastAction[player] = now

	local data = DataService.get(player)
	if not data then
		return
	end

	if action == "Tackle" then
		CarryService.tackle(player)
	elseif action == "Shield" then
		StealService.activateShield(player)
	elseif action == "BuyUpgrade" and type(arg) == "string" then
		ShopService.buyUpgrade(player, arg)
	elseif action == "BuyProduct" and type(arg) == "string" then
		ShopService.promptProduct(player, arg)
	elseif action == "BuyPass" and type(arg) == "string" then
		ShopService.promptPass(player, arg)
	elseif action == "Fuse" and type(arg) == "table" then
		Economy.fuse(player, data, arg.species, arg.rarity)
	elseif action == "Home" then
		if CarryService.isCarrying(player) then
			Notify.player(player, "You can't teleport while carrying something!", Notify.BAD)
		else
			BaseService.teleportHome(player)
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastAction[player] = nil
end)
