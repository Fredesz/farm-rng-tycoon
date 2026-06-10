--!strict
-- HudController.luau — HUD principal: dinero, botón Roll y tarjeta de resultado.
-- El estado local es un ESPEJO del servidor; la verdad vive en el servidor.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")

local Shared    = ReplicatedStorage:WaitForChild("Shared")
local Config    = Shared:WaitForChild("Config")
local Animals   = require(Config:WaitForChild("Animals"))
local Rarities  = require(Config:WaitForChild("Rarities"))
local GameConfig = require(Config:WaitForChild("GameConfig"))

local Controllers      = script.Parent.Parent.Controllers
local RollController    = require(Controllers.RollController)
local EconomyController = require(Controllers.EconomyController)
local DataController     = require(Controllers.DataController)

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local HudController = {}

local WHITE = Color3.fromRGB(255, 255, 255)
local BLUE  = Color3.fromRGB(60, 130, 240)

-- Estado local (espejo).
local money = 0
local totalRolls = 0

-- Referencias UI.
local moneyLabel: TextLabel
local rollButton: TextButton
local resultSpecies: TextLabel
local resultRarity: TextLabel
local resultScale: UIScale
local testLegBtn: TextButton?
local testMythBtn: TextButton?

-- ── Helpers ─────────────────────────────────────────────────────────

local function make(class: string, props: { [string]: any }): any
	local inst = Instance.new(class)
	for k, v in props do
		(inst :: any)[k] = v
	end
	return inst
end

local function rounded(parent: Instance, r: number)
	make("UICorner", { CornerRadius = UDim.new(0, r), Parent = parent })
end

-- Formatea dinero grande: 1500 -> "1.50K", 2_000_000 -> "2.00M".
local function formatMoney(n: number): string
	local a = math.abs(n)
	if a >= 1e9 then return string.format("%.2fB", n / 1e9)
	elseif a >= 1e6 then return string.format("%.2fM", n / 1e6)
	elseif a >= 1e3 then return string.format("%.2fK", n / 1e3)
	else return tostring(math.floor(n)) end
end

-- ── Construcción de la UI ───────────────────────────────────────────

local function buildUI()
	local screen = make("ScreenGui", {
		Name = "FarmHud",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	})

	-- Panel de dinero (arriba izquierda).
	local moneyFrame = make("Frame", {
		Name = "MoneyFrame",
		Size = UDim2.new(0, 220, 0, 48),
		Position = UDim2.new(0, 16, 0, 16),
		BackgroundColor3 = Color3.fromRGB(25, 25, 30),
		BackgroundTransparency = 0.1,
		Parent = screen,
	})
	rounded(moneyFrame, 10)
	moneyLabel = make("TextLabel", {
		Size = UDim2.new(1, -16, 1, 0),
		Position = UDim2.new(0, 12, 0, 0),
		BackgroundTransparency = 1,
		TextColor3 = Color3.fromRGB(255, 215, 0),
		Font = Enum.Font.GothamBlack,
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "💰 0",
		Parent = moneyFrame,
	})

	-- Tarjeta de resultado (centro).
	local resultCard = make("Frame", {
		Name = "ResultCard",
		Size = UDim2.new(0, 360, 0, 120),
		Position = UDim2.new(0.5, -180, 0.3, 0),
		BackgroundTransparency = 1,
		Parent = screen,
	})
	resultScale = make("UIScale", { Scale = 1, Parent = resultCard })

	resultSpecies = make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 60),
		BackgroundTransparency = 1,
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBlack,
		TextSize = 44,
		TextStrokeTransparency = 0.4,
		Text = "",
		Parent = resultCard,
	})
	resultRarity = make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 40),
		Position = UDim2.new(0, 0, 0, 60),
		BackgroundTransparency = 1,
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBold,
		TextSize = 26,
		TextStrokeTransparency = 0.5,
		Text = "",
		Parent = resultCard,
	})

	-- Botón ROLL (abajo centro).
	rollButton = make("TextButton", {
		Name = "RollButton",
		Size = UDim2.new(0, 240, 0, 66),
		Position = UDim2.new(0.5, -120, 1, -96),
		BackgroundColor3 = BLUE,
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBlack,
		TextSize = 28,
		Text = "🎲 ROLL",
		AutoButtonColor = true,
		Parent = screen,
	})
	rounded(rollButton, 14)

	-- Botones de PRUEBA (solo en Studio) para forzar rarezas raras.
	if RunService:IsStudio() then
		testLegBtn = make("TextButton", {
			Name = "TestLegendary",
			Size = UDim2.new(0, 150, 0, 36),
			Position = UDim2.new(0.5, -160, 1, -150),
			BackgroundColor3 = Color3.fromRGB(245, 165, 0),
			TextColor3 = WHITE,
			Font = Enum.Font.GothamBold,
			TextSize = 16,
			Text = "🧪 Legendary",
			Parent = screen,
		})
		rounded(testLegBtn :: Instance, 10)

		testMythBtn = make("TextButton", {
			Name = "TestMythic",
			Size = UDim2.new(0, 150, 0, 36),
			Position = UDim2.new(0.5, 10, 1, -150),
			BackgroundColor3 = Color3.fromRGB(230, 50, 50),
			TextColor3 = WHITE,
			Font = Enum.Font.GothamBold,
			TextSize = 16,
			Text = "🧪 Mythic",
			Parent = screen,
		})
		rounded(testMythBtn :: Instance, 10)
	end
end

-- ── Lógica de UI ────────────────────────────────────────────────────

local function refreshMoney()
	moneyLabel.Text = "💰 " .. formatMoney(money)
end

-- Muestra el resultado de una tirada con su color y un "pop".
local function showResult(speciesId: string, rarityId: string, autoSold: boolean?)
	local species = Animals.getById(speciesId)
	local rarity  = Rarities.getById(rarityId)

	local emoji = if species then species.emoji else "❓"
	local sName = if species then species.displayName else speciesId
	local rName = if rarity then rarity.displayName else rarityId
	local color = if rarity then rarity.color else WHITE

	resultSpecies.Text = emoji .. " " .. sName
	resultRarity.Text  = if autoSold then rName .. "  💰 vendido (parcela llena)" else rName
	resultRarity.TextColor3 = color

	-- Animación de aparición (pop + asentar).
	resultScale.Scale = 1.4
	TweenService:Create(resultScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	}):Play()
end

-- Cooldown visual del botón (espejo del cooldown real del servidor).
local function startButtonCooldown()
	rollButton.AutoButtonColor = false
	rollButton.BackgroundColor3 = Color3.fromRGB(90, 90, 100)
	rollButton.Text = "⏳ ..."
	task.delay(GameConfig.RollCooldownSeconds, function()
		rollButton.AutoButtonColor = true
		rollButton.BackgroundColor3 = BLUE
		rollButton.Text = "🎲 ROLL"
	end)
end

function HudController.start()
	buildUI()

	-- Estado inicial (si ya llegó antes de construir la UI).
	if DataController.initial then
		money = DataController.initial.money or 0
		totalRolls = (DataController.initial.stats and DataController.initial.stats.totalRolls) or 0
	end
	refreshMoney()

	-- Datos iniciales (al entrar).
	DataController.OnDataLoaded:Connect(function(data)
		money = data.money or money
		totalRolls = (data.stats and data.stats.totalRolls) or totalRolls
		refreshMoney()
	end)

	-- Resultado de cada tirada.
	RollController.OnRollResult:Connect(function(data)
		totalRolls = data.totalRolls or totalRolls
		showResult(data.speciesId, data.rarityId, data.autoSold)
	end)

	-- Actualización de dinero (ingresos / ventas).
	EconomyController.OnEconomyUpdate:Connect(function(data)
		money = data.money or money
		refreshMoney()
	end)

	-- Click en ROLL -> pedir tirada al servidor + cooldown visual.
	rollButton.Activated:Connect(function()
		RollController.requestRoll()
		startButtonCooldown()
	end)

	-- Botones de prueba (Studio): fuerzan la rareza indicada.
	if testLegBtn then
		testLegBtn.Activated:Connect(function()
			RollController.requestRoll("Legendary")
			startButtonCooldown()
		end)
	end
	if testMythBtn then
		testMythBtn.Activated:Connect(function()
			RollController.requestRoll("Mythic")
			startButtonCooldown()
		end)
	end

	print("[UI] HudController iniciado. ✅")
end

return HudController
