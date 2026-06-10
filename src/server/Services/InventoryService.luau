--!strict
-- InventoryService.luau
-- Gestiona el inventario de animales de cada jugador.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Animals  = require(ReplicatedStorage.Shared.Config.Animals)
local Types    = require(ReplicatedStorage.Shared.Types)
local DataService = require(script.Parent.DataService)

local InventoryService = {}

-- Añade un AnimalInstance al inventario del jugador.
function InventoryService.add(player: Player, animal: Types.AnimalInstance): boolean
	local profile = DataService.get(player)
	if not profile then return false end
	if not Rarities.exists(animal.rarityId) then
		warn("[Inventory] rareza inválida: " .. animal.rarityId)
		return false
	end
	if not Animals.exists(animal.speciesId) then
		warn("[Inventory] especie inválida: " .. animal.speciesId)
		return false
	end
	profile.inventory[animal.uid] = animal
	return true
end

-- Elimina un animal del inventario. Devuelve el animal o nil.
function InventoryService.remove(player: Player, uid: string): Types.AnimalInstance?
	local profile = DataService.get(player)
	if not profile then return nil end
	local animal = profile.inventory[uid]
	if not animal then return nil end
	profile.inventory[uid] = nil
	return animal
end

-- ¿El jugador posee este uid?
function InventoryService.has(player: Player, uid: string): boolean
	local profile = DataService.get(player)
	return profile ~= nil and profile.inventory[uid] ~= nil
end

-- Devuelve el inventario completo.
function InventoryService.getAll(player: Player): Types.AnimalInventory
	local profile = DataService.get(player)
	return if profile then profile.inventory else {}
end

-- Cuenta cuántos animales hay en el inventario.
function InventoryService.count(player: Player): number
	local n = 0
	for _ in InventoryService.getAll(player) do n += 1 end
	return n
end

return InventoryService
