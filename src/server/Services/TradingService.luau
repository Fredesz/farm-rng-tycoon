--!strict
-- TradingService.luau
-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  Intercambios entre jugadores con validación en cada paso.        ║
-- ║  Flujo: proponer → ambos ofertan → ambos confirman → swap.        ║
-- ║  SEGURIDAD: se valida la propiedad de cada animal al ofertar Y    ║
-- ║  justo antes de ejecutar (nadie regala lo que ya no tiene).       ║
-- ╚══════════════════════════════════════════════════════════════════╝

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types   = require(ReplicatedStorage.Shared.Types)

local DataService      = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local AnimalRenderer   = require(script.Parent.AnimalRenderer)

local TradingService = {}

type Session = {
	id       : string,
	users    : { number },              -- exactamente 2 userIds
	offers   : { [number]: { string } }, -- userId -> uids ofrecidos
	confirms : { [number]: boolean },
}

local sessions: { [string]: Session } = {}
local userSession: { [number]: string } = {}
local counter = 0

-- ── Helpers ─────────────────────────────────────────────────────────

local function playerOf(userId: number): Player?
	return Players:GetPlayerByUserId(userId)
end

local function otherUser(session: Session, userId: number): number
	return if session.users[1] == userId then session.users[2] else session.users[1]
end

local function cleanup(session: Session)
	sessions[session.id] = nil
	userSession[session.users[1]] = nil
	userSession[session.users[2]] = nil
end

-- Construye la lista detallada de la oferta de un usuario (para la UI).
local function offerInfo(userId: number, session: Session)
	local info = {}
	local owner = playerOf(userId)
	local profile = owner and DataService.get(owner)
	if not profile then return info end
	for _, uid in session.offers[userId] or {} do
		local a = profile.inventory[uid]
		if a then
			table.insert(info, { uid = uid, speciesId = a.speciesId, rarityId = a.rarityId })
		end
	end
	return info
end

local function sendStateTo(player: Player, session: Session)
	local me = player.UserId
	local other = otherUser(session, me)
	local otherPlayer = playerOf(other)
	Remotes.get(Remotes.Names.TradeState):FireClient(player, {
		active        = true,
		partnerName   = if otherPlayer then otherPlayer.Name else "?",
		partnerUserId = other,
		yourOffer     = offerInfo(me, session),
		theirOffer    = offerInfo(other, session),
		youConfirmed  = session.confirms[me] or false,
		theyConfirmed = session.confirms[other] or false,
	})
end

local function broadcastState(session: Session)
	for _, userId in session.users do
		local p = playerOf(userId)
		if p then sendStateTo(p, session) end
	end
end

local function resolve(session: Session, userId: number, ok: boolean, reason: string?)
	local p = playerOf(userId)
	if p then
		Remotes.get(Remotes.Names.TradeResolved):FireClient(p, { ok = ok, reason = reason })
	end
end

local function pushInventory(player: Player)
	local profile = DataService.get(player)
	if not profile then return end
	Remotes.get(Remotes.Names.InventoryUpdate):FireClient(player, { inventory = profile.inventory })
end

-- ── Ejecución del intercambio ───────────────────────────────────────

local function execute(session: Session)
	local a, b = session.users[1], session.users[2]
	local pa, pb = playerOf(a), playerOf(b)
	if not pa or not pb then cleanup(session); return end
	local profA, profB = DataService.get(pa), DataService.get(pb)
	if not profA or not profB then cleanup(session); return end

	-- Validación final de propiedad (anti-trampa).
	for _, uid in session.offers[a] or {} do
		if not profA.inventory[uid] then
			resolve(session, a, false, "Falló: un animal ya no está disponible")
			resolve(session, b, false, "Falló: un animal ya no está disponible")
			cleanup(session); return
		end
	end
	for _, uid in session.offers[b] or {} do
		if not profB.inventory[uid] then
			resolve(session, a, false, "Falló: un animal ya no está disponible")
			resolve(session, b, false, "Falló: un animal ya no está disponible")
			cleanup(session); return
		end
	end

	-- Mover A -> B.
	for _, uid in session.offers[a] or {} do
		local animal = profA.inventory[uid]
		profA.inventory[uid] = nil
		animal.placedAt = os.time()
		profB.inventory[uid] = animal
	end
	-- Mover B -> A.
	for _, uid in session.offers[b] or {} do
		local animal = profB.inventory[uid]
		profB.inventory[uid] = nil
		animal.placedAt = os.time()
		profA.inventory[uid] = animal
	end

	-- Reconstruir ambas parcelas y refrescar inventarios.
	AnimalRenderer.rebuildPlayer(pa)
	AnimalRenderer.rebuildPlayer(pb)
	pushInventory(pa)
	pushInventory(pb)

	-- Guardar ambos perfiles tras un intercambio (cambió la propiedad).
	DataService.save(pa)
	DataService.save(pb)

	resolve(session, a, true, "¡Intercambio completado!")
	resolve(session, b, true, "¡Intercambio completado!")
	cleanup(session)
end

-- ── API pública (llamada desde RemoteHandler) ───────────────────────

function TradingService.propose(from: Player, toUserId: number)
	if userSession[from.UserId] then return end
	local toPlayer = playerOf(toUserId)
	if not toPlayer or toPlayer == from then return end
	if userSession[toUserId] then
		resolve({ id = "", users = { from.UserId, toUserId }, offers = {}, confirms = {} }, from.UserId, false, "Ese jugador ya está en un intercambio")
		return
	end

	counter += 1
	local id = "t" .. counter
	local session: Session = { id = id, users = { from.UserId, toUserId }, offers = {}, confirms = {} }
	sessions[id] = session
	userSession[from.UserId] = id
	userSession[toUserId] = id

	Remotes.get(Remotes.Names.TradeIncoming):FireClient(toPlayer, { fromName = from.Name })
	broadcastState(session)
end

function TradingService.updateOffer(player: Player, uids: { string })
	local id = userSession[player.UserId]
	local session = id and sessions[id]
	if not session then return end

	local owned: { string } = {}
	for _, uid in uids do
		if type(uid) == "string" and InventoryService.has(player, uid) then
			table.insert(owned, uid)
		end
	end
	session.offers[player.UserId] = owned
	session.confirms = {} -- cualquier cambio de oferta resetea las confirmaciones
	broadcastState(session)
end

function TradingService.confirm(player: Player, value: boolean)
	local id = userSession[player.UserId]
	local session = id and sessions[id]
	if not session then return end

	session.confirms[player.UserId] = value
	if value and session.confirms[session.users[1]] and session.confirms[session.users[2]] then
		execute(session)
	else
		broadcastState(session)
	end
end

function TradingService.cancel(player: Player)
	local id = userSession[player.UserId]
	local session = id and sessions[id]
	if not session then return end
	local users = session.users
	cleanup(session)
	for _, userId in users do
		resolve({ id = "", users = users, offers = {}, confirms = {} }, userId, false, "Intercambio cancelado")
	end
end

function TradingService.start()
	Players.PlayerRemoving:Connect(function(player)
		TradingService.cancel(player)
	end)
	print("[Trading] TradingService iniciado. ✅")
end

return TradingService
