--!strict
-- Remotes.luau
-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  Catálogo CENTRALIZADO de todos los RemoteEvents del juego.       ║
-- ║  El servidor los CREA (Remotes.init).                             ║
-- ║  Cliente y servidor los OBTIENEN (Remotes.get).                   ║
-- ╚══════════════════════════════════════════════════════════════════╝
--
-- Convención de nombres:
--   C→S  el cliente PIDE algo  (servidor debe validar siempre)
--   S→C  el servidor INFORMA   (cliente solo muestra)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")

local Remotes = {}

Remotes.Names = {
	-- ── C → S ──────────────────────────────────────────────────────
	RollRequest     = "RollRequest",      -- quiero tirar
	SellAnimal      = "SellAnimal",       -- vender un animal (uid)
	SellGroup       = "SellGroup",        -- vender todos de una especie+rareza
	EquipAnimal     = "EquipAnimal",      -- colocar animal en parcela (uid)
	UnequipAnimal   = "UnequipAnimal",    -- retirar animal de parcela (uid)
	PlaceAnimal     = "PlaceAnimal",      -- posición específica dentro de la parcela
	RemoveAnimal    = "RemoveAnimal",     -- eliminar animal del rancho
	TradeRequest     = "TradeRequest",      -- proponer intercambio (a userId)
	TradeUpdateOffer = "TradeUpdateOffer",  -- cambiar mi oferta (lista de uids)
	TradeConfirm     = "TradeConfirm",      -- confirmar / desconfirmar (bool)
	TradeCancel      = "TradeCancel",       -- cancelar el intercambio
	GamepassDebugGrant = "GamepassDebugGrant", -- SOLO Studio: simular compra de pase
	RebirthRequest   = "RebirthRequest",    -- renacer

	-- ── S → C ──────────────────────────────────────────────────────
	DataLoaded          = "DataLoaded",        -- perfil completo al entrar
	RollResult          = "RollResult",        -- resultado de tirada
	InventoryUpdate     = "InventoryUpdate",   -- inventario actualizado
	EconomyUpdate       = "EconomyUpdate",     -- dinero actualizado
	PlotAssigned        = "PlotAssigned",      -- parcela asignada al jugador
	PlotUpdate          = "PlotUpdate",        -- animales en parcela actualizados
	AnimalPlaced        = "AnimalPlaced",      -- confirmación de animal colocado
	AnimalRemoved       = "AnimalRemoved",     -- confirmación de animal retirado
	TradeIncoming       = "TradeIncoming",     -- otra persona te propone trade
	TradeState          = "TradeState",        -- estado actual del intercambio
	TradeResolved       = "TradeResolved",     -- trade completado o cancelado
	GamepassState       = "GamepassState",     -- qué pases posee el jugador
	RebirthUpdate       = "RebirthUpdate",      -- estado de renacimiento (nº, suerte, coste)
	LeaderboardUpdate   = "LeaderboardUpdate", -- ranking actualizado
	GlobalAnnouncement  = "GlobalAnnouncement",-- anuncio visible para todos
	VisualEffect        = "VisualEffect",      -- disparar efecto visual en cliente
}

local FOLDER_NAME = "Remotes"

local function getFolder(): Folder
	if RunService:IsServer() then
		local f = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		if not f then
			f = Instance.new("Folder")
			f.Name = FOLDER_NAME
			f.Parent = ReplicatedStorage
		end
		return f :: Folder
	end
	return ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
end

-- Solo servidor: crea todos los RemoteEvents.
function Remotes.init()
	assert(RunService:IsServer(), "Remotes.init() solo en servidor")
	local folder = getFolder()
	local count = 0
	for _, name in Remotes.Names do
		if not folder:FindFirstChild(name) then
			local r = Instance.new("RemoteEvent")
			r.Name = name
			r.Parent = folder
		end
		count += 1
	end
	print(string.format("[Remotes] %d remotos creados. ✅", count))
end

-- Obtiene un RemoteEvent por nombre (cliente y servidor).
function Remotes.get(name: string): RemoteEvent
	return getFolder():WaitForChild(name) :: RemoteEvent
end

return Remotes
