--!strict
-- RollController.luau — capa de red para tiradas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local RollController = {}

RollController.OnRollResult    = Remotes.get(Remotes.Names.RollResult).OnClientEvent
RollController.OnVisualEffect  = Remotes.get(Remotes.Names.VisualEffect).OnClientEvent
RollController.OnAnnouncement  = Remotes.get(Remotes.Names.GlobalAnnouncement).OnClientEvent

-- forcedRarity es opcional y solo tiene efecto en Studio (pruebas).
function RollController.requestRoll(forcedRarity: string?)
	Remotes.get(Remotes.Names.RollRequest):FireServer(forcedRarity)
end

return RollController
