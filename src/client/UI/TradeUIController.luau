--!strict
-- TradeUIController.luau — UI de intercambios: lista de jugadores + ventana de trade.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared   = ReplicatedStorage:WaitForChild("Shared")
local Config   = Shared:WaitForChild("Config")
local Animals  = require(Config:WaitForChild("Animals"))
local Rarities = require(Config:WaitForChild("Rarities"))

local Controllers   = script.Parent.Parent.Controllers
local TradeController = require(Controllers.TradeController)
local DataController  = require(Controllers.DataController)
local PlotController  = require(Controllers.PlotController)

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local TradeUIController = {}

local WHITE = Color3.fromRGB(255, 255, 255)

-- Espejos locales.
local inventory: { [string]: any } = {}
local state: any = nil      -- último TradeState del servidor
local myOffer: { string } = {}

local listPanel: Frame
local listFrame: ScrollingFrame
local window: Frame
local yourOfferFrame: ScrollingFrame
local theirOfferFrame: ScrollingFrame
local invFrame: ScrollingFrame
local titleLabel: TextLabel
local confirmBtn: TextButton
local statusLabel: TextLabel

local function make(class: string, props: { [string]: any }): any
	local inst = Instance.new(class)
	for k, v in props do (inst :: any)[k] = v end
	return inst
end
local function rounded(p: Instance, r: number)
	make("UICorner", { CornerRadius = UDim.new(0, r), Parent = p })
end

local function labelFor(speciesId: string, rarityId: string): (string, Color3)
	local s = Animals.getById(speciesId)
	local r = Rarities.getById(rarityId)
	local emoji = if s then s.emoji else "❓"
	local sName = if s then s.displayName else speciesId
	local rName = if r then r.displayName else rarityId
	local color = if r then r.color else WHITE
	return string.format("%s %s · %s", emoji, sName, rName), color
end

-- ── Lista de jugadores para iniciar trade ───────────────────────────
local function refreshPlayerList()
	for _, c in listFrame:GetChildren() do
		if c:IsA("Frame") then c:Destroy() end
	end
	local order = 0
	for _, other in Players:GetPlayers() do
		if other == player then continue end
		order += 1
		local row = make("Frame", {
			Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.fromRGB(40, 40, 48),
			LayoutOrder = order, Parent = listFrame,
		})
		rounded(row, 8)
		make("TextLabel", {
			Size = UDim2.new(0.6, 0, 1, 0), Position = UDim2.new(0, 10, 0, 0),
			BackgroundTransparency = 1, Text = other.Name, TextColor3 = WHITE,
			Font = Enum.Font.GothamSemibold, TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left, Parent = row,
		})
		local btn = make("TextButton", {
			Size = UDim2.new(0, 90, 0, 30), Position = UDim2.new(1, -98, 0.5, -15),
			BackgroundColor3 = Color3.fromRGB(60, 130, 240), TextColor3 = WHITE,
			Font = Enum.Font.GothamBold, TextSize = 13, Text = "Pedir", Parent = row,
		})
		rounded(btn, 6)
		local targetId = other.UserId
		btn.Activated:Connect(function()
			TradeController.requestTrade(targetId)
			listPanel.Visible = false
		end)
	end
	if order == 0 then
		make("TextLabel", {
			Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1,
			Text = "No hay otros jugadores conectados", TextColor3 = Color3.fromRGB(180, 180, 180),
			Font = Enum.Font.Gotham, TextSize = 13, LayoutOrder = 1, Parent = listFrame,
		})
	end
end

-- ── Render de la ventana de trade desde el estado del servidor ──────
local function renderOfferList(frame: ScrollingFrame, offer: any, removable: boolean)
	for _, c in frame:GetChildren() do
		if c:IsA("Frame") then c:Destroy() end
	end
	for i, item in offer do
		local text, color = labelFor(item.speciesId, item.rarityId)
		local row = make("Frame", {
			Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Color3.fromRGB(38, 38, 46),
			LayoutOrder = i, Parent = frame,
		})
		rounded(row, 6)
		make("UIStroke", { Color = color, Thickness = 1, Parent = row })
		make("TextLabel", {
			Size = UDim2.new(removable and 0.8 or 1, -8, 1, 0), Position = UDim2.new(0, 6, 0, 0),
			BackgroundTransparency = 1, Text = text, TextColor3 = color,
			Font = Enum.Font.GothamSemibold, TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left, Parent = row,
		})
		if removable then
			local x = make("TextButton", {
				Size = UDim2.new(0, 26, 0, 22), Position = UDim2.new(1, -30, 0.5, -11),
				BackgroundColor3 = Color3.fromRGB(150, 70, 70), TextColor3 = WHITE,
				Font = Enum.Font.GothamBold, TextSize = 13, Text = "✕", Parent = row,
			})
			rounded(x, 5)
			local uid = item.uid
			x.Activated:Connect(function()
				local newOffer = {}
				for _, u in myOffer do if u ~= uid then table.insert(newOffer, u) end end
				myOffer = newOffer
				TradeController.updateOffer(myOffer)
			end)
		end
	end
end

-- Inventario disponible para ofrecer (no ya ofrecido), agrupado.
local function renderAvailable()
	for _, c in invFrame:GetChildren() do
		if c:IsA("Frame") then c:Destroy() end
	end
	local offered: { [string]: boolean } = {}
	for _, u in myOffer do offered[u] = true end

	-- Agrupar uids disponibles por especie+rareza.
	local groups: { [string]: { speciesId: string, rarityId: string, uids: { string } } } = {}
	for uid, animal in inventory do
		if offered[uid] then continue end
		local key = animal.speciesId .. "|" .. animal.rarityId
		local g = groups[key]
		if not g then g = { speciesId = animal.speciesId, rarityId = animal.rarityId, uids = {} }; groups[key] = g end
		table.insert(g.uids, uid)
	end

	local order = 0
	for _, g in groups do
		order += 1
		local text, color = labelFor(g.speciesId, g.rarityId)
		local row = make("Frame", {
			Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Color3.fromRGB(38, 38, 46),
			LayoutOrder = order, Parent = invFrame,
		})
		rounded(row, 6)
		make("TextLabel", {
			Size = UDim2.new(0.75, 0, 1, 0), Position = UDim2.new(0, 6, 0, 0),
			BackgroundTransparency = 1, Text = string.format("%s  x%d", text, #g.uids), TextColor3 = color,
			Font = Enum.Font.GothamSemibold, TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left, Parent = row,
		})
		local add = make("TextButton", {
			Size = UDim2.new(0, 34, 0, 22), Position = UDim2.new(1, -38, 0.5, -11),
			BackgroundColor3 = Color3.fromRGB(70, 130, 90), TextColor3 = WHITE,
			Font = Enum.Font.GothamBold, TextSize = 13, Text = "+1", Parent = row,
		})
		rounded(add, 5)
		local uidToAdd = g.uids[1]
		add.Activated:Connect(function()
			table.insert(myOffer, uidToAdd)
			TradeController.updateOffer(myOffer)
		end)
	end
end

local function renderWindow()
	if not state or not state.active then
		window.Visible = false
		return
	end
	window.Visible = true
	titleLabel.Text = "🤝 Intercambio con " .. tostring(state.partnerName)

	-- Sincronizar myOffer con la versión autoritativa del servidor.
	myOffer = {}
	for _, item in state.yourOffer do table.insert(myOffer, item.uid) end

	renderOfferList(yourOfferFrame, state.yourOffer, true)
	renderOfferList(theirOfferFrame, state.theirOffer, false)
	renderAvailable()

	confirmBtn.Text = if state.youConfirmed then "✓ Confirmado" else "Confirmar"
	confirmBtn.BackgroundColor3 = if state.youConfirmed then Color3.fromRGB(70, 150, 80) else Color3.fromRGB(60, 130, 240)
	statusLabel.Text = "Compañero: " .. (if state.theyConfirmed then "✓ confirmado" else "esperando…")
end

-- ── Construcción de la UI ───────────────────────────────────────────
local function buildUI()
	local screen = make("ScreenGui", { Name = "FarmTrade", ResetOnSpawn = false, Parent = playerGui })

	-- Botón abrir lista (izquierda).
	local toggle = make("TextButton", {
		Size = UDim2.new(0, 150, 0, 40), Position = UDim2.new(0, 16, 0, 128),
		BackgroundColor3 = Color3.fromRGB(150, 90, 210), TextColor3 = WHITE,
		Font = Enum.Font.GothamBold, TextSize = 16, Text = "🤝 Intercambiar", Parent = screen,
	})
	rounded(toggle, 10)

	-- Panel lista de jugadores.
	listPanel = make("Frame", {
		Size = UDim2.new(0, 320, 0, 260), Position = UDim2.new(0, 16, 0, 176),
		BackgroundColor3 = Color3.fromRGB(22, 22, 28), Visible = false, Parent = screen,
	})
	rounded(listPanel, 12)
	make("TextLabel", {
		Size = UDim2.new(1, -20, 0, 30), Position = UDim2.new(0, 10, 0, 8), BackgroundTransparency = 1,
		Text = "Elige jugador", TextColor3 = WHITE, Font = Enum.Font.GothamBlack, TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left, Parent = listPanel,
	})
	listFrame = make("ScrollingFrame", {
		Size = UDim2.new(1, -20, 1, -48), Position = UDim2.new(0, 10, 0, 40), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = listPanel,
	})
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = listFrame })

	toggle.Activated:Connect(function()
		listPanel.Visible = not listPanel.Visible
		if listPanel.Visible then refreshPlayerList() end
	end)

	-- Ventana de trade (centro).
	window = make("Frame", {
		Size = UDim2.new(0, 620, 0, 420), Position = UDim2.new(0.5, -310, 0.5, -210),
		BackgroundColor3 = Color3.fromRGB(20, 20, 26), Visible = false, Parent = screen,
	})
	rounded(window, 14)

	titleLabel = make("TextLabel", {
		Size = UDim2.new(1, -20, 0, 34), Position = UDim2.new(0, 12, 0, 8), BackgroundTransparency = 1,
		Text = "🤝 Intercambio", TextColor3 = WHITE, Font = Enum.Font.GothamBlack, TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left, Parent = window,
	})

	-- Columna: tu oferta.
	make("TextLabel", { Size = UDim2.new(0, 280, 0, 22), Position = UDim2.new(0, 14, 0, 46), BackgroundTransparency = 1,
		Text = "Tu oferta", TextColor3 = Color3.fromRGB(120, 200, 140), Font = Enum.Font.GothamBold, TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left, Parent = window })
	yourOfferFrame = make("ScrollingFrame", { Size = UDim2.new(0, 280, 0, 110), Position = UDim2.new(0, 14, 0, 70),
		BackgroundColor3 = Color3.fromRGB(28, 28, 34), BorderSizePixel = 0, ScrollBarThickness = 5,
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = window })
	rounded(yourOfferFrame, 8)
	make("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = yourOfferFrame })

	-- Columna: su oferta.
	make("TextLabel", { Size = UDim2.new(0, 280, 0, 22), Position = UDim2.new(1, -294, 0, 46), BackgroundTransparency = 1,
		Text = "Su oferta", TextColor3 = Color3.fromRGB(200, 140, 140), Font = Enum.Font.GothamBold, TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left, Parent = window })
	theirOfferFrame = make("ScrollingFrame", { Size = UDim2.new(0, 280, 0, 110), Position = UDim2.new(1, -294, 0, 70),
		BackgroundColor3 = Color3.fromRGB(28, 28, 34), BorderSizePixel = 0, ScrollBarThickness = 5,
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = window })
	rounded(theirOfferFrame, 8)
	make("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = theirOfferFrame })

	-- Tu inventario disponible.
	make("TextLabel", { Size = UDim2.new(1, -28, 0, 22), Position = UDim2.new(0, 14, 0, 188), BackgroundTransparency = 1,
		Text = "Tu inventario (clic +1 para ofrecer)", TextColor3 = WHITE, Font = Enum.Font.GothamBold, TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left, Parent = window })
	invFrame = make("ScrollingFrame", { Size = UDim2.new(1, -28, 0, 130), Position = UDim2.new(0, 14, 0, 212),
		BackgroundColor3 = Color3.fromRGB(28, 28, 34), BorderSizePixel = 0, ScrollBarThickness = 5,
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = window })
	rounded(invFrame, 8)
	make("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = invFrame })

	-- Botones inferiores.
	confirmBtn = make("TextButton", { Size = UDim2.new(0, 200, 0, 40), Position = UDim2.new(0, 14, 1, -52),
		BackgroundColor3 = Color3.fromRGB(60, 130, 240), TextColor3 = WHITE, Font = Enum.Font.GothamBlack,
		TextSize = 16, Text = "Confirmar", Parent = window })
	rounded(confirmBtn, 10)
	confirmBtn.Activated:Connect(function()
		if state then TradeController.confirm(not state.youConfirmed) end
	end)

	statusLabel = make("TextLabel", { Size = UDim2.new(0, 220, 0, 40), Position = UDim2.new(0, 224, 1, -52),
		BackgroundTransparency = 1, Text = "", TextColor3 = Color3.fromRGB(200, 200, 200),
		Font = Enum.Font.GothamSemibold, TextSize = 13, Parent = window })

	local cancelBtn = make("TextButton", { Size = UDim2.new(0, 150, 0, 40), Position = UDim2.new(1, -164, 1, -52),
		BackgroundColor3 = Color3.fromRGB(150, 70, 70), TextColor3 = WHITE, Font = Enum.Font.GothamBold,
		TextSize = 15, Text = "Cancelar", Parent = window })
	rounded(cancelBtn, 10)
	cancelBtn.Activated:Connect(function() TradeController.cancel() end)
end

function TradeUIController.start()
	buildUI()

	if DataController.initial and DataController.initial.inventory then
		inventory = DataController.initial.inventory
	end
	DataController.OnDataLoaded:Connect(function(data)
		inventory = data.inventory or inventory
		if window.Visible then renderAvailable() end
	end)
	PlotController.OnInventoryUpdate:Connect(function(data)
		inventory = data.inventory or inventory
		if window.Visible then renderAvailable() end
	end)

	TradeController.OnTradeState:Connect(function(s)
		state = s
		renderWindow()
	end)

	TradeController.OnTradeResolved:Connect(function(res)
		state = nil
		window.Visible = false
		print("[Trade] " .. (if res.ok then "✅ " else "❌ ") .. tostring(res.reason))
	end)

	TradeController.OnTradeIncoming:Connect(function(data)
		print("[Trade] 📨 " .. tostring(data.fromName) .. " quiere intercambiar contigo.")
	end)

	print("[UI] TradeUIController iniciado. ✅")
end

return TradeUIController
