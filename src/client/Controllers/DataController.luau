--!strict
-- DataController.luau — recibe el estado inicial del jugador (DataLoaded).
-- Guarda el último paquete por si la UI se conecta tarde (anti-carrera).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataController = {}

DataController.OnDataLoaded = Remotes.get(Remotes.Names.DataLoaded).OnClientEvent
DataController.initial = nil :: any

DataController.OnDataLoaded:Connect(function(data)
	DataController.initial = data
end)

return DataController
