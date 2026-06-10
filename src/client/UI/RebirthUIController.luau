--!strict
-- RebirthUIController.luau — panel ♻️ de renacimiento.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Controllers       = script.Parent.Parent.Controllers
local RebirthController  = require(Controllers.RebirthController)
local EconomyController  = require(Controllers.EconomyController)
local DataController      = require(Controllers.DataController)

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local RebirthUIController = {}

local WHITE = Color3.fromRGB(255, 255, 255)

-- Espejo local.
local money = 0
local rebirths = 0
local luck = 1
local cost = 10000
local isOpen = false

local panel: Frame
local infoLabel: TextLabel
local costLabel: TextLabel
local rebirthBtn: TextButton

local function make(class: string, props: { [string]: any }): any
	local inst = Instance.new(class)
	for k, v in props do (inst :: any)[k] = v end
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

local function refresh()
	if not panel then return end
	infoLabel.Text = string.format("♻️ Renacimientos: %d\n🍀 Suerte permanente: x%.1f", rebirths, luck)
	costLabel.Text = "Coste del próximo: 💰 " .. formatMoney(cost)

	local canAfford = money >= cost
	rebirthBtn.Text = if canAfford then "♻️ RENACER" else "Te falta dinero"
	rebirthBtn.BackgroundColor3 = if canAfford then Color3.fromRGB(150, 90, 210) else Color3.fromRGB(80, 80, 90)
	rebirthBtn.AutoButtonColor = canAfford
end

local function buildUI()
	local screen = make("ScreenGui", { Name = "FarmRebirth", ResetOnSpawn = false, Parent = playerGui })

	local toggle = make("TextButton", {
		Size = UDim2.new(0, 150, 0, 40), Position = UDim2.new(0.5, -75, 0, 16),
		BackgroundColor3 = Color3.fromRGB(150, 90, 210), TextColor3 = WHITE,
		Font = Enum.Font.GothamBold, TextSize = 16, Text = "♻️ Renacer", Parent = screen,
	})
	rounded(toggle, 10)

	panel = make("Frame", {
		Size = UDim2.new(0, 320, 0, 190), Position = UDim2.new(0.5, -160, 0, 64),
		BackgroundColor3 = Color3.fromRGB(22, 22, 28), Visible = false, Parent = screen,
	})
	rounded(panel, 12)

	make("TextLabel", {
		Size = UDim2.new(1, -20, 0, 28), Position = UDim2.new(0, 12, 0, 8), BackgroundTransparency = 1,
		Text = "♻️ Renacimiento", TextColor3 = WHITE, Font = Enum.Font.GothamBlack, TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left, Parent = panel,
	})

	infoLabel = make("TextLabel", {
		Size = UDim2.new(1, -24, 0, 50), Position = UDim2.new(0, 12, 0, 42), BackgroundTransparency = 1,
		Text = "", TextColor3 = Color3.fromRGB(220, 220, 225), Font = Enum.Font.GothamSemibold, TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = panel,
	})
	costLabel = make("TextLabel", {
		Size = UDim2.new(1, -24, 0, 22), Position = UDim2.new(0, 12, 0, 98), BackgroundTransparency = 1,
		Text = "", TextColor3 = Color3.fromRGB(255, 215, 0), Font = Enum.Font.GothamBold, TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left, Parent = panel,
	})

	rebirthBtn = make("TextButton", {
		Size = UDim2.new(1, -24, 0, 42), Position = UDim2.new(0, 12, 1, -52),
		BackgroundColor3 = Color3.fromRGB(150, 90, 210), TextColor3 = WHITE,
		Font = Enum.Font.GothamBlack, TextSize = 18, Text = "♻️ RENACER", Parent = panel,
	})
	rounded(rebirthBtn, 10)
	rebirthBtn.Activated:Connect(function()
		if money >= cost then
			RebirthController.requestRebirth()
		end
	end)

	toggle.Activated:Connect(function()
		isOpen = not isOpen
		panel.Visible = isOpen
		if isOpen then refresh() end
	end)
end

function RebirthUIController.start()
	buildUI()

	if DataController.initial then
		money = DataController.initial.money or 0
		rebirths = DataController.initial.rebirths or 0
	end

	DataController.OnDataLoaded:Connect(function(data)
		money = data.money or money
		rebirths = data.rebirths or rebirths
		if isOpen then refresh() end
	end)

	EconomyController.OnEconomyUpdate:Connect(function(data)
		money = data.money or money
		if isOpen then refresh() end
	end)

	RebirthController.OnRebirthUpdate:Connect(function(data)
		rebirths = data.rebirths or rebirths
		luck = data.luck or luck
		cost = data.cost or cost
		if isOpen then refresh() end
	end)

	print("[UI] RebirthUIController iniciado. ✅")
end

return RebirthUIController
