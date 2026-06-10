--!strict
-- AnimalRenderer.luau
-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  Renderiza los animales de cada parcela AGRUPADOS por especie+    ║
-- ║  rareza: un solo modelo por grupo con un cartel "xN" encima.      ║
-- ║  Así la isla no se llena aunque tengas cientos de animales.       ║
-- ║  Posiciones FIJAS por grupo (estables entre sesiones).            ║
-- ╚══════════════════════════════════════════════════════════════════╝

local Players           = game:GetService("Players")
local Workspace         = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Animals            = require(ReplicatedStorage.Shared.Config.Animals)
local Rarities           = require(ReplicatedStorage.Shared.Config.Rarities)
local AnimalModelBuilder = require(ReplicatedStorage.Shared.Visual.AnimalModelBuilder)

local DataService = require(script.Parent.DataService)
local PlotService = require(script.Parent.PlotService)

local AnimalRenderer = {}

local GRID = 6   -- columnas de la cuadrícula de grupos
local CELL = 9   -- separación entre grupos (studs)

local playerPlot: { [number]: number } = {}

-- Celda fija para cada grupo "especie_rareza" (posiciones estables).
local groupCell: { [string]: number } = {}
do
	local idx = 0
	for _, sp in Animals.List do
		for _, r in Rarities.List do
			groupCell[sp.id .. "_" .. r.id] = idx
			idx += 1
		end
	end
end

-- ── Localización ────────────────────────────────────────────────────

local function getPlotModel(plotId: number): Model?
	local map = Workspace:FindFirstChild("Map")
	local plots = map and map:FindFirstChild("Plots")
	local plot = plots and plots:FindFirstChild("Plot" .. plotId)
	return plot :: Model?
end

local function getAnimalsFolder(plotId: number): Folder?
	local plot = getPlotModel(plotId)
	local folder = plot and plot:FindFirstChild("Animals")
	return folder :: Folder?
end

local function getPlotTop(plotId: number): Vector3?
	local plot = getPlotModel(plotId)
	local base = plot and plot:FindFirstChild("Base")
	if base and base:IsA("BasePart") then
		return base.Position + Vector3.new(0, base.Size.Y / 2, 0)
	end
	return nil
end

local function cellToCFrame(top: Vector3, cell: number): CFrame
	local col = cell % GRID
	local row = math.floor(cell / GRID)
	local ox = (col - (GRID - 1) / 2) * CELL
	local oz = (row - 1) * CELL
	return CFrame.new(top.X + ox, top.Y, top.Z + oz)
end

local function parseKey(key: string): (string, string)
	local us = string.find(key, "_") :: number
	return string.sub(key, 1, us - 1), string.sub(key, us + 1)
end

-- ── Cartel contador ─────────────────────────────────────────────────

local function makeCounter(model: Model, count: number)
	local pp = model.PrimaryPart
	if not pp then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "Counter"
	bb.Size = UDim2.new(0, 90, 0, 34)
	bb.StudsOffset = Vector3.new(0, 4.5, 0)
	bb.AlwaysOnTop = true
	bb.Parent = pp

	local lbl = Instance.new("TextLabel")
	lbl.Name = "Count"
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	lbl.TextStrokeTransparency = 0.25
	lbl.Text = "x" .. count
	lbl.Parent = bb
end

local function setCounter(model: Model, count: number)
	local pp = model.PrimaryPart
	local bb = pp and pp:FindFirstChild("Counter")
	local lbl = bb and bb:FindFirstChild("Count")
	if lbl and lbl:IsA("TextLabel") then
		lbl.Text = "x" .. count
	end
end

-- ── Sincronización (núcleo) ─────────────────────────────────────────

-- Ajusta los modelos de la parcela para que coincidan con el inventario:
-- un modelo por grupo, con su contador actualizado.
function AnimalRenderer.sync(player: Player)
	local plotId = PlotService.getPlotId(player)
	if not plotId then return end
	playerPlot[player.UserId] = plotId

	local folder = getAnimalsFolder(plotId)
	local top = getPlotTop(plotId)
	local profile = DataService.get(player)
	if not folder or not top or not profile then return end

	-- Contar animales colocados por grupo.
	local counts: { [string]: number } = {}
	for _, a in profile.inventory do
		if a.placedAt ~= nil then
			local key = a.speciesId .. "_" .. a.rarityId
			counts[key] = (counts[key] or 0) + 1
		end
	end

	-- Quitar modelos de grupos que ya no existen.
	for _, m in folder:GetChildren() do
		if m:IsA("Model") and not counts[m.Name] then
			m:Destroy()
		end
	end

	-- Crear o actualizar el modelo de cada grupo.
	for key, count in counts do
		local model = folder:FindFirstChild(key)
		if model and model:IsA("Model") then
			setCounter(model, count)
		else
			local cell = groupCell[key] or 0
			local cframe = cellToCFrame(top, cell)
			local speciesId, rarityId = parseKey(key)
			local m = AnimalModelBuilder.build(speciesId, rarityId, cframe)
			m.Name = key
			makeCounter(m, count)
			m.Parent = folder
		end
	end
end

-- ── API pública (misma firma que antes; todo delega en sync) ────────

function AnimalRenderer.spawnAnimal(player: Player, _animal: any)
	AnimalRenderer.sync(player)
end

function AnimalRenderer.removeAnimal(player: Player, _uid: string)
	AnimalRenderer.sync(player)
end

function AnimalRenderer.rebuildPlayer(player: Player)
	AnimalRenderer.sync(player)
end

function AnimalRenderer.start()
	Players.PlayerAdded:Connect(function(player)
		local plotId
		repeat
			plotId = PlotService.getPlotId(player)
			task.wait()
		until plotId and DataService.get(player)
		AnimalRenderer.sync(player)
	end)

	for _, p in Players:GetPlayers() do
		task.spawn(function()
			local plotId
			repeat plotId = PlotService.getPlotId(p); task.wait() until plotId and DataService.get(p)
			AnimalRenderer.sync(p)
		end)
	end

	Players.PlayerRemoving:Connect(function(player)
		local plotId = playerPlot[player.UserId]
		playerPlot[player.UserId] = nil
		if plotId then
			local folder = getAnimalsFolder(plotId)
			if folder then folder:ClearAllChildren() end
		end
	end)

	print("[Render] AnimalRenderer iniciado (agrupado). ✅")
end

return AnimalRenderer
