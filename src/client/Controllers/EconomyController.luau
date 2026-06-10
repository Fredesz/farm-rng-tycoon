--!strict
-- EconomyController.luau — escucha actualizaciones de dinero.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local EconomyController = {}

EconomyController.OnEconomyUpdate = Remotes.get(Remotes.Names.EconomyUpdate).OnClientEvent

return EconomyController
