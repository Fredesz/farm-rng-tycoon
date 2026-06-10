--!strict
-- PlotService.luau
-- Gestiona la asignación y liberación de parcelas.
-- Calcula la posición de cada parcela en el mapa y las asigna
-- automáticamente al entrar un jugador.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Remotes    = require(ReplicatedStorage.Shared.Remotes)
local Types      = require(ReplicatedStorage.Shared.Types)

local PlotService = {}

-- Mapa de estado de parcelas: plotId (1..MaxPlots) → userId o nil.
local plotOwners: { [number]: number? } = {}
-- Mapa inverso: userId → plotId.
local playerPlots: { [number]: number } = {}

-- Precalcula los CFrames de las parcelas en una cuadrícula 4×2.
local plotCFrames: { [number]: CFrame } = {}

local function buildPlotLayout()
	local cols = 4
	local spacing = GameConfig.PlotSize.X + GameConfig.PlotSpacing
	local depthSpacing = GameConfig.PlotSize.Z + GameConfig.PlotSpacing
	for i = 1, GameConfig.MaxPlots do
		local col = (i - 1) % cols
		local row = math.floor((i - 1) / cols)
		local x = (col - (cols - 1) / 2) * spacing
		local z = (row + 1) * depthSpacing
		plotCFrames[i] = CFrame.new(x, 0, z)
	end
end

-- Devuelve la primera parcela libre, o nil si están todas ocupadas.
local function findFreePlot(): number?
	for i = 1, GameConfig.MaxPlots do
		if not plotOwners[i] then
			return i
		end
	end
	return nil
end

local function assignPlot(player: Player)
	local plotId = findFreePlot()
	if not plotId then
		warn("[Plot] No hay parcelas libres para " .. player.Name)
		return
	end
	plotOwners[plotId] = player.UserId
	playerPlots[player.UserId] = plotId
	print(string.format("[Plot] Parcela %d asignada a %s", plotId, player.Name))

	local remote = Remotes.get(Remotes.Names.PlotAssigned)
	remote:FireClient(player, {
		plotId = plotId,
		cframe = plotCFrames[plotId],
	} :: Types.PlotPayload)
end

local function releasePlot(player: Player)
	local plotId = playerPlots[player.UserId]
	if not plotId then return end
	plotOwners[plotId] = nil
	playerPlots[player.UserId] = nil
	print(string.format("[Plot] Parcela %d liberada por %s", plotId, player.Name))
end

-- ── API pública ────────────────────────────────────────────────────

function PlotService.getPlotId(player: Player): number?
	return playerPlots[player.UserId]
end

function PlotService.getPlotCFrame(plotId: number): CFrame?
	return plotCFrames[plotId]
end

function PlotService.start()
	buildPlotLayout()

	Players.PlayerAdded:Connect(assignPlot)
	Players.PlayerRemoving:Connect(releasePlot)

	for _, p in Players:GetPlayers() do
		task.spawn(assignPlot, p)
	end

	print("[Plot] PlotService iniciado. ✅")
end

return PlotService
