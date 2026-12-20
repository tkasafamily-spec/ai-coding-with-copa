-- Offline earnings and the daily login streak.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)

local Economy = require(script.Parent.Economy)
local Notify = require(script.Parent.Notify)

local RewardService = {}

-- Call after Economy.refresh so income is known.
function RewardService.onPlayerReady(player, data)
	local now = os.time()

	-- Offline earnings
	if data.lastOnline > 0 then
		local capHours = if Economy.hasPass(player, "AutoCollect") then Config.Offline.PassCapHours else Config.Offline.CapHours
		local seconds = math.clamp(now - data.lastOnline, 0, capHours * 3600)
		local earned = math.floor(Economy.incomePerSecond(player, data) * seconds)
		if earned > 0 then
			Economy.addStardust(player, data, earned)
			Notify.effect(player, "Offline", { amount = earned, seconds = seconds })
			Notify.player(player, "Welcome back! Your Starlings earned " .. Util.format(earned) .. " Stardust while you were away ✨", Notify.GOLD)
		end
	end

	-- Daily streak
	local sinceClaim = now - data.lastDailyClaim
	if sinceClaim >= Config.DailyClaimHours * 3600 then
		if sinceClaim > Config.DailyStreakResetHours * 3600 or data.streakDay >= #Config.Daily then
			data.streakDay = 0
		end
		data.streakDay += 1
		data.lastDailyClaim = now
		local reward = Config.Daily[data.streakDay]
		if reward.epicStar then
			local starling = Util.rollStarling(Economy.rng, { rarity = 4, mutation = "None", size = "Normal" })
			Economy.giveStarling(player, data, starling)
			Notify.player(player, "📅 Day 7 reward: a free Epic " .. starling.species .. "!", Notify.GOLD)
		else
			local amount = math.max(reward.base, Economy.incomePerSecond(player, data) * reward.incomeSeconds)
			Economy.addStardust(player, data, amount)
			Notify.player(player, "📅 Day " .. data.streakDay .. " login reward: " .. Util.format(amount) .. " Stardust!", Notify.GOLD)
		end
		Notify.effect(player, "Daily", { day = data.streakDay })
	end
end

return RewardService
