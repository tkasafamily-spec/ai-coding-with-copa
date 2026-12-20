-- Everything the player sees on screen: Stardust counter, timers, Shop,
-- Starlings (fusing + constellations), Odds, toasts and the Shield/Tackle buttons.

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Remotes = require(Shared.Remotes)

local player = Players.LocalPlayer
local snapshot = nil
local openPanel = nil -- "Shop" | "Starlings" | "Odds" | nil

local FONT = Enum.Font.FredokaOne
local FONT_BODY = Enum.Font.GothamBold
local DARK = Color3.fromRGB(20, 20, 40)
local PANEL = Color3.fromRGB(32, 32, 62)
local ACCENT = Color3.fromRGB(255, 205, 70)
local GREEN = Color3.fromRGB(70, 200, 110)
local GREY = Color3.fromRGB(90, 90, 115)
local ROBUX = Color3.fromRGB(0, 170, 90)

local function now()
	return Workspace:GetServerTimeNow()
end

local function make(className, props, children)
	local instance = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			instance[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	instance.Parent = props.Parent
	return instance
end

local function corner(radius)
	return make("UICorner", { CornerRadius = UDim.new(0, radius or 10) })
end

local function stroke(color, thickness)
	return make("UIStroke", { Color = color or Color3.new(0, 0, 0), Thickness = thickness or 2 })
end

local function text(props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.TextScaled = if props.TextScaled == nil then true else props.TextScaled
	return make("TextLabel", props, { make("UIStroke", { Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }) })
end

local function button(props, onClick)
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.TextScaled = true
	props.AutoButtonColor = true
	local b = make("TextButton", props, { corner(10), stroke(Color3.new(0, 0, 0), 2) })
	b.Activated:Connect(onClick)
	return b
end

---------------------------------------------------------------------------
-- Screen layout
---------------------------------------------------------------------------

local gui = make("ScreenGui", {
	Name = "CatchAStarUI",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})
local uiScale = make("UIScale", { Parent = gui })
local function updateScale()
	local camera = Workspace.CurrentCamera
	local width = camera and camera.ViewportSize.X or 1200
	uiScale.Scale = math.clamp(width / 1300, 0.6, 1)
end
updateScale()
if Workspace.CurrentCamera then
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end

-- HUD (top center)
local hud = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(360, 96),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.25,
	Parent = gui,
}, { corner(14), stroke(ACCENT, 2) })
local stardustLabel = text({ Size = UDim2.new(1, -16, 0, 40), Position = UDim2.fromOffset(8, 4), TextColor3 = ACCENT, Text = "✨ 0", Parent = hud })
local incomeLabel = text({ Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 44), Font = FONT_BODY, Text = "+0/s", Parent = hud })
local statusLabel = text({
	Size = UDim2.new(1, -16, 0, 22),
	Position = UDim2.fromOffset(8, 68),
	Font = FONT_BODY,
	TextColor3 = Color3.fromRGB(180, 200, 255),
	Text = "",
	Parent = hud,
})

-- Event timers (top right)
local timers = make("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 60),
	Size = UDim2.fromOffset(230, 120),
	BackgroundTransparency = 1,
	Parent = gui,
}, { make("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Right }) })
local function timerLabel()
	return text({ Size = UDim2.fromOffset(230, 24), Font = FONT_BODY, TextXAlignment = Enum.TextXAlignment.Right, Text = "", Parent = timers })
end
local showerTimer = timerLabel()
local wishTimer = timerLabel()
local serverLuckTimer = timerLabel()
local protectionTimer = timerLabel()

-- Toasts (below HUD)
local toasts = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 112),
	Size = UDim2.fromOffset(560, 200),
	BackgroundTransparency = 1,
	Parent = gui,
}, { make("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center }) })

local function toast(message, color)
	local label = text({
		Size = UDim2.fromOffset(560, 28),
		Font = FONT_BODY,
		TextColor3 = color or Color3.new(1, 1, 1),
		Text = message,
		Parent = toasts,
	})
	local children = toasts:GetChildren()
	local labels = {}
	for _, child in children do
		if child:IsA("TextLabel") then
			table.insert(labels, child)
		end
	end
	if #labels > 5 then
		labels[1]:Destroy()
	end
	task.delay(4, function()
		if label.Parent then
			TweenService:Create(label, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
			task.wait(0.5)
			label:Destroy()
		end
	end)
end

-- Big banner (center)
local banner = text({
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.32),
	Size = UDim2.fromOffset(700, 80),
	Text = "",
	TextTransparency = 1,
	Parent = gui,
})
local bannerToken = 0
local function showBanner(message, color, duration)
	bannerToken += 1
	local token = bannerToken
	banner.Text = message
	banner.TextColor3 = color or ACCENT
	banner.TextTransparency = 0
	banner.Size = UDim2.fromOffset(500, 56)
	TweenService:Create(banner, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(700, 80) }):Play()
	task.delay(duration or 2.5, function()
		if token == bannerToken then
			TweenService:Create(banner, TweenInfo.new(0.6), { TextTransparency = 1 }):Play()
		end
	end)
end

---------------------------------------------------------------------------
-- Panels
---------------------------------------------------------------------------

local panel = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.55),
	Size = UDim2.fromOffset(560, 470),
	BackgroundColor3 = PANEL,
	Visible = false,
	Parent = gui,
}, { corner(16), stroke(ACCENT, 3) })
local panelTitle = text({ Size = UDim2.new(1, -70, 0, 44), Position = UDim2.fromOffset(16, 8), TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = panel })
local list = make("ScrollingFrame", {
	Position = UDim2.fromOffset(12, 60),
	Size = UDim2.new(1, -24, 1, -72),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = panel,
}, { make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

local renderPanel -- forward declaration

local function closePanel()
	openPanel = nil
	panel.Visible = false
end

button({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 10),
	Size = UDim2.fromOffset(42, 42),
	BackgroundColor3 = Color3.fromRGB(210, 70, 70),
	Text = "X",
	Parent = panel,
}, closePanel)

local order = 0
local function nextOrder()
	order += 1
	return order
end

local function clearList()
	for _, child in list:GetChildren() do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
	order = 0
end

local function header(message)
	text({ Size = UDim2.new(1, -10, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = ACCENT, Text = message, LayoutOrder = nextOrder(), Parent = list })
end

local function note(message, color)
	text({
		Size = UDim2.new(1, -10, 0, 22),
		Font = FONT_BODY,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = color or Color3.fromRGB(200, 200, 230),
		Text = message,
		LayoutOrder = nextOrder(),
		Parent = list,
	})
end

-- A row with a title, a subtitle and an optional button on the right.
local function row(title, subtitle, titleColor, buttonText, buttonColor, onClick)
	local frame = make("Frame", {
		Size = UDim2.new(1, -10, 0, 54),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.2,
		LayoutOrder = nextOrder(),
		Parent = list,
	}, { corner(10) })
	text({ Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -170, 0, 26), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = titleColor or Color3.new(1, 1, 1), Text = title, Parent = frame })
	text({
		Position = UDim2.fromOffset(10, 30),
		Size = UDim2.new(1, -170, 0, 20),
		Font = FONT_BODY,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(190, 190, 220),
		Text = subtitle or "",
		Parent = frame,
	})
	if buttonText then
		button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(145, 40),
			BackgroundColor3 = buttonColor or GREEN,
			Text = buttonText,
			Parent = frame,
		}, onClick or function() end)
	end
	return frame
end

local function act(action, arg)
	Remotes.Action:FireServer(action, arg)
end

local function isRestricted()
	return player:GetAttribute("RandomRestricted") ~= false
end

local function renderShop()
	panelTitle.Text = "🛒 Shop"
	local stardust = player:GetAttribute("Stardust") or 0

	header("Upgrades (Stardust)")
	for _, name in Config.UpgradeOrder do
		local upgrade = Config.Upgrades[name]
		local level = snapshot.upgrades[name] or 0
		if level >= upgrade.max then
			row(upgrade.display .. "  (MAX)", upgrade.desc, nil, "MAX", GREY)
		else
			local cost = Util.upgradeCost(name, level)
			row(
				upgrade.display .. "  Lv " .. level .. "/" .. upgrade.max,
				upgrade.desc,
				nil,
				"✨ " .. Util.format(cost),
				if stardust >= cost then GREEN else GREY,
				function()
					act("BuyUpgrade", name)
				end
			)
		end
	end

	header("Items (Robux)")
	for _, key in Config.ProductOrder do
		local product = Config.Products[key]
		local hidden = (product.random and isRestricted()) or (key == "StarterPack" and snapshot.starterBought)
		if not hidden then
			local subtitle = product.desc .. if product.random then "  (odds: Odds tab)" else ""
			row(product.display, subtitle, if key == "StarterPack" then ACCENT else nil, "R$ " .. product.price, ROBUX, function()
				act("BuyProduct", key)
			end)
		end
	end

	header("Game Passes (Robux)")
	for _, key in Config.PassOrder do
		local pass = Config.Passes[key]
		if snapshot.passes[key] then
			row(pass.display .. "  ✓", pass.desc, GREEN, "Owned", GREY)
		else
			row(pass.display, pass.desc, nil, "R$ " .. pass.price, ROBUX, function()
				act("BuyPass", key)
			end)
		end
	end
end

local function renderStarlings()
	local owned = snapshot.starlings
	panelTitle.Text = "⭐ Starlings  " .. #owned .. "/" .. snapshot.maxOwned

	header("Constellations")
	for _, constellation in Config.Constellations do
		local found = 0
		for _, species in constellation.species do
			if snapshot.discovered[species] then
				found += 1
			end
		end
		local bonus = {}
		if constellation.stardustBonus > 0 then
			table.insert(bonus, "+" .. math.floor(constellation.stardustBonus * 100) .. "% Stardust")
		end
		if constellation.luckBonus > 0 then
			table.insert(bonus, "+" .. math.floor(constellation.luckBonus * 100) .. "% Luck")
		end
		local done = snapshot.constellations[constellation.name]
		local missing = {}
		for _, species in constellation.species do
			table.insert(missing, if snapshot.discovered[species] then species else "???")
		end
		row(
			(if done then "🌌 " else "") .. constellation.name .. "  " .. found .. "/" .. #constellation.species,
			table.concat(bonus, ", ") .. "  •  " .. table.concat(missing, ", "),
			if done then ACCENT else nil
		)
	end

	header("Your Starlings  (best " .. snapshot.pedestals .. " earn on pedestals)")
	if #owned == 0 then
		note("Catch falling stars and bring them home!")
	end

	-- Group identical species + rarity for fusing.
	local groups, keys = {}, {}
	for _, starling in owned do
		local key = starling.rarity .. "|" .. starling.species
		if not groups[key] then
			groups[key] = { species = starling.species, rarity = starling.rarity, items = {}, fusable = 0, earning = 0, best = 0 }
			table.insert(keys, key)
		end
		local group = groups[key]
		table.insert(group.items, starling)
		if not snapshot.lockedIds[starling.id] then
			group.fusable += 1
		end
		if snapshot.placedIds[starling.id] then
			group.earning += 1
		end
		group.best = math.max(group.best, Util.starlingIncome(starling))
	end
	table.sort(keys, function(a, b)
		local ga, gb = groups[a], groups[b]
		if ga.rarity ~= gb.rarity then
			return ga.rarity > gb.rarity
		end
		return ga.species < gb.species
	end)

	for _, key in keys do
		local group = groups[key]
		local rarity = Config.Rarities[group.rarity]
		local extras = {}
		for _, starling in group.items do
			if starling.mutation ~= "None" or starling.size ~= "Normal" then
				table.insert(extras, Util.starlingTitle(starling))
			end
		end
		local subtitle = rarity.name .. "  •  best " .. Util.format(group.best) .. "/s  •  " .. group.earning .. " earning"
		if #extras > 0 then
			subtitle ..= "  •  " .. table.concat(extras, ", ", 1, math.min(#extras, 3))
		end
		local canFuse = group.fusable >= Config.FuseCount and group.rarity < #Config.Rarities
		local nextRarity = Config.Rarities[group.rarity + 1]
		row(
			group.species .. "  x" .. #group.items,
			subtitle,
			rarity.color,
			if canFuse then "Fuse → " .. nextRarity.name else nil,
			Color3.fromRGB(150, 80, 230),
			function()
				act("Fuse", { species = group.species, rarity = group.rarity })
			end
		)
	end
end

local function oddsSection(title, odds)
	header(title)
	for _, entry in odds do
		note(entry.name .. ":  " .. Util.percent(entry.chance) .. (if entry.mult then "   (x" .. entry.mult .. " Stardust)" else ""), entry.color)
	end
end

local function renderOdds()
	panelTitle.Text = "🎲 Odds"
	local luck = player:GetAttribute("Luck") or 1
	note("Your luck right now: x" .. string.format("%.2f", luck) .. "  (luck multiplies the chance of Rare and better)", ACCENT)
	oddsSection("Every star you catch (with your current luck)", Util.rarityOdds(luck))
	oddsSection("Meteor Shower stars (your luck x" .. Config.Shower.Luck .. ")", Util.rarityOdds(luck * Config.Shower.Luck))
	oddsSection("Wishing Stars (guaranteed Rare or better)", Util.rarityOdds(luck, Config.WishingStar.MinRarity))
	oddsSection("Mutation (every Starling)", Util.simpleOdds(Config.Mutations))
	oddsSection("Size (every Starling)", Util.simpleOdds(Config.Sizes))
	header("Species")
	note("Each species of a rarity is equally likely.")
	for _, rarity in Config.Rarities do
		note(rarity.name .. ": " .. table.concat(Config.Species[rarity.name], ", "), rarity.color)
	end
	header("Starter Pack")
	note("Always an Epic Starling. Species, mutation and size use the odds above.")
	header("Fusing")
	note(Config.FuseCount .. " of the same Starling = 1 of the next rarity (random species of that rarity).")
	note("It keeps the best mutation of the three, and its size is Normal.")
end

renderPanel = function()
	if not openPanel or not snapshot then
		panel.Visible = false
		return
	end
	local scroll = list.CanvasPosition
	clearList()
	if openPanel == "Shop" then
		renderShop()
	elseif openPanel == "Starlings" then
		renderStarlings()
	else
		renderOdds()
	end
	panel.Visible = true
	list.CanvasPosition = scroll
end

local function togglePanel(name)
	if openPanel == name then
		closePanel()
	else
		openPanel = name
		list.CanvasPosition = Vector2.zero
		renderPanel()
	end
end

---------------------------------------------------------------------------
-- Side buttons and actions
---------------------------------------------------------------------------

local side = make("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 10, 0.5, 0),
	Size = UDim2.fromOffset(120, 280),
	BackgroundTransparency = 1,
	Parent = gui,
}, { make("UIListLayout", { Padding = UDim.new(0, 8) }) })
for _, entry in {
	{ "🛒 Shop", "Shop", Color3.fromRGB(240, 160, 40) },
	{ "⭐ Starlings", "Starlings", Color3.fromRGB(140, 90, 230) },
	{ "🎲 Odds", "Odds", Color3.fromRGB(70, 140, 230) },
} do
	button({ Size = UDim2.fromOffset(120, 54), BackgroundColor3 = entry[3], Text = entry[1], Parent = side }, function()
		togglePanel(entry[2])
	end)
end
button({ Size = UDim2.fromOffset(120, 54), BackgroundColor3 = Color3.fromRGB(70, 170, 120), Text = "🏠 Home", Parent = side }, function()
	act("Home")
end)

local actions = make("Frame", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -16, 1, -110),
	Size = UDim2.fromOffset(150, 130),
	BackgroundTransparency = 1,
	Parent = gui,
}, { make("UIListLayout", { Padding = UDim.new(0, 10) }) })
local shieldButton = button({ Size = UDim2.fromOffset(150, 60), BackgroundColor3 = Color3.fromRGB(60, 150, 230), Text = "🛡️ Shield (Q)", Parent = actions }, function()
	act("Shield")
end)
button({ Size = UDim2.fromOffset(150, 60), BackgroundColor3 = Color3.fromRGB(220, 80, 70), Text = "💥 Tackle (F)", Parent = actions }, function()
	act("Tackle")
end)

local function bindKey(name, keys)
	ContextActionService:BindAction(name, function(_, state)
		if state == Enum.UserInputState.Begin then
			act(name)
		end
		return Enum.ContextActionResult.Pass
	end, false, table.unpack(keys))
end
bindKey("Tackle", { Enum.KeyCode.F, Enum.KeyCode.ButtonX })
bindKey("Shield", { Enum.KeyCode.Q, Enum.KeyCode.ButtonY })

---------------------------------------------------------------------------
-- Live updates
---------------------------------------------------------------------------

local function updateHud()
	local t = now()
	stardustLabel.Text = "✨ " .. Util.format(player:GetAttribute("Stardust") or 0)
	incomeLabel.Text = "+" .. Util.format(player:GetAttribute("Income") or 0) .. " Stardust/s"

	local status = {}
	local luck = player:GetAttribute("Luck") or 1
	if luck > 1.001 then
		table.insert(status, "🍀 Luck x" .. string.format("%.1f", luck))
	end
	if snapshot and snapshot.stardustBoostUntil > t then
		table.insert(status, "⚡ 2x " .. Util.formatTime(snapshot.stardustBoostUntil - t))
	end
	local carrying = player:GetAttribute("Carrying")
	if carrying then
		table.insert(status, if carrying == "stolen" then "😈 Run home!" else "⭐ Bring it home!")
	end
	if snapshot and not snapshot.saving then
		table.insert(status, "⚠️ not saving")
	end
	statusLabel.Text = table.concat(status, "   ")

	local showerUntil = Workspace:GetAttribute("ShowerUntil") or 0
	if showerUntil > t then
		showerTimer.Text = "☄️ SHOWER! " .. Util.formatTime(showerUntil - t)
		showerTimer.TextColor3 = ACCENT
	else
		showerTimer.Text = "☄️ Shower in " .. Util.formatTime((Workspace:GetAttribute("NextShowerAt") or t) - t)
		showerTimer.TextColor3 = Color3.new(1, 1, 1)
	end
	wishTimer.Text = "🌟 Wishing Star in " .. Util.formatTime((Workspace:GetAttribute("NextWishAt") or t) - t)

	local serverLuck = Workspace:GetAttribute("ServerLuckUntil") or 0
	serverLuckTimer.Text = if serverLuck > t then "🍀 Server Luck " .. Util.formatTime(serverLuck - t) else ""
	local protectedUntil = player:GetAttribute("ProtectedUntil") or 0
	protectionTimer.Text = if protectedUntil > t then "🔰 Protected " .. Util.formatTime(protectedUntil - t) else ""

	local shieldUntil = player:GetAttribute("ShieldUntil") or 0
	local readyAt = player:GetAttribute("ShieldReadyAt") or 0
	if shieldUntil > t then
		shieldButton.Text = "🛡️ " .. Util.formatTime(shieldUntil - t)
	elseif readyAt > t then
		shieldButton.Text = "🛡️ " .. Util.formatTime(readyAt - t)
	else
		shieldButton.Text = "🛡️ Shield (Q)"
	end
end

task.spawn(function()
	while true do
		updateHud()
		task.wait(0.25)
	end
end)

-- Re-render the shop when Stardust changes so button colors stay correct (at most twice a second).
local pendingShopRefresh = false
player:GetAttributeChangedSignal("Stardust"):Connect(function()
	if openPanel == "Shop" and not pendingShopRefresh then
		pendingShopRefresh = true
		task.delay(0.5, function()
			pendingShopRefresh = false
			if openPanel == "Shop" then
				renderPanel()
			end
		end)
	end
end)

Remotes.Snapshot.OnClientEvent:Connect(function(newSnapshot)
	snapshot = newSnapshot
	renderPanel()
end)

Remotes.Notify.OnClientEvent:Connect(function(message, color)
	toast(message, color)
end)

Remotes.Effect.OnClientEvent:Connect(function(kind, payload)
	payload = payload or {}
	if kind == "Catch" and (payload.index or 0) >= 3 then
		local rarity = Config.Rarities[payload.index]
		showBanner(string.upper(payload.rarity) .. "!  " .. payload.title, rarity.color, 2.5)
	elseif kind == "Shower" then
		showBanner("☄️ METEOR SHOWER ☄️", Color3.fromRGB(130, 200, 255), 3)
	elseif kind == "Constellation" then
		showBanner("🌌 " .. tostring(payload) .. " COMPLETE! 🌌", ACCENT, 3.5)
	elseif kind == "Fuse" then
		showBanner("✨ FUSED: " .. payload.title .. " ✨", Color3.fromRGB(200, 140, 255), 2.5)
	elseif kind == "Stolen" then
		showBanner("⚠️ " .. payload.thief .. " IS STEALING FROM YOU! ⚠️", Color3.fromRGB(255, 90, 90), 3)
	elseif kind == "Daily" then
		showBanner("📅 Day " .. payload.day .. " reward!", ACCENT, 2.5)
	end
end)

---------------------------------------------------------------------------
-- World effects
---------------------------------------------------------------------------

-- Rainbow Starlings cycle through colors.
RunService.RenderStepped:Connect(function()
	local hue = (os.clock() * 0.25) % 1
	for _, part in CollectionService:GetTagged("RainbowStarling") do
		if part:IsA("BasePart") then
			part.Color = Color3.fromHSV(hue, 0.7, 1)
		end
	end
end)

-- Hide the "Steal" prompts on your own base.
local function watchPrompt(prompt)
	if not prompt:IsA("ProximityPrompt") or not prompt:GetAttribute("StealPrompt") then
		return
	end
	local function apply()
		if prompt:GetAttribute("OwnerId") == player.UserId and prompt.Enabled then
			prompt.Enabled = false
		end
	end
	prompt:GetPropertyChangedSignal("Enabled"):Connect(apply)
	prompt:GetAttributeChangedSignal("OwnerId"):Connect(apply)
	apply()
end

task.spawn(function()
	local map = Workspace:WaitForChild("Map")
	for _, descendant in map:GetDescendants() do
		watchPrompt(descendant)
	end
	map.DescendantAdded:Connect(watchPrompt)
end)
