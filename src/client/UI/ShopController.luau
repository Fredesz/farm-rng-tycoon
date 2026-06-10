--!strict
-- ShopController.luau — tienda 🛒 de gamepasses.

local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared      = ReplicatedStorage:WaitForChild("Shared")
local Config      = Shared:WaitForChild("Config")
local Gamepasses  = require(Config:WaitForChild("Gamepasses"))

local GamepassController = require(script.Parent.Parent.Controllers.GamepassController)

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local ShopController = {}

local WHITE = Color3.fromRGB(255, 255, 255)

local ownedState: { [string]: boolean } = {}
local panel: Frame
local listFrame: ScrollingFrame
local isOpen = false

local function make(class: string, props: { [string]: any }): any
	local inst = Instance.new(class)
	for k, v in props do (inst :: any)[k] = v end
	return inst
end
local function rounded(p: Instance, r: number)
	make("UICorner", { CornerRadius = UDim.new(0, r), Parent = p })
end

local function refresh()
	for _, c in listFrame:GetChildren() do
		if c:IsA("Frame") then c:Destroy() end
	end
	for i, key in Gamepasses.order do
		local pass = Gamepasses.passes[key]
		local has = ownedState[key] == true

		local card = make("Frame", {
			Size = UDim2.new(1, 0, 0, 84),
			BackgroundColor3 = if has then Color3.fromRGB(40, 55, 40) else Color3.fromRGB(38, 38, 46),
			LayoutOrder = i, Parent = listFrame,
		})
		rounded(card, 10)

		make("TextLabel", {
			Size = UDim2.new(1, -20, 0, 26), Position = UDim2.new(0, 12, 0, 8),
			BackgroundTransparency = 1, Text = pass.icon .. " " .. pass.name,
			TextColor3 = Color3.fromRGB(255, 215, 0), Font = Enum.Font.GothamBlack, TextSize = 18,
			TextXAlignment = Enum.TextXAlignment.Left, Parent = card,
		})
		make("TextLabel", {
			Size = UDim2.new(1, -20, 0, 20), Position = UDim2.new(0, 12, 0, 34),
			BackgroundTransparency = 1, Text = pass.desc, TextColor3 = Color3.fromRGB(200, 200, 205),
			Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = card,
		})

		if has then
			make("TextLabel", {
				Size = UDim2.new(0, 120, 0, 28), Position = UDim2.new(1, -132, 1, -34),
				BackgroundTransparency = 1, Text = "✓ Activo", TextColor3 = Color3.fromRGB(120, 220, 130),
				Font = Enum.Font.GothamBold, TextSize = 15, Parent = card,
			})
		else
			-- Botón comprar real (solo si hay ID configurado).
			if pass.id and pass.id > 0 then
				local buy = make("TextButton", {
					Size = UDim2.new(0, 110, 0, 28), Position = UDim2.new(1, -122, 1, -36),
					BackgroundColor3 = Color3.fromRGB(60, 130, 240), TextColor3 = WHITE,
					Font = Enum.Font.GothamBold, TextSize = 14, Text = "Comprar", Parent = card,
				})
				rounded(buy, 6)
				buy.Activated:Connect(function() GamepassController.promptPurchase(pass.id) end)
			else
				make("TextLabel", {
					Size = UDim2.new(0, 150, 0, 20), Position = UDim2.new(1, -162, 0, 10),
					BackgroundTransparency = 1, Text = "(sin ID configurado)",
					TextColor3 = Color3.fromRGB(160, 160, 160), Font = Enum.Font.Gotham, TextSize = 11,
					TextXAlignment = Enum.TextXAlignment.Right, Parent = card,
				})
			end

			-- Botón "Simular" solo en Studio (para probar sin pagar).
			if RunService:IsStudio() then
				local sim = make("TextButton", {
					Size = UDim2.new(0, 110, 0, 24), Position = UDim2.new(0, 12, 1, -30),
					BackgroundColor3 = Color3.fromRGB(150, 90, 210), TextColor3 = WHITE,
					Font = Enum.Font.GothamBold, TextSize = 12, Text = "🧪 Simular", Parent = card,
				})
				rounded(sim, 6)
				local k = key
				sim.Activated:Connect(function() GamepassController.debugGrant(k) end)
			end
		end
	end
end

local function buildUI()
	local screen = make("ScreenGui", { Name = "FarmShop", ResetOnSpawn = false, Parent = playerGui })

	local toggle = make("TextButton", {
		Size = UDim2.new(0, 150, 0, 40), Position = UDim2.new(0, 16, 0, 184),
		BackgroundColor3 = Color3.fromRGB(255, 165, 0), TextColor3 = WHITE,
		Font = Enum.Font.GothamBold, TextSize = 16, Text = "🛒 Tienda", Parent = screen,
	})
	rounded(toggle, 10)

	panel = make("Frame", {
		Size = UDim2.new(0, 380, 0, 340), Position = UDim2.new(0, 16, 0, 232),
		BackgroundColor3 = Color3.fromRGB(22, 22, 28), Visible = false, Parent = screen,
	})
	rounded(panel, 12)
	make("TextLabel", {
		Size = UDim2.new(1, -20, 0, 30), Position = UDim2.new(0, 12, 0, 8), BackgroundTransparency = 1,
		Text = "🛒 Tienda de Gamepasses", TextColor3 = WHITE, Font = Enum.Font.GothamBlack, TextSize = 17,
		TextXAlignment = Enum.TextXAlignment.Left, Parent = panel,
	})

	listFrame = make("ScrollingFrame", {
		Size = UDim2.new(1, -20, 1, -48), Position = UDim2.new(0, 10, 0, 42), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = panel,
	})
	make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = listFrame })

	toggle.Activated:Connect(function()
		isOpen = not isOpen
		panel.Visible = isOpen
		if isOpen then refresh() end
	end)
end

function ShopController.start()
	buildUI()

	GamepassController.OnGamepassState:Connect(function(data)
		ownedState = data.owned or {}
		if isOpen then refresh() end
	end)

	print("[UI] ShopController iniciado. ✅")
end

return ShopController
