--!strict
-- AnimalModelBuilder.luau  (ReplicatedStorage/Shared/Visual/AnimalModelBuilder)
-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  Construye modelos 3D low-poly de cada especie, por código.       ║
-- ║  Sin assets externos -> 100% versionado en Rojo/Git.              ║
-- ║  Añade un disco de color según la rareza y un aura para los raros.║
-- ╚══════════════════════════════════════════════════════════════════╝

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)

local AnimalModelBuilder = {}

-- Crea una parte anclada y ligera (sin colisión ni física).
local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored   = true
	p.CanCollide = false
	p.CanQuery   = false
	p.CanTouch   = false
	p.Material   = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

-- ── Modelos por especie (partes relativas a `base`, la cara superior) ─

local function buildChicken(model: Model, base: CFrame): BasePart
	local W = Color3.fromRGB(245, 245, 245)
	local legColor = Color3.fromRGB(230, 170, 40)
	part({ Parent = model, Size = Vector3.new(0.25, 1, 0.25), Color = legColor, CFrame = base * CFrame.new(-0.4, 0.5, 0) })
	part({ Parent = model, Size = Vector3.new(0.25, 1, 0.25), Color = legColor, CFrame = base * CFrame.new(0.4, 0.5, 0) })
	local body = part({ Parent = model, Size = Vector3.new(1.6, 1.5, 2), Color = W, CFrame = base * CFrame.new(0, 1.75, 0) })
	part({ Parent = model, Size = Vector3.new(1, 1, 1), Color = W, CFrame = base * CFrame.new(0, 2.7, 0.6) })
	part({ Parent = model, Size = Vector3.new(0.4, 0.5, 0.5), Color = Color3.fromRGB(220, 50, 50), CFrame = base * CFrame.new(0, 3.3, 0.6) })
	part({ Parent = model, Size = Vector3.new(0.3, 0.3, 0.5), Color = Color3.fromRGB(240, 150, 30), CFrame = base * CFrame.new(0, 2.6, 1.25) })
	return body
end

local function buildSheep(model: Model, base: CFrame): BasePart
	local W = Color3.fromRGB(235, 235, 225)
	local D = Color3.fromRGB(60, 55, 55)
	for _, x in { -0.6, 0.6 } do
		for _, z in { -0.7, 0.7 } do
			part({ Parent = model, Size = Vector3.new(0.3, 1, 0.3), Color = D, CFrame = base * CFrame.new(x, 0.5, z) })
		end
	end
	local body = part({ Parent = model, Size = Vector3.new(2.4, 2, 2.6), Color = W, Material = Enum.Material.Foil, CFrame = base * CFrame.new(0, 2, 0) })
	part({ Parent = model, Size = Vector3.new(0.9, 1, 1.1), Color = D, CFrame = base * CFrame.new(0, 2.1, 1.6) })
	return body
end

local function buildCow(model: Model, base: CFrame): BasePart
	local W = Color3.fromRGB(245, 245, 245)
	local S = Color3.fromRGB(60, 45, 40)
	for _, x in { -0.8, 0.8 } do
		for _, z in { -1.1, 1.1 } do
			part({ Parent = model, Size = Vector3.new(0.45, 1.2, 0.45), Color = S, CFrame = base * CFrame.new(x, 0.6, z) })
		end
	end
	local body = part({ Parent = model, Size = Vector3.new(2.6, 2.2, 3.6), Color = W, CFrame = base * CFrame.new(0, 2.3, 0) })
	part({ Parent = model, Size = Vector3.new(0.9, 0.15, 0.9), Color = S, CFrame = base * CFrame.new(0.6, 3.45, 0.5) })
	part({ Parent = model, Size = Vector3.new(0.7, 0.15, 0.7), Color = S, CFrame = base * CFrame.new(-0.7, 3.4, -0.6) })
	part({ Parent = model, Size = Vector3.new(1.3, 1.3, 1.3), Color = W, CFrame = base * CFrame.new(0, 2.6, 2.2) })
	part({ Parent = model, Size = Vector3.new(0.2, 0.2, 0.6), Color = Color3.fromRGB(230, 220, 200), CFrame = base * CFrame.new(0.4, 3.2, 2.2) })
	part({ Parent = model, Size = Vector3.new(0.2, 0.2, 0.6), Color = Color3.fromRGB(230, 220, 200), CFrame = base * CFrame.new(-0.4, 3.2, 2.2) })
	return body
end

local builders: { [string]: (Model, CFrame) -> BasePart } = {
	Chicken = buildChicken,
	Sheep   = buildSheep,
	Cow     = buildCow,
}

-- ── Construcción principal ──────────────────────────────────────────

-- Construye el modelo de un animal en la posición `base` (cara superior
-- de la parcela, en el centro de la celda asignada).
function AnimalModelBuilder.build(speciesId: string, rarityId: string, base: CFrame): Model
	local model = Instance.new("Model")
	model.Name = speciesId

	local rarity = Rarities.getById(rarityId)
	local rColor = if rarity then rarity.color else Color3.new(1, 1, 1)

	-- Disco de rareza bajo el animal (cilindro neón tumbado).
	part({
		Parent   = model,
		Shape    = Enum.PartType.Cylinder,
		Size     = Vector3.new(0.4, 3.6, 3.6),
		Material = Enum.Material.Neon,
		Color    = rColor,
		CFrame   = base * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
	})

	-- Cuerpo según especie (o un cubo de respaldo si la especie es nueva).
	local builder = builders[speciesId]
	local primary: BasePart
	if builder then
		primary = builder(model, base)
	else
		primary = part({ Parent = model, Size = Vector3.new(2, 2, 2), Color = rColor, CFrame = base * CFrame.new(0, 1, 0) })
	end
	model.PrimaryPart = primary

	-- Aura de luz para rarezas altas (Epic en adelante).
	local rank = 0
	for i, r in Rarities.List do
		if r.id == rarityId then rank = i end
	end
	if rank >= 4 then
		local light = Instance.new("PointLight")
		light.Color = rColor
		light.Brightness = 5
		light.Range = 12
		light.Parent = primary
	end

	return model
end

return AnimalModelBuilder
