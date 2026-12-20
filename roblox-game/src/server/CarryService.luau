-- Carrying stars and stolen Starlings home, tackling carriers, and walk speed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)

local BaseService = require(script.Parent.BaseService)
local DataService = require(script.Parent.DataService)
local Economy = require(script.Parent.Economy)
local Notify = require(script.Parent.Notify)
local StarlingVisual = require(script.Parent.StarlingVisual)

local CarryService = {}

-- [Player] = { kind = "star" | "stolen", starling, victim, visual, highlight, startedAt }
local carrying = {}
local lastTackle = {}

-- Set by StarService: called with (position, starling) when a carried star is dropped.
CarryService.onDropStar = nil :: ((Vector3, any) -> ())?
-- Set by Main: called with (player) after a successful delivery.
CarryService.onDelivered = nil :: ((Player, any) -> ())?

local function rootOf(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function humanoidOf(player)
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

function CarryService.isCarrying(player)
	return carrying[player] ~= nil
end

function CarryService.applySpeed(player)
	local humanoid = humanoidOf(player)
	local data = DataService.get(player)
	if not humanoid or not data then
		return
	end
	local speed = Config.BaseWalkSpeed + data.upgrades.Speed * Config.SpeedPerLevel
	if carrying[player] then
		speed *= Config.Carry.SpeedMultiplier
	end
	humanoid.WalkSpeed = speed
end

function CarryService.pickUp(player, kind, starling, victim)
	local root = rootOf(player)
	if not root or carrying[player] then
		return false
	end

	local visual = StarlingVisual.make(starling, false)
	StarlingVisual.weldTo(visual, root, CFrame.new(0, 4.5, 0))
	visual.Parent = player.Character

	local highlight = Instance.new("Highlight")
	highlight.FillColor = if kind == "stolen" then Color3.fromRGB(255, 60, 60) else Config.Rarities[starling.rarity].color
	highlight.FillTransparency = 0.6
	highlight.OutlineColor = Color3.new(1, 1, 1)
	highlight.Parent = player.Character

	carrying[player] = {
		kind = kind,
		starling = starling,
		victim = victim,
		visual = visual,
		highlight = highlight,
		startedAt = os.clock(),
	}
	player:SetAttribute("Carrying", kind)
	CarryService.applySpeed(player)
	return true
end

-- Removes the carried thing without giving it to anyone. Returns the carry state.
local function clear(player)
	local state = carrying[player]
	if not state then
		return nil
	end
	carrying[player] = nil
	if state.visual then
		state.visual:Destroy()
	end
	if state.highlight then
		state.highlight:Destroy()
	end
	player:SetAttribute("Carrying", nil)
	CarryService.applySpeed(player)
	return state
end

local function returnStolen(state, reasonText)
	Economy.lockedIds[state.starling.id] = nil
	if state.victim and state.victim.Parent then
		Economy.refresh(state.victim)
		if reasonText then
			Notify.player(state.victim, reasonText, Notify.GOOD)
		end
	end
end

-- Drops whatever the player carries. Stars land on the ground; stolen Starlings go home.
function CarryService.drop(player, reason)
	local root = rootOf(player)
	local position = root and root.Position
	local state = clear(player)
	if not state then
		return
	end
	if state.kind == "star" then
		if position and CarryService.onDropStar then
			CarryService.onDropStar(position - Vector3.new(0, 2, 0), state.starling)
		end
	else
		returnStolen(state, "Your " .. state.starling.species .. " came back home! (" .. (reason or "dropped") .. ")")
	end
end

local function deliver(player, state)
	clear(player)
	local data = DataService.get(player)
	if not data then
		if state.kind == "stolen" then
			returnStolen(state)
		end
		return
	end

	local starling = state.starling
	local rarity = Config.Rarities[starling.rarity]

	if state.kind == "stolen" then
		local victim = state.victim
		local victimData = victim and victim.Parent and DataService.get(victim)
		Economy.lockedIds[starling.id] = nil
		if not victimData or not Economy.removeStarling(victimData, starling.id) then
			Notify.player(player, "The Starling slipped away...", Notify.BAD)
			return
		end
		Economy.refresh(victim)
		Notify.player(victim, player.DisplayName .. " stole your " .. Util.starlingTitle(starling) .. "!", Notify.BAD)
		Economy.giveStarling(player, data, starling)
		Notify.player(player, "Stole a " .. rarity.name .. " " .. Util.starlingTitle(starling) .. "! 😈", rarity.color)
	else
		Economy.giveStarling(player, data, starling)
		Notify.player(player, "+ " .. Util.starlingTitle(starling) .. " (" .. Util.format(Util.starlingIncome(starling)) .. "/s)", rarity.color)
	end
	Economy.refresh(player)
	if CarryService.onDelivered then
		CarryService.onDelivered(player, starling)
	end
end

function CarryService.tackle(player)
	local now = os.clock()
	if carrying[player] or (lastTackle[player] and now - lastTackle[player] < Config.Carry.TackleCooldown) then
		return
	end
	local root = rootOf(player)
	if not root then
		return
	end

	local target, best = nil, Config.Carry.TackleRange
	for other in carrying do
		local otherRoot = rootOf(other)
		if other ~= player and otherRoot then
			local distance = (otherRoot.Position - root.Position).Magnitude
			if distance <= best then
				target, best = other, distance
			end
		end
	end
	lastTackle[player] = now
	if not target then
		return
	end

	local state = carrying[target]
	CarryService.drop(target, "tagged by " .. player.DisplayName)
	Notify.player(target, player.DisplayName .. " tackled you!", Notify.BAD)
	if state and state.kind == "stolen" then
		Notify.player(player, "You stopped the thief! 🛡️", Notify.GOOD)
	else
		Notify.player(player, "Tackle! The star dropped — grab it!", Notify.GOOD)
	end
end

function CarryService.onCharacter(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	CarryService.applySpeed(player)
	humanoid.Died:Connect(function()
		CarryService.drop(player, "thief fell")
	end)
end

function CarryService.onLeave(player)
	if carrying[player] then
		CarryService.drop(player, "thief left")
	end
	-- Thieves carrying this player's Starlings lose them (the Starling stays with its owner).
	for thief, state in carrying do
		if state.victim == player then
			clear(thief)
			Economy.lockedIds[state.starling.id] = nil
			Notify.player(thief, "The owner left — the Starling vanished!", Notify.BAD)
		end
	end
	lastTackle[player] = nil
end

function CarryService.start()
	task.spawn(function()
		while true do
			task.wait(0.2)
			for player, state in carrying do
				local root = rootOf(player)
				local base = BaseService.getBase(player)
				if not player.Parent or not root then
					CarryService.drop(player, "dropped")
				elseif state.kind == "stolen" and os.clock() - state.startedAt > Config.Carry.StealTimeout then
					CarryService.drop(player, "too slow")
					Notify.player(player, "Too slow! The Starling flew back home.", Notify.BAD)
				elseif base and BaseService.isInside(base, root.Position) then
					deliver(player, state)
				end
			end
		end
	end)
end

-- Used by StealService to see which Players are holding someone's Starling.
function CarryService.stateOf(player)
	return carrying[player]
end

function CarryService.allCarriers()
	local list = {}
	for player in carrying do
		if player.Parent then
			table.insert(list, player)
		end
	end
	return list
end

Players.PlayerRemoving:Connect(function(player)
	lastTackle[player] = nil
end)

return CarryService
