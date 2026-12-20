-- Small helpers for sending messages to players.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared").Remotes)

local Notify = {}

Notify.GOOD = Color3.fromRGB(120, 255, 150)
Notify.BAD = Color3.fromRGB(255, 110, 110)
Notify.INFO = Color3.fromRGB(200, 220, 255)
Notify.GOLD = Color3.fromRGB(255, 215, 80)

function Notify.player(player, text, color)
	Remotes.Notify:FireClient(player, text, color or Notify.INFO)
end

function Notify.all(text, color)
	Remotes.Notify:FireAllClients(text, color or Notify.INFO)
end

function Notify.allExcept(except, text, color)
	for _, player in Players:GetPlayers() do
		if player ~= except then
			Remotes.Notify:FireClient(player, text, color or Notify.INFO)
		end
	end
end

-- Big on-screen moments: "Shower", "RareCatch", "Constellation", "Daily"...
function Notify.effect(player, kind, payload)
	if player then
		Remotes.Effect:FireClient(player, kind, payload)
	else
		Remotes.Effect:FireAllClients(kind, payload)
	end
end

return Notify
