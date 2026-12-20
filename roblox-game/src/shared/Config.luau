-- Every number that balances the game lives here.
-- Change values in this file to tune the game; no other file needs editing.

local Config = {}

Config.GameName = "Catch a Star"

---------------------------------------------------------------------------
-- Starlings
---------------------------------------------------------------------------

-- Rarity tiers, in order. `weight` is the base chance (they add up to 100).
Config.Rarities = {
	{ name = "Common", weight = 60, income = 1, color = Color3.fromRGB(215, 215, 230) },
	{ name = "Uncommon", weight = 25, income = 4, color = Color3.fromRGB(90, 225, 120) },
	{ name = "Rare", weight = 10, income = 15, color = Color3.fromRGB(70, 150, 255) },
	{ name = "Epic", weight = 4, income = 60, color = Color3.fromRGB(185, 95, 255) },
	{ name = "Legendary", weight = 0.9, income = 250, color = Color3.fromRGB(255, 190, 40) },
	{ name = "Mythic", weight = 0.1, income = 1200, color = Color3.fromRGB(255, 70, 115) },
}

-- Luck multiplies the weight of this rarity index and everything above it.
-- 3 = Rare and better.
Config.LuckAffectsFromRarity = 3

-- Rarity index at which a catch is announced to the whole server.
Config.AnnounceFromRarity = 4

Config.Mutations = {
	{ name = "None", weight = 93.8, mult = 1 },
	{ name = "Golden", weight = 5, mult = 2 },
	{ name = "Rainbow", weight = 1, mult = 5 },
	{ name = "Void", weight = 0.2, mult = 10 },
}

Config.Sizes = {
	{ name = "Normal", weight = 94, mult = 1, scale = 1 },
	{ name = "Tiny", weight = 3, mult = 0.5, scale = 0.6 },
	{ name = "Big", weight = 2, mult = 1.5, scale = 1.4 },
	{ name = "Huge", weight = 1, mult = 3, scale = 2 },
}

-- Species per rarity. A caught star picks one species of its rarity at random.
-- To use a real model, put a Model named exactly like the species inside
-- ReplicatedStorage > StarlingModels. Otherwise a glowing placeholder is used.
Config.Species = {
	Common = { "Glimmer", "Twinkle", "Pebblestar" },
	Uncommon = { "Ember", "Frostbit", "Puffcloud" },
	Rare = { "Comet Pup", "Lunabun", "Nova Newt" },
	Epic = { "Aurora Fox", "Nebula Ray" },
	Legendary = { "Solar Lion", "Orbit Owl" },
	Mythic = { "Celestia" },
}

-- Catch every species in a constellation (ever, not at the same time)
-- to unlock its permanent bonus.
Config.Constellations = {
	{ name = "Little Dipper", species = { "Glimmer", "Twinkle", "Pebblestar" }, stardustBonus = 0.10, luckBonus = 0 },
	{ name = "The Hearth", species = { "Ember", "Frostbit", "Puffcloud" }, stardustBonus = 0, luckBonus = 0.05 },
	{ name = "Wild Sky", species = { "Comet Pup", "Lunabun", "Nova Newt" }, stardustBonus = 0.15, luckBonus = 0 },
	{
		name = "Great Light",
		species = { "Aurora Fox", "Nebula Ray", "Solar Lion", "Orbit Owl" },
		stardustBonus = 0.25,
		luckBonus = 0.10,
	},
	{ name = "Crown of Celestia", species = { "Celestia" }, stardustBonus = 0.5, luckBonus = 0.25 },
}

-- Fusing 3 identical Starlings (same species + rarity) makes 1 of the next rarity.
Config.FuseCount = 3

-- How many Starlings a player can own in total (pedestals + storage).
-- Extra catches past this turn straight into Stardust.
Config.MaxOwned = 60
-- When a catch can't be stored, it's converted into this many seconds of its income.
Config.OverflowSellSeconds = 600

---------------------------------------------------------------------------
-- Falling stars
---------------------------------------------------------------------------

Config.Stars = {
	SpawnInterval = 2.5, -- seconds between stars with few players
	MinSpawnInterval = 1.0, -- fastest normal rate with a full server
	WarnTime = 5, -- seconds the landing ring shows before impact
	FallHeight = 220,
	GroundLifetime = 25, -- seconds a landed star stays before fading
	MaxGroundStars = 25,
	FieldMinRadius = 22, -- stars land in a ring around the map center
	FieldMaxRadius = 85,
	BaseCatchRadius = 7,
	CatchRadiusPerLevel = 1.5,
	MagnetMultiplier = 1.6, -- Star Magnet pass
	ReservedSeconds = 12, -- tutorial/wishing stars are only catchable by their owner for this long
}

Config.Shower = {
	Every = 600, -- seconds between automatic Meteor Showers
	Duration = 30,
	SpawnInterval = 0.35,
	Luck = 3,
}

Config.WishingStar = {
	Every = 4 * 3600, -- synced to real time, so every server drops them together
	MinRarity = 3, -- guaranteed Rare or better
}

Config.Tutorial = {
	FirstStarDelay = 3,
	RareStarDelay = 45, -- after the first delivery, a guaranteed Rare drops near the player
}

---------------------------------------------------------------------------
-- Players, carrying, stealing, shields
---------------------------------------------------------------------------

Config.BaseWalkSpeed = 16
Config.SpeedPerLevel = 2

Config.Carry = {
	SpeedMultiplier = 0.7, -- carrying a star or Starling slows you down
	TackleRange = 8,
	TackleCooldown = 3,
	StealTimeout = 60, -- a stolen Starling goes home if not delivered in time
}

Config.Shield = {
	BaseDuration = 60,
	PerLevel = 10,
	Cooldown = 90,
}

Config.Protection = {
	NewPlayerSeconds = 600, -- total playtime before a new player can be stolen from
	-- You can only steal from someone whose income is at least this share of yours.
	MinVictimIncomeRatio = 0.5,
}

Config.Offline = {
	CapHours = 8,
	PassCapHours = 24, -- with the Auto-Collect pass
}

---------------------------------------------------------------------------
-- Stardust upgrades
---------------------------------------------------------------------------

Config.StartPedestals = 3
Config.ExtraPedestalsPass = 3

Config.UpgradeOrder = { "Speed", "Radius", "Pedestals", "Shield" }
Config.Upgrades = {
	Speed = { display = "Run Speed", desc = "+2 run speed", max = 10, baseCost = 100, growth = 2.1 },
	Radius = { display = "Catch Radius", desc = "Catch stars from further away", max = 10, baseCost = 150, growth = 2.0 },
	Pedestals = { display = "Extra Pedestal", desc = "+1 earning pedestal", max = 9, baseCost = 250, growth = 2.4 },
	Shield = { display = "Shield Time", desc = "+10s base shield", max = 6, baseCost = 400, growth = 2.5 },
}

---------------------------------------------------------------------------
-- Daily login streak (day 1..7, then it starts over)
---------------------------------------------------------------------------

-- Stardust reward = max(base, current income per second * incomeSeconds).
Config.Daily = {
	{ base = 100, incomeSeconds = 120 },
	{ base = 250, incomeSeconds = 240 },
	{ base = 500, incomeSeconds = 360 },
	{ base = 1000, incomeSeconds = 480 },
	{ base = 2000, incomeSeconds = 600 },
	{ base = 4000, incomeSeconds = 900 },
	{ epicStar = true },
}
Config.DailyStreakResetHours = 48
Config.DailyClaimHours = 20

---------------------------------------------------------------------------
-- Robux shop
-- Put the real IDs from Creator Hub (Monetization > Developer Products / Passes)
-- into `id`. While an id is 0, buying it in Studio grants it for free (test mode)
-- and in a live game it shows "coming soon".
-- `random = true` marks paid random items: they are hidden for players where
-- paid random items are restricted (Roblox PolicyService), and the odds are
-- always visible in the Odds panel.
---------------------------------------------------------------------------

Config.ProductOrder = {
	"StarterPack",
	"Luck15",
	"ServerLuck",
	"MeteorShower",
	"Shield5",
	"StardustSmall",
	"StardustMedium",
	"StardustBig",
}
Config.Products = {
	StarterPack = {
		id = 0,
		price = 49,
		display = "Starter Pack",
		desc = "1 Epic Starling + 2x Stardust for 30 min. One time only!",
	},
	Luck15 = { id = 0, price = 39, display = "Luck x2 (15 min)", desc = "Doubles your Rare+ odds", random = true },
	ServerLuck = {
		id = 0,
		price = 199,
		display = "Server Luck x2 (10 min)",
		desc = "Doubles Rare+ odds for EVERYONE here",
		random = true,
	},
	MeteorShower = {
		id = 0,
		price = 349,
		display = "Summon Meteor Shower",
		desc = "Start a Meteor Shower right now",
		random = true,
	},
	Shield5 = { id = 0, price = 25, display = "Shield +5 min", desc = "Protect your base for 5 more minutes" },
	StardustSmall = { id = 0, price = 49, display = "Stardust Pouch", desc = "30 min of income", minutes = 30, minimum = 500 },
	StardustMedium = { id = 0, price = 199, display = "Stardust Sack", desc = "3 hours of income", minutes = 180, minimum = 3000 },
	StardustBig = { id = 0, price = 799, display = "Stardust Vault", desc = "15 hours of income", minutes = 900, minimum = 20000 },
}

Config.PassOrder = { "VIP", "DoubleStardust", "StarMagnet", "ExtraPedestals", "AutoCollect" }
Config.Passes = {
	VIP = { id = 0, price = 299, display = "VIP", desc = "VIP tag + 10% more Stardust" },
	DoubleStardust = { id = 0, price = 399, display = "2x Stardust", desc = "Double Stardust forever" },
	StarMagnet = { id = 0, price = 249, display = "Star Magnet", desc = "+60% catch radius" },
	ExtraPedestals = { id = 0, price = 149, display = "+3 Pedestals", desc = "3 more earning pedestals" },
	AutoCollect = { id = 0, price = 199, display = "Auto-Collect", desc = "Offline Stardust for 24h instead of 8h" },
}

-- Used for the Starter Pack when paid random items are restricted for a player:
-- they get this exact Starling instead of a random Epic.
Config.StarterPackFixedSpecies = "Aurora Fox"

return Config
