--!strict
-- RNGService.luau
-- Motor RNG AUTORITATIVO. Solo el servidor llama esto.
-- Decide qué especie y qué rareza salen en cada tirada.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Animals  = require(ReplicatedStorage.Shared.Config.Animals)
local Types    = require(ReplicatedStorage.Shared.Types)

local RNGService = {}

local rng = Random.new()
local uidCounter = 0

-- Genera un uid único para cada AnimalInstance.
local function newUid(): string
	uidCounter += 1
	return string.format("a_%d_%d", os.time(), uidCounter)
end

-- Peso efectivo de una rareza dado un factor de suerte.
-- La rareza base (índice 1, la más común) no se multiplica; las demás sí,
-- así "luck = 2" duplica la probabilidad relativa de sacar algo no-común.
local function effectiveWeight(index: number, rarity: Types.Rarity, luck: number): number
	return if index == 1 then rarity.weight else rarity.weight * luck
end

-- Selección por peso ("ruleta"): peso mayor = más común.
local function rollRarity(luck: number): string
	local total = 0
	for i, rarity in Rarities.List do
		total += effectiveWeight(i, rarity, luck)
	end

	local pick = rng:NextNumber(0, total)
	local cursor = 0
	for i, rarity in Rarities.List do
		cursor += effectiveWeight(i, rarity, luck)
		if pick < cursor then
			return rarity.id
		end
	end
	return Rarities.List[#Rarities.List].id
end

-- Elige una especie al azar (probabilidad uniforme entre todas las especies).
local function rollSpecies(): string
	local list = Animals.List
	local idx  = rng:NextInteger(1, #list)
	return list[idx].id
end

-- Tirada completa: devuelve una nueva AnimalInstance lista para el inventario.
-- `luck` (opcional, por defecto 1) sube la probabilidad de rarezas no-comunes.
function RNGService.roll(luck: number?): Types.AnimalInstance
	return {
		uid       = newUid(),
		speciesId = rollSpecies(),
		rarityId  = rollRarity(luck or 1),
		placedAt  = nil,
	}
end

-- SOLO PRUEBAS: fuerza una rareza concreta (especie aleatoria).
function RNGService.rollForced(rarityId: string): Types.AnimalInstance
	return {
		uid       = newUid(),
		speciesId = rollSpecies(),
		rarityId  = rarityId,
		placedAt  = nil,
	}
end

return RNGService
