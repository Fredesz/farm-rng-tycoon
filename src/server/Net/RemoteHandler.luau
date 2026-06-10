--!strict
-- RemoteHandler.luau
-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  FRONTERA DE SEGURIDAD. Todo lo que llega del cliente pasa aquí.  ║
-- ║  Regla: NUNCA confiar en datos del cliente. Siempre validar.     ║
-- ╚══════════════════════════════════════════════════════════════════╝

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")

local Remotes    = require(ReplicatedStorage.Shared.Remotes)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Rarities   = require(ReplicatedStorage.Shared.Config.Rarities)
local Types      = require(ReplicatedStorage.Shared.Types)

local Services = script.Parent.Parent.Services
local DataService             = require(Services.DataService)
local RNGService              = require(Services.RNGService)
local InventoryService        = require(Services.InventoryService)
local AnimalService           = require(Services.AnimalService)
local AnimalRenderer          = require(Services.AnimalRenderer)
local EconomyService          = require(Services.EconomyService)
local TradingService          = require(Services.TradingService)
local VisualEffectsService    = require(Services.VisualEffectsService)
local GamepassService         = require(Services.GamepassService)
local RebirthService          = require(Services.RebirthService)

local RemoteHandler = {}

-- Rareza base (la más común): la usa el auto-sell.
local BASE_COMMON = Rarities.List[1].id

-- Cooldown anti-spam por jugador.
local lastRollAt: { [number]: number } = {}

-- Actualiza las estadísticas de rareza más alta del jugador.
local function updateHighestRarity(player: Player, rarityId: string)
	local profile = DataService.get(player)
	if not profile then return end
	local current = profile.stats.highestRarityId
	if not current then
		profile.stats.highestRarityId = rarityId
		return
	end
	-- Comparar por posición en la lista (más al final = más raro).
	local list = Rarities.List
	local currentRank, newRank = 0, 0
	for i, r in list do
		if r.id == current then currentRank = i end
		if r.id == rarityId then newRank = i end
	end
	if newRank > currentRank then
		profile.stats.highestRarityId = rarityId
	end
end

-- Envía el inventario actualizado al cliente.
local function pushInventory(player: Player)
	Remotes.get(Remotes.Names.InventoryUpdate):FireClient(player, {
		inventory = InventoryService.getAll(player),
	} :: Types.InventoryPayload)
end

-- Envía el perfil completo al cliente (al entrar).
local function onPlayerReady(player: Player)
	local profile
	repeat profile = DataService.get(player); task.wait() until profile
	Remotes.get(Remotes.Names.DataLoaded):FireClient(player, {
		money     = profile.money,
		inventory = profile.inventory,
		stats     = profile.stats,
		rebirths  = profile.rebirths or 0,
		plotId    = nil, -- PlotService lo envía por su cuenta
	} :: Types.DataLoadedPayload)
end

-- ── Handlers C → S ─────────────────────────────────────────────────

-- Tirada RNG. `forcedRarity` solo se respeta en Studio (para pruebas).
local function onRollRequest(player: Player, forcedRarity: any)
	local profile = DataService.get(player)
	if not profile then return end

	-- Cooldown (el servidor decide, no el cliente).
	local now = os.clock()
	if (now - (lastRollAt[player.UserId] or -math.huge)) < GameConfig.RollCooldownSeconds then
		return
	end
	lastRollAt[player.UserId] = now

	local animal
	if RunService:IsStudio() and type(forcedRarity) == "string" and Rarities.exists(forcedRarity) then
		animal = RNGService.rollForced(forcedRarity)
	else
		-- Suerte total = suerte de gamepass × suerte permanente de renacimientos.
		local luck = GamepassService.getLuck(player) * RebirthService.getRebirthLuck(player)
		animal = RNGService.roll(luck)
	end
	profile.stats.totalRolls += 1
	updateHighestRarity(player, animal.rarityId)

	-- Decidir el destino del animal:
	--   1) Auto-Sell (gamepass) vende los Common al instante.
	--   2) Si la parcela está llena, se vende el excedente (evita inflar datos).
	--   3) Si no, va al inventario y se coloca en la parcela.
	local moneyMult = GamepassService.getMoneyMultiplier(player)
	local autoSold = false

	local gamepassAutoSell = GamepassService.hasAutoSell(player) and animal.rarityId == BASE_COMMON
	if gamepassAutoSell or AnimalService.isPlotFull(player) then
		EconomyService.addMoney(player, math.floor(AnimalService.priceOf(animal) * moneyMult))
		autoSold = true
	else
		InventoryService.add(player, animal)
		local okPlace = AnimalService.placeAnimal(player, animal.uid)
		if okPlace then
			AnimalRenderer.spawnAnimal(player, animal)
		end
	end

	-- Resultado al cliente.
	Remotes.get(Remotes.Names.RollResult):FireClient(player, {
		speciesId  = animal.speciesId,
		rarityId   = animal.rarityId,
		animal     = animal,
		totalRolls = profile.stats.totalRolls,
		autoSold   = autoSold,
	} :: any)

	pushInventory(player)

	-- Efectos visuales / anuncio global si corresponde.
	VisualEffectsService.onRollResult(player, animal.speciesId, animal.rarityId)
end

-- Colocar animal en parcela.
local function onEquipAnimal(player: Player, uid: any)
	if type(uid) ~= "string" then return end
	local ok, msg = AnimalService.placeAnimal(player, uid)
	if not ok then
		warn(string.format("[Net] EquipAnimal rechazado (%s): %s", player.Name, msg))
	end
	pushInventory(player)
end

-- Retirar animal de parcela.
local function onUnequipAnimal(player: Player, uid: any)
	if type(uid) ~= "string" then return end
	local ok = AnimalService.removeAnimal(player, uid)
	if ok then
		AnimalRenderer.removeAnimal(player, uid)
	end
	pushInventory(player)
end

-- Vender animal.
local function onSellAnimal(player: Player, uid: any)
	if type(uid) ~= "string" then return end
	local ok, price = AnimalService.sellAnimal(player, uid)
	if ok then
		AnimalRenderer.removeAnimal(player, uid)
		if price > 0 then
			EconomyService.addMoney(player, math.floor(price * GamepassService.getMoneyMultiplier(player)))
		end
		DataService.requestSave(player)
	end
	pushInventory(player)
end

-- Vender en lote (todos de una especie+rareza).
local function onSellGroup(player: Player, data: any)
	if type(data) ~= "table" then return end
	if type(data.speciesId) ~= "string" or type(data.rarityId) ~= "string" then return end

	local total = AnimalService.sellGroup(player, data.speciesId, data.rarityId)
	AnimalRenderer.sync(player) -- un solo re-sync para todo el lote
	if total > 0 then
		EconomyService.addMoney(player, math.floor(total * GamepassService.getMoneyMultiplier(player)))
		DataService.requestSave(player)
	end
	pushInventory(player)
end

-- ── Trade ──────────────────────────────────────────────────────────
local function onTradeRequest(player: Player, toUserId: any)
	if type(toUserId) ~= "number" then return end
	TradingService.propose(player, toUserId)
end

local function onTradeUpdateOffer(player: Player, uids: any)
	if type(uids) ~= "table" then return end
	TradingService.updateOffer(player, uids)
end

local function onTradeConfirm(player: Player, value: any)
	TradingService.confirm(player, value == true)
end

local function onTradeCancel(player: Player)
	TradingService.cancel(player)
end

-- SOLO Studio: simular compra de gamepass (el servicio ya valida IsStudio).
local function onGamepassDebugGrant(player: Player, key: any)
	if type(key) ~= "string" then return end
	GamepassService.debugGrant(player, key)
end

-- Renacer.
local function onRebirthRequest(player: Player)
	RebirthService.rebirth(player)
end

-- ── Setup ──────────────────────────────────────────────────────────

function RemoteHandler.start()
	Remotes.get(Remotes.Names.RollRequest).OnServerEvent:Connect(onRollRequest)
	Remotes.get(Remotes.Names.EquipAnimal).OnServerEvent:Connect(onEquipAnimal)
	Remotes.get(Remotes.Names.UnequipAnimal).OnServerEvent:Connect(onUnequipAnimal)
	Remotes.get(Remotes.Names.SellAnimal).OnServerEvent:Connect(onSellAnimal)
	Remotes.get(Remotes.Names.SellGroup).OnServerEvent:Connect(onSellGroup)
	Remotes.get(Remotes.Names.TradeRequest).OnServerEvent:Connect(onTradeRequest)
	Remotes.get(Remotes.Names.TradeUpdateOffer).OnServerEvent:Connect(onTradeUpdateOffer)
	Remotes.get(Remotes.Names.TradeConfirm).OnServerEvent:Connect(onTradeConfirm)
	Remotes.get(Remotes.Names.TradeCancel).OnServerEvent:Connect(onTradeCancel)
	Remotes.get(Remotes.Names.GamepassDebugGrant).OnServerEvent:Connect(onGamepassDebugGrant)
	Remotes.get(Remotes.Names.RebirthRequest).OnServerEvent:Connect(onRebirthRequest)

	Players.PlayerAdded:Connect(onPlayerReady)
	for _, p in Players:GetPlayers() do task.spawn(onPlayerReady, p) end

	Players.PlayerRemoving:Connect(function(p)
		lastRollAt[p.UserId] = nil
	end)

	print("[Net] RemoteHandler iniciado. ✅")
end

return RemoteHandler
