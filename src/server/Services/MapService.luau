--!strict
-- MapService.luau
-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  Genera un ESQUELETO editable del mapa (lobby + parcelas en        ║
-- ║  cuadrícula + suelo compacto + bordes). NO se ejecuta en Play.     ║
-- ║                                                                    ║
-- ║  Ejecútalo en la BARRA DE COMANDOS (modo Edición):                ║
-- ║    require(game.ServerScriptService.Server.Services.MapService)   ║
-- ║        .buildEditable()                                            ║
-- ║                                                                    ║
-- ║  Regenera Workspace/Map y los bordes; redimensiona el Baseplate    ║
-- ║  para que la zona no sea gigante. Lo que pongas en Workspace       ║
-- ║  FUERA de "Map"/"Borders" se conserva.                            ║
-- ╚══════════════════════════════════════════════════════════════════╝

local Workspace         = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)

local MapService = {}

-- ── Parámetros de la cuadrícula (ajústalos a gusto) ─────────────────
local PLOT_HEIGHT  = 3
local LOBBY_HEIGHT = 3
local LOBBY_SIZE   = 44
local GAP          = 14   -- separación entre parcelas
local COLS         = 4    -- columnas de la cuadrícula
local MARGIN       = 26   -- margen del suelo alrededor
local BORDER_H     = 8    -- alto del borde
local BORDER_T     = 3    -- grosor del borde

local function make(class: string, props: { [string]: any }): any
	local inst = Instance.new(class)
	for k, v in props do
		(inst :: any)[k] = v
	end
	return inst
end

local PLOT_COLORS = {
	Color3.fromRGB(120, 175, 95),
	Color3.fromRGB(95, 150, 80),
}

-- ── Geometría (todo derivado de los parámetros) ─────────────────────
local stepX = GameConfig.PlotSize.X + GAP
local stepZ = GameConfig.PlotSize.Z + GAP
local ROWS  = math.ceil(GameConfig.MaxPlots / COLS)
local firstRowZ = LOBBY_SIZE / 2 + 30   -- las parcelas empiezan tras el lobby

local function plotPosition(plotId: number, groundY: number): Vector3
	local i = plotId - 1
	local col = i % COLS
	local row = math.floor(i / COLS)
	local x = (col - (COLS - 1) / 2) * stepX
	local z = firstRowZ + row * stepZ
	return Vector3.new(x, groundY + PLOT_HEIGHT / 2, z)
end

-- Dimensiones del suelo que contiene todo.
local gridHalfW = ((COLS - 1) * stepX) / 2 + GameConfig.PlotSize.X / 2
local zFront = -LOBBY_SIZE / 2
local zBack  = firstRowZ + (ROWS - 1) * stepZ + GameConfig.PlotSize.Z / 2
local islandW = gridHalfW * 2 + MARGIN * 2
local islandD = (zBack - zFront) + MARGIN * 2
local islandCZ = (zFront + zBack) / 2

-- ── Construcción ────────────────────────────────────────────────────

-- Redimensiona el Baseplate para que sea una isla compacta. Devuelve groundY.
local function shapeGround(): number
	local bp = Workspace:FindFirstChild("Baseplate")
	if bp and bp:IsA("BasePart") then
		bp.Anchored = true
		bp.Size = Vector3.new(islandW, 4, islandD)
		bp.Position = Vector3.new(0, -2, islandCZ)
		bp.Color = Color3.fromRGB(85, 135, 75)
		bp.Material = Enum.Material.Grass
		return bp.Position.Y + bp.Size.Y / 2
	end
	-- Si no hay Baseplate, creamos una isla.
	local island = make("Part", {
		Name = "Island", Anchored = true,
		Size = Vector3.new(islandW, 4, islandD),
		Position = Vector3.new(0, -2, islandCZ),
		Color = Color3.fromRGB(85, 135, 75), Material = Enum.Material.Grass,
		Parent = Workspace,
	})
	return island.Position.Y + island.Size.Y / 2
end

-- Bordes (4 muros) alrededor de la isla.
local function buildBorders(groundY: number)
	local old = Workspace:FindFirstChild("Borders")
	if old then old:Destroy() end
	local folder = make("Model", { Name = "Borders", Parent = Workspace })

	local halfW, halfD = islandW / 2, islandD / 2
	local y = groundY + BORDER_H / 2
	local color = Color3.fromRGB(110, 95, 80)

	local walls = {
		{ Size = Vector3.new(BORDER_T, BORDER_H, islandD), Pos = Vector3.new(-halfW, y, islandCZ) }, -- izq
		{ Size = Vector3.new(BORDER_T, BORDER_H, islandD), Pos = Vector3.new(halfW, y, islandCZ) },  -- der
		{ Size = Vector3.new(islandW, BORDER_H, BORDER_T), Pos = Vector3.new(0, y, islandCZ - halfD) }, -- frente
		{ Size = Vector3.new(islandW, BORDER_H, BORDER_T), Pos = Vector3.new(0, y, islandCZ + halfD) }, -- fondo
	}
	for _, w in walls do
		make("Part", { Anchored = true, Size = w.Size, Position = w.Pos, Color = color, Material = Enum.Material.WoodPlanks, Parent = folder })
	end
end

local function buildLobby(parent: Instance, groundY: number)
	make("Part", {
		Name = "Lobby", Anchored = true,
		Size = Vector3.new(LOBBY_SIZE, LOBBY_HEIGHT, LOBBY_SIZE),
		Position = Vector3.new(0, groundY + LOBBY_HEIGHT / 2, 0),
		Color = Color3.fromRGB(95, 95, 115), Material = Enum.Material.SmoothPlastic, Parent = parent,
	})
	make("SpawnLocation", {
		Name = "LobbySpawn", Anchored = true, Size = Vector3.new(8, 1, 8),
		Position = Vector3.new(0, groundY + LOBBY_HEIGHT + 0.5, 0),
		Color = Color3.fromRGB(70, 130, 200), Neutral = true, Duration = 0, Parent = parent,
	})
end

local function buildPlot(parent: Instance, plotId: number, groundY: number)
	local pos = plotPosition(plotId, groundY)
	local model = make("Model", { Name = "Plot" .. plotId, Parent = parent })

	local base = make("Part", {
		Name = "Base", Anchored = true,
		Size = Vector3.new(GameConfig.PlotSize.X, PLOT_HEIGHT, GameConfig.PlotSize.Z),
		Position = pos, Color = PLOT_COLORS[((plotId - 1) % #PLOT_COLORS) + 1],
		Material = Enum.Material.Grass, Parent = model,
	})
	model.PrimaryPart = base

	local sign = make("Part", {
		Name = "Sign", Anchored = true, Size = Vector3.new(1.5, 8, 1.5),
		Position = Vector3.new(pos.X - GameConfig.PlotSize.X / 2 + 2, groundY + PLOT_HEIGHT + 4, pos.Z - GameConfig.PlotSize.Z / 2 + 2),
		Color = Color3.fromRGB(90, 65, 45), Material = Enum.Material.Wood, Parent = model,
	})
	local bb = make("BillboardGui", { Name = "Label", Size = UDim2.new(0, 200, 0, 50), StudsOffset = Vector3.new(0, 3, 0), AlwaysOnTop = true, Parent = sign })
	make("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "Parcela " .. plotId,
		TextColor3 = Color3.fromRGB(255, 255, 255), TextStrokeTransparency = 0.3,
		Font = Enum.Font.GothamBold, TextScaled = true, Parent = bb,
	})

	-- Carpeta OBLIGATORIA para los animales. No la borres.
	make("Folder", { Name = "Animals", Parent = model })
end

-- Genera todo el esqueleto. EJECUTAR en la barra de comandos (Edición).
function MapService.buildEditable()
	local oldMap = Workspace:FindFirstChild("Map")
	if oldMap then oldMap:Destroy() end

	local groundY = shapeGround()
	buildBorders(groundY)

	local mapFolder = make("Folder", { Name = "Map", Parent = Workspace })
	buildLobby(mapFolder, groundY)
	local plotsFolder = make("Folder", { Name = "Plots", Parent = mapFolder })
	for i = 1, GameConfig.MaxPlots do
		buildPlot(plotsFolder, i, groundY)
	end

	print(string.format("[Map] ✅ Mapa regenerado: %d parcelas en cuadrícula %d×%d, suelo %d×%d con bordes. GUARDA el lugar.",
		GameConfig.MaxPlots, COLS, ROWS, math.floor(islandW), math.floor(islandD)))
end

-- Crea SOLO un cartel grande "TRADING ZONE" (no toca el resto del mapa).
-- Ejecutar en la barra de comandos (Edición):
--   require(game.ServerScriptService.Server.Services.MapService).buildTradingSign()
-- Aparece en el centro; muévelo donde quieras y GUARDA el lugar.
function MapService.buildTradingSign()
	local old = Workspace:FindFirstChild("TradingSign")
	if old then old:Destroy() end

	-- Altura del suelo (lee el Baseplate si existe).
	local groundY = 0
	local bp = Workspace:FindFirstChild("Baseplate")
	if bp and bp:IsA("BasePart") then
		groundY = bp.Position.Y + bp.Size.Y / 2
	end

	local model = make("Model", { Name = "TradingSign", Parent = Workspace })

	-- Dos postes.
	for _, x in { -9, 9 } do
		make("Part", {
			Name = "Post", Anchored = true, Size = Vector3.new(1.2, 12, 1.2),
			Position = Vector3.new(x, groundY + 6, 0),
			Color = Color3.fromRGB(90, 65, 45), Material = Enum.Material.Wood, Parent = model,
		})
	end

	-- Tablero.
	local board = make("Part", {
		Name = "Board", Anchored = true, Size = Vector3.new(22, 6, 0.6),
		Position = Vector3.new(0, groundY + 13, 0),
		Color = Color3.fromRGB(35, 30, 45), Material = Enum.Material.SmoothPlastic, Parent = model,
	})
	model.PrimaryPart = board

	-- Texto en ambas caras para que se lea desde los dos lados.
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local sg = make("SurfaceGui", {
			Name = "Text_" .. face.Name, Face = face,
			CanvasSize = Vector2.new(440, 120), Parent = board,
		})
		make("TextLabel", {
			Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
			Text = "🤝 TRADING ZONE", TextColor3 = Color3.fromRGB(255, 215, 0),
			Font = Enum.Font.GothamBlack, TextScaled = true,
			TextStrokeTransparency = 0.2, Parent = sg,
		})
	end

	print("[Map] ✅ Cartel 'TRADING ZONE' creado en el centro. Muévelo y GUARDA el lugar.")
end

return MapService
