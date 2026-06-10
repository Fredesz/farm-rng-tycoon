--!strict
-- AnimalService.luau
-- Coloca y retira animales de la parcela de un jugador.
-- Valida propiedad, límites de parcela y persiste el estado.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy  = require(ReplicatedStorage.Shared.Config.Economy)
local Animals  = require(ReplicatedStorage.Shared.Config.Animals)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Remotes  = require(ReplicatedStorage.Shared.Remotes)
local Types    = require(ReplicatedStorage.Shared.Types)

local DataService       = require(script.Parent.DataService)
local InventoryService  = require(script.Parent.InventoryService)
local PlotService       = require(script.Parent.PlotService)

local AnimalService = {}

-- Precio de venta de un animal = produccion por tick * factor de venta.
local function priceFor(animal: Types.AnimalInstance): number
	local species = Animals.getById(animal.speciesId)
	if not species then return 0 end
	local mult = Rarities.getMultiplier(animal.rarityId)
	return math.floor(species.baseIncome * mult * Economy.SellPriceFactor)
end

-- Precio de venta de un animal (lo usa el auto-sell de gamepasses).
function AnimalService.priceOf(animal: Types.AnimalInstance): number
	return priceFor(animal)
end

-- Cuántos animales tiene el jugador COLOCADOS en su parcela.
function AnimalService.countPlaced(player: Player): number
	local profile = DataService.get(player)
	if not profile then return 0 end
	local n = 0
	for _, a in profile.inventory do
		if a.placedAt ~= nil then n += 1 end
	end
	return n
end

-- ¿La parcela del jugador está llena?
function AnimalService.isPlotFull(player: Player): boolean
	return AnimalService.countPlaced(player) >= Economy.MaxAnimalsPerPlot
end

-- Coloca un animal de inventario en la parcela del jugador.
-- Devuelve (ok, mensaje).
function AnimalService.placeAnimal(player: Player, uid: string): (boolean, string)
	local profile = DataService.get(player)
	if not profile then return false, "Perfil no cargado" end

	-- SEGURIDAD: el jugador debe poseer el animal.
	if not InventoryService.has(player, uid) then
		return false, "No posees ese animal"
	end

	local animal = profile.inventory[uid]
	if animal.placedAt ~= nil then
		return false, "El animal ya está en tu rancho"
	end

	-- Límite de animales en parcela.
	local placed = 0
	for _, a in profile.inventory do
		if a.placedAt ~= nil then placed += 1 end
	end
	if placed >= Economy.MaxAnimalsPerPlot then
		return false, string.format("Límite de %d animales alcanzado", Economy.MaxAnimalsPerPlot)
	end

	animal.placedAt = os.time()

	-- Notificar al cliente.
	Remotes.get(Remotes.Names.AnimalPlaced):FireClient(player, { uid = uid, animal = animal })

	return true, "Animal colocado"
end

-- Retira un animal de la parcela al inventario.
function AnimalService.removeAnimal(player: Player, uid: string): (boolean, string)
	local profile = DataService.get(player)
	if not profile then return false, "Perfil no cargado" end

	if not InventoryService.has(player, uid) then
		return false, "No posees ese animal"
	end

	local animal = profile.inventory[uid]
	if animal.placedAt == nil then
		return false, "El animal no está en el rancho"
	end

	animal.placedAt = nil
	Remotes.get(Remotes.Names.AnimalRemoved):FireClient(player, { uid = uid })

	return true, "Animal retirado"
end

-- Vende un animal: lo elimina del inventario y da dinero.
-- Devuelve (ok, sellPrice).
function AnimalService.sellAnimal(player: Player, uid: string): (boolean, number)
	local profile = DataService.get(player)
	if not profile then return false, 0 end

	if not InventoryService.has(player, uid) then
		return false, 0
	end

	local animal = profile.inventory[uid]
	local price = priceFor(animal)
	InventoryService.remove(player, uid)
	return true, price
end

-- Vende TODOS los animales de una especie+rareza concretas.
-- Devuelve (precioTotal, lista de uids vendidos) para que el llamador
-- pueda quitar los modelos del mundo.
function AnimalService.sellGroup(player: Player, speciesId: string, rarityId: string): (number, { string })
	local profile = DataService.get(player)
	if not profile then return 0, {} end

	local total = 0
	local sold: { string } = {}
	for uid, animal in profile.inventory do
		if animal.speciesId == speciesId and animal.rarityId == rarityId then
			total += priceFor(animal)
			table.insert(sold, uid)
		end
	end
	for _, uid in sold do
		profile.inventory[uid] = nil
	end
	return total, sold
end

return AnimalService
