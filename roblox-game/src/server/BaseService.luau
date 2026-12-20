-- Gives each player a base, shows their Starlings on its pedestals,
-- shows the shield, and teleports players home when they spawn.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local Economy = require(script.Parent.Economy)
local StarlingVisual = require(script.Parent.StarlingVisual)

local BaseService = {}

local map
local bases = {} -- array of base Models
local baseOf = {} -- [Player] = Model

local function setSign(base, text, color)
	local sign = base:FindFirstChild("Sign")
	local gui = sign and sign:FindFirstChild("Label")
	local textLabel = gui and gui:FindFirstChild("Text")
	if textLabel then
		textLabel.Text = text
		textLabel.TextColor3 = color or Color3.new(1, 1, 1)
	end
end

local function sortedPedestals(base)
	local list = base.Pedestals:GetChildren()
	table.sort(list, function(a, b)
		return (tonumber(a.Name:sub(2)) or 0) < (tonumber(b.Name:sub(2)) or 0)
	end)
	return list
end

local function getPrompt(pedestal)
	local prompt = pedestal:FindFirstChild("StealPrompt")
	if not prompt then
		prompt = Instance.new("ProximityPrompt")
		prompt.Name = "StealPrompt"
		prompt.ActionText = "Steal"
		prompt.ObjectText = "Starling"
		prompt.HoldDuration = 1.2
		prompt.MaxActivationDistance = 9
		prompt.RequiresLineOfSight = false
		prompt.Enabled = false
		prompt:SetAttribute("StealPrompt", true)
		prompt.Parent = pedestal
	end
	return prompt
end

function BaseService.init(mapFolder)
	map = mapFolder
	bases = map.Bases:GetChildren()
	table.sort(bases, function(a, b)
		return a.Name < b.Name
	end)
	for _, base in bases do
		for _, pedestal in sortedPedestals(base) do
			getPrompt(pedestal)
		end
	end
end

function BaseService.getBase(player)
	return baseOf[player]
end

function BaseService.ownerOf(base)
	local userId = base:GetAttribute("OwnerId")
	return userId and Players:GetPlayerByUserId(userId)
end

function BaseService.assign(player)
	for _, base in bases do
		if not base:GetAttribute("OwnerId") then
			base:SetAttribute("OwnerId", player.UserId)
			baseOf[player] = base
			setSign(base, player.DisplayName .. "'s Base", Color3.fromRGB(255, 240, 180))
			return base
		end
	end
	return nil
end

function BaseService.release(player)
	local base = baseOf[player]
	if not base then
		return
	end
	baseOf[player] = nil
	base:SetAttribute("OwnerId", nil)
	base:SetAttribute("ShieldUntil", nil)
	BaseService.setShieldVisible(base, false)
	setSign(base, "Empty Base")
	for _, pedestal in sortedPedestals(base) do
		local old = pedestal:FindFirstChild("Starling")
		if old then
			old:Destroy()
		end
		local prompt = getPrompt(pedestal)
		prompt.Enabled = false
		pedestal.Transparency = 0
		pedestal.Material = Enum.Material.SmoothPlastic
		pedestal.Color = Color3.fromRGB(45, 45, 70)
	end
end

function BaseService.isInside(base, position)
	local floor = base:FindFirstChild("Floor")
	if not floor then
		return false
	end
	local localPos = floor.CFrame:PointToObjectSpace(position)
	return math.abs(localPos.X) <= floor.Size.X / 2 + 1
		and math.abs(localPos.Z) <= floor.Size.Z / 2 + 1
		and localPos.Y > -5
		and localPos.Y < 40
end

function BaseService.spawnCFrame(player)
	local base = baseOf[player]
	local spawnPart = base and base:FindFirstChild("Spawn")
	if spawnPart then
		return spawnPart.CFrame + Vector3.new(0, 3, 0)
	end
	return CFrame.new(0, 15, 0)
end

function BaseService.teleportHome(player)
	local character = player.Character
	if character and character.PrimaryPart then
		character:PivotTo(BaseService.spawnCFrame(player))
	end
end

function BaseService.setShieldVisible(base, visible)
	local dome = base:FindFirstChild("ShieldDome")
	if dome then
		dome.Transparency = if visible then 0.55 else 1
	end
end

-- Redraws all pedestals of a player's base from their data.
function BaseService.render(player, data)
	local base = baseOf[player]
	if not base then
		return
	end
	local placed = Economy.placed(player, data)
	local unlocked = Economy.pedestalCount(player, data)

	for i, pedestal in sortedPedestals(base) do
		local starling = placed[i]
		local old = pedestal:FindFirstChild("Starling")
		local prompt = getPrompt(pedestal)

		-- Skip rebuilding when nothing changed on this pedestal.
		local currentId = old and old:GetAttribute("StarlingId")
		if not (starling and currentId == starling.id) then
			if old then
				old:Destroy()
			end
			if starling then
				local model = StarlingVisual.make(starling, true)
				model:SetAttribute("StarlingId", starling.id)
				local _, size = model:GetBoundingBox()
				model:PivotTo(CFrame.new(pedestal.Position + Vector3.new(0, pedestal.Size.Y / 2 + size.Y / 2 + 0.3, 0)))
				model.Parent = pedestal
			end
		end

		if i <= unlocked then
			pedestal.Transparency = 0
			pedestal.Material = if starling then Enum.Material.Neon else Enum.Material.SmoothPlastic
			pedestal.Color = if starling
				then Config.Rarities[starling.rarity].color:Lerp(Color3.new(0, 0, 0), 0.55)
				else Color3.fromRGB(45, 45, 70)
		else
			pedestal.Transparency = 0.75
			pedestal.Material = Enum.Material.SmoothPlastic
			pedestal.Color = Color3.fromRGB(30, 30, 40)
		end

		if starling then
			prompt.ObjectText = starling.species
			prompt:SetAttribute("StarlingId", starling.id)
			prompt:SetAttribute("OwnerId", player.UserId)
			prompt.Enabled = true
		else
			prompt:SetAttribute("StarlingId", nil)
			prompt.Enabled = false
		end
	end
end

return BaseService
