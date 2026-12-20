-- Builds a playable placeholder map so the game works the moment it's opened.
-- If Workspace already has a folder named "Map" with a "Bases" folder inside
-- (for example, one you built by hand in Studio), that one is used instead.
--
-- A hand-built base needs: a Model in Map.Bases with
--   Floor (Part), Spawn (Part), Sign (Part), ShieldDome (Part),
--   and a "Pedestals" folder of Parts named P1, P2, ... (top surface facing up).

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local MapBuilder = {}

local BASE_COUNT = 8
local BASE_RING_RADIUS = 135
local FLOOR_SIZE = 38
local PEDESTAL_COLUMNS = 5
local PEDESTAL_ROWS = 3
local BASE_COLORS = {
	Color3.fromRGB(95, 70, 160),
	Color3.fromRGB(60, 110, 170),
	Color3.fromRGB(50, 140, 130),
	Color3.fromRGB(70, 150, 80),
	Color3.fromRGB(170, 140, 60),
	Color3.fromRGB(175, 95, 55),
	Color3.fromRGB(165, 60, 85),
	Color3.fromRGB(140, 70, 150),
}

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		if key ~= "Parent" then
			p[key] = value
		end
	end
	p.Parent = props.Parent
	return p
end

local function label(parent, text, size, offset)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = size
	gui.StudsOffset = offset
	gui.AlwaysOnTop = false
	gui.MaxDistance = 250
	gui.Parent = parent
	local textLabel = Instance.new("TextLabel")
	textLabel.Name = "Text"
	textLabel.Size = UDim2.fromScale(1, 1)
	textLabel.BackgroundTransparency = 1
	textLabel.Font = Enum.Font.FredokaOne
	textLabel.TextScaled = true
	textLabel.TextColor3 = Color3.new(1, 1, 1)
	textLabel.TextStrokeTransparency = 0.3
	textLabel.Text = text
	textLabel.Parent = gui
	return textLabel
end

local function setupLighting()
	Lighting.ClockTime = 0
	Lighting.Brightness = 1.5
	Lighting.Ambient = Color3.fromRGB(80, 80, 120)
	Lighting.OutdoorAmbient = Color3.fromRGB(100, 100, 150)
	Lighting.GlobalShadows = true
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Density = 0.25
		atmosphere.Color = Color3.fromRGB(70, 70, 130)
		atmosphere.Decay = Color3.fromRGB(40, 30, 90)
		atmosphere.Glare = 0
		atmosphere.Haze = 1
		atmosphere.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("BloomEffect") then
		local bloom = Instance.new("BloomEffect")
		bloom.Intensity = 0.6
		bloom.Size = 30
		bloom.Threshold = 0.9
		bloom.Parent = Lighting
	end
end

local function buildBase(index, parent)
	local angle = (index - 1) / BASE_COUNT * math.pi * 2
	local position = Vector3.new(math.cos(angle) * BASE_RING_RADIUS, 0, math.sin(angle) * BASE_RING_RADIUS)
	-- Base faces the map center (local -Z points at the center).
	local baseCFrame = CFrame.lookAt(position, Vector3.new(0, 0, 0))
	local color = BASE_COLORS[(index - 1) % #BASE_COLORS + 1]

	local model = Instance.new("Model")
	model.Name = "Base" .. index

	local floor = part({
		Name = "Floor",
		Size = Vector3.new(FLOOR_SIZE, 1, FLOOR_SIZE),
		CFrame = baseCFrame * CFrame.new(0, 0.5, 0),
		Color = color,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	model.PrimaryPart = floor

	-- Glowing edge so bases are easy to see at night.
	part({
		Name = "Edge",
		Size = Vector3.new(FLOOR_SIZE + 1, 0.4, FLOOR_SIZE + 1),
		CFrame = baseCFrame * CFrame.new(0, 0.3, 0),
		Color = color:Lerp(Color3.new(1, 1, 1), 0.4),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = model,
	})

	local pedestals = Instance.new("Folder")
	pedestals.Name = "Pedestals"
	pedestals.Parent = model
	local n = 0
	for row = 1, PEDESTAL_ROWS do
		for column = 1, PEDESTAL_COLUMNS do
			n += 1
			local x = (column - (PEDESTAL_COLUMNS + 1) / 2) * 6.5
			local z = -2 + (row - 1) * 7.5
			part({
				Name = "P" .. n,
				Size = Vector3.new(4, 2, 4),
				CFrame = baseCFrame * CFrame.new(x, 2, z),
				Color = Color3.fromRGB(45, 45, 70),
				Material = Enum.Material.SmoothPlastic,
				Parent = pedestals,
			})
		end
	end

	part({
		Name = "Spawn",
		Size = Vector3.new(4, 1, 4),
		CFrame = baseCFrame * CFrame.new(0, 1.5, -13),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		Parent = model,
	})

	local sign = part({
		Name = "Sign",
		Size = Vector3.new(1, 1, 1),
		CFrame = baseCFrame * CFrame.new(0, 14, -FLOOR_SIZE / 2),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		Parent = model,
	})
	label(sign, "Empty Base", UDim2.fromOffset(320, 70), Vector3.zero)

	part({
		Name = "ShieldDome",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(FLOOR_SIZE * 1.5, FLOOR_SIZE * 1.5, FLOOR_SIZE * 1.5),
		CFrame = baseCFrame,
		Color = Color3.fromRGB(110, 200, 255),
		Material = Enum.Material.ForceField,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = model,
	})

	model.Parent = parent
	return model
end

function MapBuilder.ensure()
	setupLighting()

	local existing = Workspace:FindFirstChild("Map")
	if existing and existing:FindFirstChild("Bases") then
		return existing
	end

	local map = Instance.new("Folder")
	map.Name = "Map"

	-- Island (a flat cylinder).
	part({
		Name = "Island",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(6, 400, 400),
		CFrame = CFrame.new(0, -3, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(45, 70, 85),
		Material = Enum.Material.Grass,
		Parent = map,
	})

	-- Star field marker ring.
	part({
		Name = "FieldRing",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, 180, 180),
		CFrame = CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(60, 90, 120),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = map,
	})

	-- Observatory in the middle.
	local observatory = part({
		Name = "Observatory",
		Size = Vector3.new(22, 12, 22),
		CFrame = CFrame.new(0, 6, 0),
		Color = Color3.fromRGB(60, 60, 95),
		Material = Enum.Material.Slate,
		Parent = map,
	})
	part({
		Name = "ObservatoryDome",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(18, 18, 18),
		CFrame = CFrame.new(0, 12, 0),
		Color = Color3.fromRGB(120, 140, 220),
		Material = Enum.Material.Glass,
		Transparency = 0.3,
		Parent = map,
	})
	label(observatory, "✨ " .. "CATCH A STAR" .. " ✨", UDim2.fromOffset(400, 80), Vector3.new(0, 20, 0))

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "FallbackSpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.new(0, 0.6, 26)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Parent = map

	local bases = Instance.new("Folder")
	bases.Name = "Bases"
	bases.Parent = map
	for i = 1, BASE_COUNT do
		buildBase(i, bases)
	end

	map:SetAttribute("Center", Vector3.zero)
	map.Parent = Workspace
	return map
end

return MapBuilder
