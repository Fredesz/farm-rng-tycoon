--!strict
-- PlotController.luau — recibe la parcela asignada y gestiona el renderizado.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local PlotController = {}

PlotController.OnPlotAssigned   = Remotes.get(Remotes.Names.PlotAssigned).OnClientEvent
PlotController.OnInventoryUpdate = Remotes.get(Remotes.Names.InventoryUpdate).OnClientEvent
PlotController.OnAnimalPlaced   = Remotes.get(Remotes.Names.AnimalPlaced).OnClientEvent
PlotController.OnAnimalRemoved  = Remotes.get(Remotes.Names.AnimalRemoved).OnClientEvent

function PlotController.requestEquip(uid: string)
	Remotes.get(Remotes.Names.EquipAnimal):FireServer(uid)
end

function PlotController.requestUnequip(uid: string)
	Remotes.get(Remotes.Names.UnequipAnimal):FireServer(uid)
end

function PlotController.requestSell(uid: string)
	Remotes.get(Remotes.Names.SellAnimal):FireServer(uid)
end

function PlotController.requestSellGroup(speciesId: string, rarityId: string)
	Remotes.get(Remotes.Names.SellGroup):FireServer({ speciesId = speciesId, rarityId = rarityId })
end

return PlotController
