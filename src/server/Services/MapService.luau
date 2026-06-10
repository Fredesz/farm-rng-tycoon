--!strict
-- MapService.luau
-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  Construye el mundo por código: lobby + 8 parcelas + spawn.       ║
-- ║  Reutiliza las posiciones que calcula PlotService (1 sola fuente).║
-- ║  IMPORTANTE: arrancar SIEMPRE después de PlotService.start().     ║
-- ╚══════════════════════════════════════════════════════════════════╝

local Workspace         = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig  = require(ReplicatedStorage.Shared.Config.GameConfig)
local PlotService = require(script.Parent.PlotService)

local MapService = {}

-- Altura (grosor) de las plataformas para que sean claramente visibles.
local PLOT_HEIGHT  = 3
local LOBBY_HEIGHT = 3

-- Helper para crear instancias con propiedades.
local function make(class: string, props: { [string]: any }): any
	local inst = Instance.new(class)
	for k, v in props do
		(inst :: any)[k] = v
	end
	return inst
end

-- Colores alternos para distinguir parcelas vecinas.
local PLOT_COLORS = {
	Color3.fromRGB(120, 175, 95),
	Color3.fromRGB(95, 150, 80),
}

-- Detecta la altura de la cara superior del suelo (Baseplate) para apoyar
-- el mapa encima, sea cual sea su grosor.
local function getGroundTopY(): number
	local bp = Workspace:FindFirstChild("Baseplate")
	if bp and bp:IsA("BasePart") then
		return bp.Position.Y + bp.Size.Y / 2
	end
	return 0
end

-- ── Lobby central ──────────────────────────────────────────────────
local function buildLobby(parent: Instance, groundY: number)
	local lobbyY = groundY + LOBBY_HEIGHT / 2
	make("Part", {
		Name        = "Lobby",
		Anchored    = true,
		Size        = Vector3.new(50, LOBBY_HEIGHT, 50),
		Position    = Vector3.new(GameConfig.LobbyPosition.X, lobbyY, GameConfig.LobbyPosition.Z),
		Color       = Color3.fromRGB(95, 95, 115),
		Material    = Enum.Material.SmoothPlastic,
		TopSurface  = Enum.SurfaceType.Smooth,
		Parent      = parent,
	})

	make("SpawnLocation", {
		Name      = "LobbySpawn",
		Anchored  = true,
		Size      = Vector3.new(8, 1, 8),
		Position  = Vector3.new(GameConfig.LobbyPosition.X, groundY + LOBBY_HEIGHT + 0.5, GameConfig.LobbyPosition.Z),
		Color     = Color3.fromRGB(70, 130, 200),
		Neutral   = true,
		Duration  = 0,
		Parent    = parent,
	})
end

-- ── Una parcela ────────────────────────────────────────────────────
local function buildPlot(parent: Instance, plotId: number, cframe: CFrame, groundY: number)
	local pos = cframe.Position
	local baseY = groundY + PLOT_HEIGHT / 2
	local model = make("Model", { Name = "Plot" .. plotId, Parent = parent })

	local base = make("Part", {
		Name       = "Base",
		Anchored   = true,
		Size       = Vector3.new(GameConfig.PlotSize.X, PLOT_HEIGHT, GameConfig.PlotSize.Z),
		Position   = Vector3.new(pos.X, baseY, pos.Z),
		Color      = PLOT_COLORS[((plotId - 1) % #PLOT_COLORS) + 1],
		Material   = Enum.Material.Grass,
		TopSurface = Enum.SurfaceType.Smooth,
		Parent     = model,
	})
	model.PrimaryPart = base

	-- Poste con letrero en una esquina.
	local signHeight = 8
	local sign = make("Part", {
		Name     = "Sign",
		Anchored = true,
		Size     = Vector3.new(1.5, signHeight, 1.5),
		Position = Vector3.new(
			pos.X - GameConfig.PlotSize.X / 2 + 2,
			groundY + PLOT_HEIGHT + signHeight / 2,
			pos.Z - GameConfig.PlotSize.Z / 2 + 2
		),
		Color    = Color3.fromRGB(90, 65, 45),
		Material = Enum.Material.Wood,
		Parent   = model,
	})

	local billboard = make("BillboardGui", {
		Name        = "Label",
		Size        = UDim2.new(0, 200, 0, 50),
		StudsOffset = Vector3.new(0, 3, 0),
		AlwaysOnTop = true,
		Parent      = sign,
	})
	make("TextLabel", {
		Size                   = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text                   = "Parcela " .. plotId,
		TextColor3             = Color3.fromRGB(255, 255, 255),
		TextStrokeTransparency = 0.3,
		Font                   = Enum.Font.GothamBold,
		TextScaled             = true,
		Parent                 = billboard,
	})

	-- Carpeta donde aparecerán los animales de esta parcela (fase siguiente).
	make("Folder", { Name = "Animals", Parent = model })
end

function MapService.start()
	-- Limpiar un mapa previo (por si Studio reinicia el script).
	local old = Workspace:FindFirstChild("Map")
	if old then old:Destroy() end

	local groundY = getGroundTopY()
	local mapFolder = make("Folder", { Name = "Map", Parent = Workspace })

	buildLobby(mapFolder, groundY)

	local plotsFolder = make("Folder", { Name = "Plots", Parent = mapFolder })
	for i = 1, GameConfig.MaxPlots do
		local cf = PlotService.getPlotCFrame(i)
		if cf then
			buildPlot(plotsFolder, i, cf, groundY)
		end
	end

	print(string.format("[Map] Mapa construido sobre Y=%.1f: lobby + %d parcelas. ✅", groundY, GameConfig.MaxPlots))
end

return MapService
