--!strict
-- Config/Rebirth.luau
-- Parámetros del sistema de renacimiento (rebirth).

local Rebirth = {}

-- Coste del primer renacimiento (en dinero).
Rebirth.BaseCost = 10000

-- Cada renacimiento multiplica el coste por este factor.
-- Con 2: 10K, 20K, 40K, 80K... (cada vez más caro).
Rebirth.CostGrowth = 2

-- Suerte permanente que añade CADA renacimiento.
-- La suerte base es 1. Con 0.5: rb1 = x1.5, rb2 = x2.0, rb3 = x2.5...
Rebirth.LuckPerLevel = 0.5

-- Coste del renacimiento número `rebirths` (0 = el primero).
function Rebirth.costFor(rebirths: number): number
	return math.floor(Rebirth.BaseCost * (Rebirth.CostGrowth ^ rebirths))
end

-- Suerte permanente acumulada con `rebirths` renacimientos.
function Rebirth.luckFor(rebirths: number): number
	return 1 + rebirths * Rebirth.LuckPerLevel
end

return Rebirth
