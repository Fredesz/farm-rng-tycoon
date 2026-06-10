--!strict
-- AnimalRenderer.luau
-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  Coloca y quita los MODELOS de animales en la parcela del jugador.║
-- ║  Distribuye en cuadrícula 10×10 y reconstruye al entrar (los      ║
-- ║  datos persisten, pero el mundo se crea de cero cada sesión).     ║
-- ║  Arrancar después de MapService (necesita las parcelas físicas).  ║
-- ╚══════════════════════════════════════════════════════════════════╝

local Players           = game:GetService("Players")
local Workspace         = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types             = require(ReplicatedStorage.Shared.Types)
local AnimalModelBuilder = require(ReplicatedStorage.Shared.Visual.AnimalModelBuilder)

local DataService = require(script.Parent.DataService)
local PlotService = require(script.Parent.PlotService)

local AnimalRenderer = {}

local GRID = 10        -- 10×10 = 100 celdas (coincide con MaxAnimalsPerPlot)
local CELL = 5         -- separación entre animales (studs)

-- Recuerda la parcela de cada jugador para poder limpiar al salir
-- sin depender del orden de eventos con PlotService.
local playerPlot: { [number]: number } = {}

-- ── Helpers de localización ─────────────────────────────────────────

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

-- Devuelve el centro de la cara superior de la parcela.
local function getPlotTop(plotId: number): Vector3?
	local plot = getPlotModel(plotId)
	local base = plot and plot:FindFirstChild("Base")
	if base and base:IsA("BasePart") then
		return base.Position + Vector3.new(0, base.Size.Y / 2, 0)
	end
	return nil
end

-- Convierte un índice de celda (0..99) a una posición sobre la parcela.
local function cellToCFrame(top: Vector3, cell: number): CFrame
	local col = cell % GRID
	local row = math.floor(cell / GRID)
	local ox = (col - (GRID - 1) / 2) * CELL
	local oz = (row - (GRID - 1) / 2) * CELL
	return CFrame.new(top.X + ox, top.Y, top.Z + oz)
end

-- Busca la primera celda libre en la carpeta (lee el atributo "cell").
local function firstFreeCell(folder: Folder): number
	local used: { [number]: boolean } = {}
	for _, child in folder:GetChildren() do
		local c = child:GetAttribute("cell")
		if typeof(c) == "number" then
			used[c] = true
		end
	end
	local cell = 0
	while used[cell] and cell < GRID * GRID do
		cell += 1
	end
	return cell
end

-- ── Spawn / remove de un modelo ─────────────────────────────────────

local function spawnInto(folder: Folder, top: Vector3, animal: Types.AnimalInstance)
	local cell = firstFreeCell(folder)
	local cframe = cellToCFrame(top, cell)
	local model = AnimalModelBuilder.build(animal.speciesId, animal.rarityId, cframe)
	model.Name = animal.uid
	model:SetAttribute("cell", cell)
	model:SetAttribute("uid", animal.uid)
	model.Parent = folder
end

-- ── API pública ─────────────────────────────────────────────────────

-- Renderiza un animal recién colocado en la parcela del jugador.
function AnimalRenderer.spawnAnimal(player: Player, animal: Types.AnimalInstance)
	local plotId = PlotService.getPlotId(player)
	if not plotId then return end
	local folder = getAnimalsFolder(plotId)
	local top = getPlotTop(plotId)
	if not folder or not top then return end
	spawnInto(folder, top, animal)
end

-- Quita el modelo de un animal (al vender o retirar).
function AnimalRenderer.removeAnimal(player: Player, uid: string)
	local plotId = PlotService.getPlotId(player)
	if not plotId then return end
	local folder = getAnimalsFolder(plotId)
	if not folder then return end
	local model = folder:FindFirstChild(uid)
	if model then model:Destroy() end
end

-- Reconstruye TODOS los animales colocados del jugador (al entrar).
function AnimalRenderer.rebuildPlayer(player: Player)
	local plotId = PlotService.getPlotId(player)
	if not plotId then return end
	playerPlot[player.UserId] = plotId

	local folder = getAnimalsFolder(plotId)
	local top = getPlotTop(plotId)
	if not folder or not top then return end

	folder:ClearAllChildren() -- por si la parcela tenía restos del dueño anterior

	local profile = DataService.get(player)
	if not profile then return end
	for _, animal in profile.inventory do
		if animal.placedAt ~= nil then
			spawnInto(folder, top, animal)
		end
	end
end

function AnimalRenderer.start()
	Players.PlayerAdded:Connect(function(player)
		-- Esperar perfil + parcela asignada antes de reconstruir.
		local plotId
		repeat
			plotId = PlotService.getPlotId(player)
			task.wait()
		until plotId and DataService.get(player)
		AnimalRenderer.rebuildPlayer(player)
	end)

	for _, p in Players:GetPlayers() do
		task.spawn(function()
			local plotId
			repeat plotId = PlotService.getPlotId(p); task.wait() until plotId and DataService.get(p)
			AnimalRenderer.rebuildPlayer(p)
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

	print("[Render] AnimalRenderer iniciado. ✅")
end

return AnimalRenderer
