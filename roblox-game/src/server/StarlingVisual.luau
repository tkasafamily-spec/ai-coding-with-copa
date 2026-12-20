-- Builds the 3D look of a Starling. Uses ReplicatedStorage.StarlingModels[species]
-- when it exists, otherwise a glowing placeholder creature.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)

local StarlingVisual = {}

local MUTATION_COLORS = {
	Golden = Color3.fromRGB(255, 210, 40),
	Void = Color3.fromRGB(25, 0, 45),
}

local function placeholder(color)
	local model = Instance.new("Model")

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.new(2.6, 2.6, 2.6)
	body.Material = Enum.Material.Neon
	body.Color = color
	body.Parent = model
	model.PrimaryPart = body

	for _, side in { -1, 1 } do
		local eye = Instance.new("Part")
		eye.Name = "Eye"
		eye.Shape = Enum.PartType.Ball
		eye.Size = Vector3.new(0.5, 0.5, 0.5)
		eye.Color = Color3.fromRGB(15, 15, 25)
		eye.Material = Enum.Material.SmoothPlastic
		eye.CFrame = body.CFrame * CFrame.new(side * 0.5, 0.35, -1.1)
		eye.Parent = model
	end

	return model
end

-- Returns an anchored, non-colliding Model. `withLabel` adds the floating name tag.
function StarlingVisual.make(starling, withLabel)
	local rarity = Config.Rarities[starling.rarity]
	local folder = ReplicatedStorage:FindFirstChild("StarlingModels")
	local custom = folder and folder:FindFirstChild(starling.species)

	local model
	if custom and custom:IsA("Model") and custom.PrimaryPart then
		model = custom:Clone()
	else
		model = placeholder(rarity.color)
	end
	model.Name = "Starling"

	local body = model.PrimaryPart
	if starling.mutation == "Golden" or starling.mutation == "Void" then
		body.Color = MUTATION_COLORS[starling.mutation]
	elseif starling.mutation == "Rainbow" then
		CollectionService:AddTag(body, "RainbowStarling")
	end

	if starling.rarity >= 4 or starling.mutation == "Void" then
		local light = Instance.new("PointLight")
		light.Color = if starling.mutation == "Void" then Color3.fromRGB(170, 60, 255) else rarity.color
		light.Range = 10
		light.Brightness = 1.5
		light.Parent = body
	end

	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
		end
	end

	local size = Util.findByName(Config.Sizes, starling.size)
	if size and size.scale ~= 1 then
		model:ScaleTo(size.scale)
	end

	if withLabel then
		local gui = Instance.new("BillboardGui")
		gui.Name = "Tag"
		gui.Size = UDim2.fromOffset(170, 52)
		gui.StudsOffset = Vector3.new(0, 2.6 * (size and size.scale or 1), 0)
		gui.MaxDistance = 70
		gui.Parent = body

		local title = Instance.new("TextLabel")
		title.Size = UDim2.fromScale(1, 0.55)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.FredokaOne
		title.TextScaled = true
		title.TextColor3 = rarity.color
		title.TextStrokeTransparency = 0.2
		title.Text = Util.starlingTitle(starling)
		title.Parent = gui

		local info = Instance.new("TextLabel")
		info.Size = UDim2.fromScale(1, 0.45)
		info.Position = UDim2.fromScale(0, 0.55)
		info.BackgroundTransparency = 1
		info.Font = Enum.Font.GothamBold
		info.TextScaled = true
		info.TextColor3 = Color3.new(1, 1, 1)
		info.TextStrokeTransparency = 0.3
		info.Text = rarity.name .. "  •  " .. Util.format(Util.starlingIncome(starling)) .. "/s"
		info.Parent = gui
	end

	return model
end

-- Attaches a model to a moving part (for carrying). Unanchors it and makes it weightless.
function StarlingVisual.weldTo(model, target, offset)
	model:PivotTo(target.CFrame * offset)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.Massless = true
			if descendant ~= model.PrimaryPart then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = model.PrimaryPart
				weld.Part1 = descendant
				weld.Parent = descendant
			end
		end
	end
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = target
	weld.Part1 = model.PrimaryPart
	weld.Parent = model.PrimaryPart
end

return StarlingVisual
