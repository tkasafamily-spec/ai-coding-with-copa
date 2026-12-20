-- Stardust upgrades, Robux developer products and game passes.
-- Robux purchases are always prompted by the server, so the server can refuse
-- paid random items for players where they are restricted.

local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)

local CarryService = require(script.Parent.CarryService)
local DataService = require(script.Parent.DataService)
local Economy = require(script.Parent.Economy)
local Notify = require(script.Parent.Notify)
local StarService = require(script.Parent.StarService)
local StealService = require(script.Parent.StealService)

local ShopService = {}

local productKeyById = {}
for key, product in Config.Products do
	if product.id ~= 0 then
		productKeyById[product.id] = key
	end
end
local passKeyById = {}
for key, pass in Config.Passes do
	if pass.id ~= 0 then
		passKeyById[pass.id] = key
	end
end

local function isRestricted(player)
	return player:GetAttribute("RandomRestricted") ~= false
end

---------------------------------------------------------------------------
-- Stardust upgrades
---------------------------------------------------------------------------

function ShopService.buyUpgrade(player, name)
	local data = DataService.get(player)
	local upgrade = Config.Upgrades[name]
	if not data or not upgrade then
		return
	end
	local level = data.upgrades[name]
	if level >= upgrade.max then
		Notify.player(player, upgrade.display .. " is maxed out!", Notify.INFO)
		return
	end
	local cost = Util.upgradeCost(name, level)
	if data.stardust < cost then
		Notify.player(player, "Not enough Stardust (" .. Util.format(cost) .. " needed)", Notify.BAD)
		return
	end
	data.stardust -= cost
	data.upgrades[name] = level + 1
	CarryService.applySpeed(player)
	Economy.refresh(player)
	Notify.player(player, upgrade.display .. " upgraded to level " .. (level + 1) .. "!", Notify.GOOD)
end

---------------------------------------------------------------------------
-- Granting purchases
---------------------------------------------------------------------------

local function grantProduct(player, data, key)
	local now = os.time()
	if key == "StarterPack" then
		data.starterBought = true
		local starling
		if isRestricted(player) then
			starling = Util.rollStarling(Economy.rng, {
				rarity = 4,
				species = Config.StarterPackFixedSpecies,
				mutation = "None",
				size = "Normal",
			})
		else
			starling = Util.rollStarling(Economy.rng, { rarity = 4 })
		end
		Economy.giveStarling(player, data, starling)
		data.stardustBoostUntil = math.max(data.stardustBoostUntil, now) + 1800
		Notify.player(player, "Starter Pack! You got " .. Util.starlingTitle(starling) .. " + 2x Stardust!", Notify.GOLD)
	elseif key == "Luck15" then
		data.luckUntil = math.max(data.luckUntil, now) + 900
		Notify.player(player, "🍀 Luck x2 for 15 minutes!", Notify.GOOD)
	elseif key == "ServerLuck" then
		Economy.setServerLuck(math.max(Economy.serverLuckUntil, now) + 600)
		Notify.all("🍀 " .. player.DisplayName .. " gave the WHOLE SERVER Luck x2 for 10 minutes! Thank them!", Notify.GOLD)
		Economy.refreshAll()
	elseif key == "MeteorShower" then
		StarService.startShower(player.DisplayName)
	elseif key == "Shield5" then
		StealService.extendShield(player, 300)
		Notify.player(player, "🛡️ Shield extended by 5 minutes!", Notify.GOOD)
	else
		local product = Config.Products[key]
		if not product or not product.minutes then
			error("Unknown product " .. tostring(key))
		end
		local income = Economy.incomePerSecond(player, data)
		local amount = math.max(product.minimum, income * product.minutes * 60)
		Economy.addStardust(player, data, amount)
		Notify.player(player, "+" .. Util.format(amount) .. " Stardust! ✨", Notify.GOLD)
	end
	Economy.refresh(player)
end

local function setPass(player, key, owned)
	player:SetAttribute("Pass_" .. key, owned)
end

---------------------------------------------------------------------------
-- Prompting
---------------------------------------------------------------------------

function ShopService.promptProduct(player, key)
	local product = Config.Products[key]
	local data = DataService.get(player)
	if not product or not data then
		return
	end
	if product.random and isRestricted(player) then
		Notify.player(player, "This item isn't available in your region.", Notify.BAD)
		return
	end
	if key == "StarterPack" and data.starterBought then
		Notify.player(player, "You already bought the Starter Pack!", Notify.INFO)
		return
	end
	if product.id == 0 then
		if RunService:IsStudio() then
			Notify.player(player, "[Studio test] Free purchase: " .. product.display, Notify.INFO)
			grantProduct(player, data, key)
		else
			Notify.player(player, "Coming soon!", Notify.INFO)
		end
		return
	end
	MarketplaceService:PromptProductPurchase(player, product.id)
end

function ShopService.promptPass(player, key)
	local pass = Config.Passes[key]
	if not pass or Economy.hasPass(player, key) then
		return
	end
	if pass.id == 0 then
		if RunService:IsStudio() then
			Notify.player(player, "[Studio test] Free pass: " .. pass.display, Notify.INFO)
			setPass(player, key, true)
			CarryService.applySpeed(player)
			Economy.refresh(player)
		else
			Notify.player(player, "Coming soon!", Notify.INFO)
		end
		return
	end
	MarketplaceService:PromptGamePassPurchase(player, pass.id)
end

---------------------------------------------------------------------------
-- Player setup
---------------------------------------------------------------------------

function ShopService.onPlayerReady(player)
	local ok, policy = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	-- If the check fails, be safe and treat paid random items as restricted.
	player:SetAttribute("RandomRestricted", if ok and policy then policy.ArePaidRandomItemsRestricted == true else true)

	for key, pass in Config.Passes do
		if pass.id ~= 0 then
			local owns = false
			local success, result = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			if success then
				owns = result
			end
			setPass(player, key, owns)
		end
	end
end

function ShopService.start()
	MarketplaceService.ProcessReceipt = function(info)
		local player = Players:GetPlayerByUserId(info.PlayerId)
		local data = player and DataService.get(player)
		if not data then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if table.find(data.receipts, info.PurchaseId) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		local key = productKeyById[info.ProductId]
		if not key then
			warn("[ShopService] Unknown product id", info.ProductId)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local ok, err = pcall(grantProduct, player, data, key)
		if not ok then
			warn("[ShopService] Grant failed:", err)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		table.insert(data.receipts, info.PurchaseId)
		if DataService.isSaving(player) and not DataService.save(player) then
			-- Recorded in memory, so it won't be granted twice this session;
			-- Roblox will retry and we'll confirm once a save succeeds.
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local key = passKeyById[passId]
		if purchased and key then
			setPass(player, key, true)
			CarryService.applySpeed(player)
			Economy.refresh(player)
			Notify.player(player, "Thanks for buying " .. Config.Passes[key].display .. "! 💖", Notify.GOLD)
		end
	end)
end

return ShopService
