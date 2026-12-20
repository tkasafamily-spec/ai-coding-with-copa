-- Falling stars: landing rings, catching, Meteor Showers, Wishing Stars
-- and the tutorial stars for new players.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)

local CarryService = require(script.Parent.CarryService)
local DataService = require(script.Parent.DataService)
local Economy = require(script.Parent.Economy)
local Notify = require(script.Parent.Notify)
local StarlingVisual = require(script.Parent.StarlingVisual)

local StarService = {}

local KIND_COLORS = {
	normal = Color3.fromRGB(255, 245, 200),
	shower = Color3.fromRGB(120, 190, 255),
	wish = Color3.fromRGB(255, 200, 60),
	tutorial = Color3.fromRGB(150, 255, 170),
}

local rng = Random.new()
local starsFolder
local groundStars = {} -- [Model or Part] = { options, landedAt }
local groundCount = 0
local showerUntil = 0
local tutorialState = {} -- [Player] = "waitingFirst" | "waitingRare"

local function rootOf(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function groundY(x, z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude = { starsFolder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(exclude, player.Character)
		end
	end
	params.FilterDescendantsInstances = exclude
	local result = Workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -400, 0), params)
	return if result then result.Position.Y else 0
end

local function randomFieldPoint()
	local angle = rng:NextNumber() * math.pi * 2
	local minR, maxR = Config.Stars.FieldMinRadius, Config.Stars.FieldMaxRadius
	-- sqrt keeps stars evenly spread over the ring's area
	local radius = math.sqrt(rng:NextNumber() * (maxR ^ 2 - minR ^ 2) + minR ^ 2)
	local x, z = math.cos(angle) * radius, math.sin(angle) * radius
	return Vector3.new(x, groundY(x, z), z)
end

local function pointNear(position, minDistance, maxDistance)
	local angle = rng:NextNumber() * math.pi * 2
	local distance = rng:NextNumber(minDistance, maxDistance)
	local x = position.X + math.cos(angle) * distance
	local z = position.Z + math.sin(angle) * distance
	return Vector3.new(x, groundY(x, z), z)
end

local function makeStarPart(color, size)
	local star = Instance.new("Part")
	star.Name = "FallingStar"
	star.Shape = Enum.PartType.Ball
	star.Size = Vector3.new(size, size, size)
	star.Material = Enum.Material.Neon
	star.Color = color
	star.Anchored = true
	star.CanCollide = false
	star.CanQuery = false
	star.CanTouch = false

	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 14
	light.Brightness = 2
	light.Parent = star

	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, size / 2, 0)
	a0.Parent = star
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -size / 2, 0)
	a1.Parent = star
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.6
	trail.Color = ColorSequence.new(color)
	trail.LightEmission = 1
	trail.Transparency = NumberSequence.new(0, 1)
	trail.Parent = star

	return star
end

local function makeRing(position, color)
	local ring = Instance.new("Part")
	ring.Name = "LandingRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.2, 9, 9)
	ring.CFrame = CFrame.new(position + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Material = Enum.Material.Neon
	ring.Color = color
	ring.Transparency = 0.35
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Parent = starsFolder
	TweenService:Create(
		ring,
		TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Transparency = 0.75 }
	):Play()
	return ring
end

local function addLabel(part, text, color)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(180, 50)
	gui.StudsOffset = Vector3.new(0, 4, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 200
	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.fromScale(1, 1)
	textLabel.BackgroundTransparency = 1
	textLabel.Font = Enum.Font.FredokaOne
	textLabel.TextScaled = true
	textLabel.TextColor3 = color
	textLabel.TextStrokeTransparency = 0
	textLabel.Text = text
	textLabel.Parent = gui
	gui.Parent = part
end

local function land(object, options)
	groundStars[object] = { options = options, landedAt = os.clock() }
	groundCount += 1
end

local function removeGroundStar(object)
	if groundStars[object] then
		groundStars[object] = nil
		groundCount -= 1
	end
	object:Destroy()
end

--[[
	Drops a star from the sky.
	options:
	  kind: "normal" | "shower" | "wish" | "tutorial"
	  luck: extra luck multiplier (Meteor Shower)
	  minRarity: guaranteed minimum rarity index
	  reservedFor: Player who gets first dibs for Config.Stars.ReservedSeconds
	  label: floating text
]]
function StarService.dropStar(position, options)
	options = options or {}
	local kind = options.kind or "normal"
	local color = KIND_COLORS[kind] or KIND_COLORS.normal
	local ring = makeRing(position, color)

	local size = if kind == "normal" then 2.5 else 3.5
	local star = makeStarPart(color, size)
	local target = position + Vector3.new(0, size / 2 + 0.2, 0)
	star.Position = target + Vector3.new(rng:NextNumber(-40, 40), Config.Stars.FallHeight, rng:NextNumber(-40, 40))
	star.Parent = starsFolder
	if options.label then
		addLabel(ring, options.label, color)
	end

	local tween = TweenService:Create(star, TweenInfo.new(Config.Stars.WarnTime, Enum.EasingStyle.Linear), { Position = target })
	tween:Play()
	tween.Completed:Connect(function()
		ring:Destroy()
		if not star.Parent then
			return
		end
		if options.label then
			addLabel(star, options.label, color)
		end
		land(star, options)
	end)
end

-- A star dropped by a tackled carrier: lands instantly and keeps its Starling.
local function dropCarried(position, starling)
	local model = StarlingVisual.make(starling, true)
	local _, size = model:GetBoundingBox()
	local y = groundY(position.X, position.Z)
	model:PivotTo(CFrame.new(position.X, y + size.Y / 2 + 0.2, position.Z))
	model.Parent = starsFolder
	land(model, { kind = "dropped", starling = starling })
end

local function catchRadius(player, data)
	local radius = Config.Stars.BaseCatchRadius + data.upgrades.Radius * Config.Stars.CatchRadiusPerLevel
	if Economy.hasPass(player, "StarMagnet") then
		radius *= Config.Stars.MagnetMultiplier
	end
	return radius
end

local function tryCatch(object, info, player, data)
	local options = info.options
	local starling = options.starling
	if not starling then
		local luck = Economy.luck(player, data, options.luck)
		starling = Util.rollStarling(rng, { luck = luck, minRarity = options.minRarity })
	end
	if not CarryService.pickUp(player, "star", starling) then
		return false
	end
	removeGroundStar(object)

	local rarity = Config.Rarities[starling.rarity]
	Notify.effect(player, "Catch", { title = Util.starlingTitle(starling), rarity = rarity.name, index = starling.rarity })
	Notify.player(player, "Caught a " .. rarity.name .. " " .. Util.starlingTitle(starling) .. "! Bring it home!", rarity.color)
	if starling.rarity >= Config.AnnounceFromRarity or starling.mutation == "Void" then
		Notify.allExcept(player, player.DisplayName .. " caught a " .. rarity.name .. " " .. Util.starlingTitle(starling) .. "!", rarity.color)
	end
	return true
end

local function catchLoop()
	local now = os.clock()
	for object, info in groundStars do
		if not object.Parent then
			groundStars[object] = nil
			groundCount -= 1
			continue
		end
		if now - info.landedAt > Config.Stars.GroundLifetime then
			removeGroundStar(object)
			continue
		end
		local position = object:GetPivot().Position
		local reserved = info.options.reservedFor
		if reserved and (not reserved.Parent or now - info.landedAt > Config.Stars.ReservedSeconds) then
			reserved = nil
		end

		for _, player in Players:GetPlayers() do
			if reserved and player ~= reserved then
				continue
			end
			local data = DataService.get(player)
			local root = rootOf(player)
			if data and root and not CarryService.isCarrying(player) then
				local flat = Vector3.new(root.Position.X - position.X, 0, root.Position.Z - position.Z)
				if flat.Magnitude <= catchRadius(player, data) and math.abs(root.Position.Y - position.Y) < 12 then
					if tryCatch(object, info, player, data) then
						break
					end
				end
			end
		end
	end
end

function StarService.startShower(byName)
	local now = os.time()
	showerUntil = math.max(showerUntil, now) + Config.Shower.Duration
	Workspace:SetAttribute("ShowerUntil", showerUntil)
	Notify.effect(nil, "Shower", { by = byName, untilTime = showerUntil })
	if byName then
		Notify.all("☄️ " .. byName .. " summoned a METEOR SHOWER! Luck x" .. Config.Shower.Luck .. "!", Notify.GOLD)
	else
		Notify.all("☄️ METEOR SHOWER! Luck x" .. Config.Shower.Luck .. " for " .. Config.Shower.Duration .. "s!", Notify.GOLD)
	end
end

local function nextWishTime(now)
	local every = Config.WishingStar.Every
	return (now // every + 1) * every
end

function StarService.onPlayerReady(player, data)
	if data.tutorialDone then
		return
	end
	tutorialState[player] = "waitingFirst"
	task.delay(Config.Tutorial.FirstStarDelay, function()
		local root = rootOf(player)
		if not root or not player.Parent then
			return
		end
		StarService.dropStar(pointNear(root.Position, 8, 12), {
			kind = "tutorial",
			reservedFor = player,
			label = "CATCH IT!",
		})
		Notify.player(player, "A star is falling right next to you — run under it!", Notify.GOLD)
	end)
end

-- Called after any delivery; moves the tutorial along.
function StarService.onDelivered(player)
	local data = DataService.get(player)
	local state = tutorialState[player]
	if not data or not state then
		return
	end
	if state == "waitingFirst" then
		tutorialState[player] = "waitingRare"
		Notify.player(player, "Nice! Your Starling earns Stardust every second. Spend it in the Shop!", Notify.GOLD)
		task.delay(Config.Tutorial.RareStarDelay, function()
			local root = rootOf(player)
			if not root or not player.Parent or tutorialState[player] ~= "waitingRare" then
				return
			end
			StarService.dropStar(pointNear(root.Position, 10, 16), {
				kind = "wish",
				minRarity = 3,
				reservedFor = player,
				label = "RARE STAR!",
			})
			Notify.player(player, "✨ A guaranteed RARE star is falling near you! ✨", Notify.GOLD)
		end)
	elseif state == "waitingRare" then
		tutorialState[player] = nil
		data.tutorialDone = true
		Notify.player(player, "Tip: 3 of the same Starling can be FUSED into a better one!", Notify.INFO)
	end
end

function StarService.onLeave(player)
	tutorialState[player] = nil
end

function StarService.start()
	starsFolder = Instance.new("Folder")
	starsFolder.Name = "Stars"
	starsFolder.Parent = Workspace

	CarryService.onDropStar = dropCarried

	local nextShower = os.time() + Config.Shower.Every
	local nextWish = nextWishTime(os.time())
	Workspace:SetAttribute("NextShowerAt", nextShower)
	Workspace:SetAttribute("NextWishAt", nextWish)

	-- Spawning
	task.spawn(function()
		while true do
			local now = os.time()
			local showering = now < showerUntil
			local players = #Players:GetPlayers()
			local interval = if showering
				then Config.Shower.SpawnInterval
				else math.max(Config.Stars.MinSpawnInterval, Config.Stars.SpawnInterval - 0.2 * players)
			task.wait(interval)

			if players > 0 and (showering or groundCount < Config.Stars.MaxGroundStars) then
				if showering then
					StarService.dropStar(randomFieldPoint(), { kind = "shower", luck = Config.Shower.Luck })
				else
					StarService.dropStar(randomFieldPoint(), { kind = "normal" })
				end
			end

			if now >= nextShower then
				nextShower = now + Config.Shower.Every
				Workspace:SetAttribute("NextShowerAt", nextShower)
				StarService.startShower(nil)
			end

			if now >= nextWish then
				nextWish = nextWishTime(now)
				Workspace:SetAttribute("NextWishAt", nextWish)
				Notify.all("🌟 WISHING STARS are falling for everyone! Guaranteed Rare or better!", Notify.GOLD)
				for _, player in Players:GetPlayers() do
					local root = rootOf(player)
					if root then
						StarService.dropStar(pointNear(root.Position, 8, 14), {
							kind = "wish",
							minRarity = Config.WishingStar.MinRarity,
							reservedFor = player,
							label = "YOUR WISH",
						})
					end
				end
			end
		end
	end)

	-- Catching
	task.spawn(function()
		while true do
			task.wait(0.15)
			catchLoop()
		end
	end)
end

return StarService
