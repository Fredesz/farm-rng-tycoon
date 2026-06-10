--!strict
-- Config/Rarities.luau
-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  FUENTE ÚNICA de rarezas, pesos y multiplicadores de producción.  ║
-- ║  Añadir una rareza = agregar UN bloque aquí. Nada más.            ║
-- ╚══════════════════════════════════════════════════════════════════╝
--
-- CÓMO AÑADIR UNA RAREZA:
--   1. Añade un bloque { ... } a la tabla List (en el orden deseado).
--   2. Ajusta el weight y el productionMultiplier.
--   3. Listo. AnimalService, RNGService, UI y efectos lo recogen solos.
--
-- PROBABILIDADES (weight / suma_total):
--   La suma actual de los 6 pesos es 1_101_111.
--   Mythic → 1 / 1_101_111 ≈ 0.000091% (≈1 entre 1.1M tiradas)

local Types = require(script.Parent.Parent.Types)

local Rarities = {}

Rarities.List = {
	{
		id                 = "Common",
		weight             = 1_000_000,
		productionMultiplier = 1,
		color              = Color3.fromRGB(180, 180, 180),
		displayName        = "Common",
	},
	{
		id                 = "Uncommon",
		weight             = 100_000,
		productionMultiplier = 2,
		color              = Color3.fromRGB(80, 200, 120),
		displayName        = "Uncommon",
	},
	{
		id                 = "Rare",
		weight             = 10_000,
		productionMultiplier = 4,
		color              = Color3.fromRGB(60, 130, 240),
		displayName        = "Rare",
	},
	{
		id                 = "Epic",
		weight             = 1_000,
		productionMultiplier = 8,
		color              = Color3.fromRGB(160, 80, 230),
		displayName        = "Epic",
	},
	{
		id                 = "Legendary",
		weight             = 100,
		productionMultiplier = 20,
		color              = Color3.fromRGB(255, 165, 0),
		displayName        = "Legendary",
	},
	{
		id                 = "Mythic",
		weight             = 1,
		productionMultiplier = 100,
		color              = Color3.fromRGB(255, 50, 50),
		displayName        = "Mythic",
	},
} :: { Types.Rarity }

-- ── Helpers (no editar) ────────────────────────────────────────────

local _byId: { [string]: Types.Rarity } = {}
local _totalWeight = 0

for _, r in Rarities.List do
	assert(_byId[r.id] == nil, "[Rarities] ID duplicado: " .. r.id)
	_byId[r.id] = r
	_totalWeight += r.weight
end

function Rarities.getById(id: string): Types.Rarity?
	return _byId[id]
end

function Rarities.getTotalWeight(): number
	return _totalWeight
end

function Rarities.getChance(id: string): number
	local r = _byId[id]
	return if r then r.weight / _totalWeight else 0
end

function Rarities.exists(id: string): boolean
	return _byId[id] ~= nil
end

-- Devuelve el multiplicador de producción (1 si no existe).
function Rarities.getMultiplier(id: string): number
	local r = _byId[id]
	return if r then r.productionMultiplier else 1
end

return Rarities
