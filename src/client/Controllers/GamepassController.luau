--!strict
-- GamepassController.luau — red de gamepasses.

local Players            = game:GetService("Players")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local GamepassController = {}

GamepassController.OnGamepassState = Remotes.get(Remotes.Names.GamepassState).OnClientEvent

-- Lanza el cuadro de compra real de Roblox.
function GamepassController.promptPurchase(passId: number)
	if passId and passId > 0 then
		MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, passId)
	end
end

-- SOLO Studio: pide al servidor simular la compra (para probar efectos).
function GamepassController.debugGrant(key: string)
	Remotes.get(Remotes.Names.GamepassDebugGrant):FireServer(key)
end

return GamepassController
