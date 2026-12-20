-- Stealing from other bases, base shields and new-player protection.

local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)

local BaseService = require(script.Parent.BaseService)
local CarryService = require(script.Parent.CarryService)
local DataService = require(script.Parent.DataService)
local Economy = require(script.Parent.Economy)
local Notify = require(script.Parent.Notify)

local StealService = {}

local function isShielded(base)
	return (base:GetAttribute("ShieldUntil") or 0) > os.time()
end

local function isProtected(player)
	return (player:GetAttribute("ProtectedUntil") or 0) > os.time()
end

local function shieldDuration(data)
	return Config.Shield.BaseDuration + data.upgrades.Shield * Config.Shield.PerLevel
end

-- Turns the dome off once the shield runs out (checks again if it was extended).
local function watchShield(player, base)
	task.spawn(function()
		while base.Parent and BaseService.getBase(player) == base do
			local remaining = (base:GetAttribute("ShieldUntil") or 0) - os.time()
			if remaining <= 0 then
				break
			end
			task.wait(math.min(remaining, 5))
		end
		if BaseService.getBase(player) == base then
			BaseService.setShieldVisible(base, false)
		end
	end)
end

function StealService.activateShield(player)
	local data = DataService.get(player)
	local base = BaseService.getBase(player)
	if not data or not base then
		return
	end
	local now = os.time()
	local readyAt = player:GetAttribute("ShieldReadyAt") or 0
	if isShielded(base) then
		Notify.player(player, "Your shield is already up!", Notify.INFO)
		return
	end
	if now < readyAt then
		Notify.player(player, "Shield recharging: " .. Util.formatTime(readyAt - now), Notify.BAD)
		return
	end
	local untilTime = now + shieldDuration(data)
	base:SetAttribute("ShieldUntil", untilTime)
	player:SetAttribute("ShieldUntil", untilTime)
	player:SetAttribute("ShieldReadyAt", untilTime + Config.Shield.Cooldown)
	BaseService.setShieldVisible(base, true)
	Notify.player(player, "🛡️ Shield up for " .. shieldDuration(data) .. "s!", Notify.GOOD)
	watchShield(player, base)
end

-- Used by the Shield +5 min product. Doesn't touch the free shield's cooldown.
function StealService.extendShield(player, seconds)
	local base = BaseService.getBase(player)
	if not base then
		return
	end
	local untilTime = math.max(base:GetAttribute("ShieldUntil") or 0, os.time()) + seconds
	base:SetAttribute("ShieldUntil", untilTime)
	player:SetAttribute("ShieldUntil", untilTime)
	BaseService.setShieldVisible(base, true)
	watchShield(player, base)
end

function StealService.onPlayerReady(player, data)
	local remaining = Config.Protection.NewPlayerSeconds - data.playSeconds
	if remaining > 0 then
		player:SetAttribute("ProtectedUntil", os.time() + remaining)
	end
end

local function trySteal(thief, prompt)
	local starlingId = prompt:GetAttribute("StarlingId")
	local victimId = prompt:GetAttribute("OwnerId")
	local base = prompt.Parent and prompt.Parent.Parent and prompt.Parent.Parent.Parent
	if not starlingId or not victimId or not base or thief.UserId == victimId then
		return
	end
	local victim = BaseService.ownerOf(base)
	if not victim or victim.UserId ~= victimId then
		return
	end
	local thiefData, victimData = DataService.get(thief), DataService.get(victim)
	if not thiefData or not victimData then
		return
	end

	if CarryService.isCarrying(thief) then
		Notify.player(thief, "Your hands are full!", Notify.BAD)
		return
	end
	if isShielded(base) then
		Notify.player(thief, "🛡️ Their shield is up!", Notify.BAD)
		return
	end
	if isProtected(victim) then
		Notify.player(thief, victim.DisplayName .. " is new here — they're protected for now.", Notify.BAD)
		return
	end
	local thiefIncome = Economy.incomePerSecond(thief, thiefData)
	local victimIncome = Economy.incomePerSecond(victim, victimData)
	if victimIncome < thiefIncome * Config.Protection.MinVictimIncomeRatio then
		Notify.player(thief, "Pick on someone your own size! Their base is too small.", Notify.BAD)
		return
	end

	local starling = Economy.findStarling(victimData, starlingId)
	if not starling or Economy.lockedIds[starlingId] then
		return
	end

	-- Stealing ends your own new-player protection.
	thief:SetAttribute("ProtectedUntil", nil)
	Economy.lockedIds[starlingId] = true
	if not CarryService.pickUp(thief, "stolen", starling, victim) then
		Economy.lockedIds[starlingId] = nil
		return
	end
	Economy.refresh(victim)
	Notify.player(victim, "⚠️ " .. thief.DisplayName .. " is stealing your " .. starling.species .. "! Tackle them (F)!", Notify.BAD)
	Notify.effect(victim, "Stolen", { thief = thief.DisplayName })
	Notify.player(thief, "Run home before they catch you! 🏃", Notify.GOLD)
end

function StealService.start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
		if prompt:GetAttribute("StealPrompt") then
			trySteal(player, prompt)
		end
	end)
end

return StealService
