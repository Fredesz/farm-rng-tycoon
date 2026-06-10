--!strict
-- InventoryController.luau — panel 📦 que agrupa los animales y permite vender.
-- Agrupa por especie+rareza (con cientos de animales no se listan uno a uno).

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared   = ReplicatedStorage:WaitForChild("Shared")
local Config   = Shared:WaitForChild("Config")
local Animals  = require(Config:WaitForChild("Animals"))
local Rarities = require(Config:WaitForChild("Rarities"))

local Controllers   = script.Parent.Parent.Controllers
local PlotController = require(Controllers.PlotController)
local DataController = require(Controllers.DataController)

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local InventoryController = {}

local WHITE = Color3.fromRGB(255, 255, 255)

-- Espejo local del inventario (uid -> animal).
local inventory: { [string]: any } = {}

local panel: Frame
local listFrame: ScrollingFrame
local headerLabel: TextLabel
local isOpen = false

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

-- Agrupa el inventario por especie+rareza.
type Group = { speciesId: string, rarityId: string, count: number, uids: { string } }

local function buildGroups(): { Group }
	local map: { [string]: Group } = {}
	for uid, animal in inventory do
		local key = animal.speciesId .. "|" .. animal.rarityId
		local g = map[key]
		if not g then
			g = { speciesId = animal.speciesId, rarityId = animal.rarityId, count = 0, uids = {} }
			map[key] = g
		end
		g.count += 1
		table.insert(g.uids, uid)
	end

	-- Ordenar: por rareza (rara primero) y luego por especie.
	local rarityRank: { [string]: number } = {}
	for i, r in Rarities.List do rarityRank[r.id] = #Rarities.List - i end
	local speciesRank: { [string]: number } = {}
	for i, a in Animals.List do speciesRank[a.id] = i end

	local groups: { Group } = {}
	for _, g in map do table.insert(groups, g) end
	table.sort(groups, function(a, b)
		local ra, rb = rarityRank[a.rarityId] or 0, rarityRank[b.rarityId] or 0
		if ra ~= rb then return ra < rb end
		return (speciesRank[a.speciesId] or 0) < (speciesRank[b.speciesId] or 0)
	end)
	return groups
end

-- Crea una fila para un grupo.
local function buildRow(g: Group, order: number)
	local species = Animals.getById(g.speciesId)
	local rarity  = Rarities.getById(g.rarityId)
	local emoji = if species then species.emoji else "❓"
	local sName = if species then species.displayName else g.speciesId
	local rName = if rarity then rarity.displayName else g.rarityId
	local color = if rarity then rarity.color else WHITE

	local row = make("Frame", {
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = Color3.fromRGB(40, 40, 48),
		LayoutOrder = order,
		Parent = listFrame,
	})
	rounded(row, 8)
	make("UIStroke", { Color = color, Thickness = 1.5, Parent = row })

	make("TextLabel", {
		Size = UDim2.new(0.5, 0, 1, 0),
		Position = UDim2.new(0, 10, 0, 0),
		BackgroundTransparency = 1,
		Text = string.format("%s %s · %s  x%d", emoji, sName, rName, g.count),
		TextColor3 = color,
		Font = Enum.Font.GothamSemibold,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})

	-- Botón vender 1.
	local sell1 = make("TextButton", {
		Size = UDim2.new(0, 70, 0, 30),
		Position = UDim2.new(1, -160, 0.5, -15),
		BackgroundColor3 = Color3.fromRGB(70, 130, 90),
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		Text = "Vender 1",
		Parent = row,
	})
	rounded(sell1, 6)
	sell1.Activated:Connect(function()
		if g.uids[1] then
			PlotController.requestSell(g.uids[1])
		end
	end)

	-- Botón vender todos.
	local sellAll = make("TextButton", {
		Size = UDim2.new(0, 80, 0, 30),
		Position = UDim2.new(1, -84, 0.5, -15),
		BackgroundColor3 = Color3.fromRGB(150, 70, 70),
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		Text = "Vender " .. g.count,
		Parent = row,
	})
	rounded(sellAll, 6)
	sellAll.Activated:Connect(function()
		PlotController.requestSellGroup(g.speciesId, g.rarityId)
	end)
end

local function refresh()
	-- Limpiar filas anteriores.
	for _, child in listFrame:GetChildren() do
		if child:IsA("Frame") then child:Destroy() end
	end

	local groups = buildGroups()
	local total = 0
	for i, g in groups do
		buildRow(g, i)
		total += g.count
	end
	headerLabel.Text = string.format("📦 Inventario — %d animales", total)
end

local function buildUI()
	local screen = make("ScreenGui", {
		Name = "FarmInventory",
		ResetOnSpawn = false,
		Parent = playerGui,
	})

	-- Botón para abrir/cerrar (arriba derecha).
	local toggle = make("TextButton", {
		Size = UDim2.new(0, 150, 0, 40),
		Position = UDim2.new(1, -166, 0, 16),
		BackgroundColor3 = Color3.fromRGB(60, 130, 240),
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		Text = "📦 Inventario",
		Parent = screen,
	})
	rounded(toggle, 10)

	-- Panel.
	panel = make("Frame", {
		Size = UDim2.new(0, 440, 0, 420),
		Position = UDim2.new(1, -456, 0, 64),
		BackgroundColor3 = Color3.fromRGB(22, 22, 28),
		BackgroundTransparency = 0.05,
		Visible = false,
		Parent = screen,
	})
	rounded(panel, 12)

	headerLabel = make("TextLabel", {
		Size = UDim2.new(1, -20, 0, 34),
		Position = UDim2.new(0, 10, 0, 8),
		BackgroundTransparency = 1,
		Text = "📦 Inventario — 0 animales",
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBlack,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	})

	listFrame = make("ScrollingFrame", {
		Size = UDim2.new(1, -20, 1, -52),
		Position = UDim2.new(0, 10, 0, 46),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = panel,
	})
	make("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = listFrame,
	})

	toggle.Activated:Connect(function()
		isOpen = not isOpen
		panel.Visible = isOpen
		if isOpen then refresh() end
	end)
end

function InventoryController.start()
	buildUI()

	-- Inventario inicial.
	if DataController.initial and DataController.initial.inventory then
		inventory = DataController.initial.inventory
	end
	DataController.OnDataLoaded:Connect(function(data)
		inventory = data.inventory or inventory
		if isOpen then refresh() end
	end)

	-- Actualizaciones de inventario (tras tirar o vender).
	PlotController.OnInventoryUpdate:Connect(function(data)
		inventory = data.inventory or inventory
		if isOpen then refresh() end
	end)

	print("[UI] InventoryController iniciado. ✅")
end

return InventoryController
