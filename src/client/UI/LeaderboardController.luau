--!strict
-- LeaderboardController.luau — panel 🏆 con 3 rankings (dinero/animales/rareza).

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared    = ReplicatedStorage:WaitForChild("Shared")
local Config    = Shared:WaitForChild("Config")
local Rarities  = require(Config:WaitForChild("Rarities"))
local Remotes   = require(Shared:WaitForChild("Remotes"))

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local LeaderboardController = {}

local WHITE = Color3.fromRGB(255, 255, 255)
local GOLD  = Color3.fromRGB(255, 215, 0)

-- Últimos datos recibidos del servidor.
local lastData: any = nil
local currentTab = "byMoney"
local isOpen = false

local panel: Frame
local listFrame: ScrollingFrame
local tabButtons: { [string]: TextButton } = {}

local function make(class: string, props: { [string]: any }): any
	local inst = Instance.new(class)
	for k, v in props do
		(inst :: any)[k] = v
	end
	return inst
end

local function rounded(p: Instance, r: number)
	make("UICorner", { CornerRadius = UDim.new(0, r), Parent = p })
end

local function formatMoney(n: number): string
	local a = math.abs(n)
	if a >= 1e9 then return string.format("%.2fB", n / 1e9)
	elseif a >= 1e6 then return string.format("%.2fM", n / 1e6)
	elseif a >= 1e3 then return string.format("%.2fK", n / 1e3)
	else return tostring(math.floor(n)) end
end

-- Devuelve el texto del valor según la pestaña activa.
local function valueText(entry: any): (string, Color3)
	if currentTab == "byMoney" or currentTab == "global" then
		return "💰 " .. formatMoney(entry.money), GOLD
	elseif currentTab == "byAnimals" then
		return "🐾 " .. tostring(entry.animals), WHITE
	else -- byRarity
		local rarity = entry.topRarity and Rarities.getById(entry.topRarity)
		local name = if rarity then rarity.displayName else "—"
		local color = if rarity then rarity.color else WHITE
		return "⭐ " .. name, color
	end
end

local function refresh()
	for _, child in listFrame:GetChildren() do
		if child:IsA("Frame") then child:Destroy() end
	end
	if not lastData then return end

	local entries = lastData[currentTab] or {}
	for i, entry in entries do
		local vText, vColor = valueText(entry)

		local row = make("Frame", {
			Size = UDim2.new(1, 0, 0, 36),
			BackgroundColor3 = if i <= 3 then Color3.fromRGB(50, 45, 30) else Color3.fromRGB(38, 38, 46),
			LayoutOrder = i,
			Parent = listFrame,
		})
		rounded(row, 6)

		make("TextLabel", {
			Size = UDim2.new(0, 36, 1, 0),
			Position = UDim2.new(0, 6, 0, 0),
			BackgroundTransparency = 1,
			Text = "#" .. i,
			TextColor3 = if i <= 3 then GOLD else WHITE,
			Font = Enum.Font.GothamBlack,
			TextSize = 15,
			Parent = row,
		})
		make("TextLabel", {
			Size = UDim2.new(0.5, -40, 1, 0),
			Position = UDim2.new(0, 44, 0, 0),
			BackgroundTransparency = 1,
			Text = entry.name,
			TextColor3 = WHITE,
			Font = Enum.Font.GothamSemibold,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		})
		make("TextLabel", {
			Size = UDim2.new(0.5, -10, 1, 0),
			Position = UDim2.new(0.5, 0, 0, 0),
			BackgroundTransparency = 1,
			Text = vText,
			TextColor3 = vColor,
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = row,
		})
	end
end

local function setTab(tab: string)
	currentTab = tab
	for key, btn in tabButtons do
		btn.BackgroundColor3 = if key == tab then Color3.fromRGB(60, 130, 240) else Color3.fromRGB(50, 50, 60)
	end
	refresh()
end

local function buildUI()
	local screen = make("ScreenGui", {
		Name = "FarmLeaderboard",
		ResetOnSpawn = false,
		Parent = playerGui,
	})

	-- Botón abrir/cerrar (izquierda, bajo el dinero).
	local toggle = make("TextButton", {
		Size = UDim2.new(0, 150, 0, 40),
		Position = UDim2.new(0, 16, 0, 72),
		BackgroundColor3 = Color3.fromRGB(245, 165, 0),
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		Text = "🏆 Ranking",
		Parent = screen,
	})
	rounded(toggle, 10)

	panel = make("Frame", {
		Size = UDim2.new(0, 360, 0, 400),
		Position = UDim2.new(0, 16, 0, 120),
		BackgroundColor3 = Color3.fromRGB(22, 22, 28),
		BackgroundTransparency = 0.05,
		Visible = false,
		Parent = screen,
	})
	rounded(panel, 12)

	-- Fila de pestañas.
	local tabs = {
		{ key = "byMoney", text = "💰" }, { key = "byAnimals", text = "🐾" },
		{ key = "byRarity", text = "⭐" }, { key = "global", text = "🌍 Global" },
	}
	for i, tab in tabs do
		local btn = make("TextButton", {
			Size = UDim2.new(0.24, 0, 0, 34),
			Position = UDim2.new((i - 1) * 0.25, 6, 0, 8),
			BackgroundColor3 = Color3.fromRGB(50, 50, 60),
			TextColor3 = WHITE,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			Text = tab.text,
			Parent = panel,
		})
		rounded(btn, 8)
		btn.Activated:Connect(function() setTab(tab.key) end)
		tabButtons[tab.key] = btn
	end

	listFrame = make("ScrollingFrame", {
		Size = UDim2.new(1, -20, 1, -56),
		Position = UDim2.new(0, 10, 0, 50),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = panel,
	})
	make("UIListLayout", {
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = listFrame,
	})

	toggle.Activated:Connect(function()
		isOpen = not isOpen
		panel.Visible = isOpen
		if isOpen then refresh() end
	end)
end

function LeaderboardController.start()
	buildUI()
	setTab("byMoney")

	Remotes.get(Remotes.Names.LeaderboardUpdate).OnClientEvent:Connect(function(data)
		lastData = data
		if isOpen then refresh() end
	end)

	print("[UI] LeaderboardController iniciado. ✅")
end

return LeaderboardController
