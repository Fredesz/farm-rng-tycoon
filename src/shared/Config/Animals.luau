--!strict
-- Config/Animals.luau
-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  Catálogo de especies de animales y su producción base.           ║
-- ║  Producción real = baseIncome * rarityMultiplier (por tick).      ║
-- ║  Añadir especie = UN bloque aquí.                                 ║
-- ╚══════════════════════════════════════════════════════════════════╝

local Types = require(script.Parent.Parent.Types)

local Animals = {}

Animals.List = {
	{
		id          = "Chicken",
		displayName = "Chicken",
		baseIncome  = 1,
		emoji       = "🐔",
	},
	{
		id          = "Sheep",
		displayName = "Sheep",
		baseIncome  = 2,
		emoji       = "🐑",
	},
	{
		id          = "Cow",
		displayName = "Cow",
		baseIncome  = 5,
		emoji       = "🐄",
	},
} :: { Types.AnimalSpecies }

-- ── Helpers ────────────────────────────────────────────────────────

local _byId: { [string]: Types.AnimalSpecies } = {}
for _, a in Animals.List do
	assert(_byId[a.id] == nil, "[Animals] ID duplicado: " .. a.id)
	_byId[a.id] = a
end

function Animals.getById(id: string): Types.AnimalSpecies?
	return _byId[id]
end

function Animals.exists(id: string): boolean
	return _byId[id] ~= nil
end

return Animals
