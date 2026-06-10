--!strict
-- Types.luau
-- Tipos Luau compartidos entre cliente y servidor.
-- Tener los tipos aquí da autocompletado en VS Code y detecta errores
-- de forma preventiva antes de ejecutar.

local Types = {}

-- ── Configuración ───────────────────────────────────────────────────

export type Rarity = {
	id                   : string,
	weight               : number,
	productionMultiplier : number,
	color                : Color3,
	displayName          : string,
}

export type AnimalSpecies = {
	id          : string,
	displayName : string,
	baseIncome  : number,   -- monedas por tick (base, antes de multiplicador)
	emoji       : string,
}

-- ── Datos de juego ──────────────────────────────────────────────────

-- Una instancia concreta de un animal en el inventario o en la parcela.
export type AnimalInstance = {
	uid        : string,   -- id único (generado en servidor)
	speciesId  : string,   -- referencia a AnimalSpecies.id
	rarityId   : string,   -- referencia a Rarity.id
	placedAt   : number?,  -- os.time() de cuando se colocó en parcela (nil = en inventario)
}

-- El inventario de animales: uid -> AnimalInstance.
export type AnimalInventory = { [string]: AnimalInstance }

-- Estadísticas del jugador (para leaderboards).
export type PlayerStats = {
	totalRolls      : number,
	totalEarned     : number,   -- dinero total acumulado históricamente
	highestRarityId : string?,  -- rareza más alta obtenida
}

-- Perfil completo guardado en DataStore.
export type Profile = {
	money        : number,
	inventory    : AnimalInventory,
	stats        : PlayerStats,
	rebirths     : number,    -- número de renacimientos (suerte permanente)
	dataVersion  : number,
}

-- ── Red ─────────────────────────────────────────────────────────────

-- Payload que el servidor envía al cliente cuando tira.
export type RollResultPayload = {
	speciesId  : string,
	rarityId   : string,
	animal     : AnimalInstance,
	totalRolls : number,
}

-- Payload de actualización de inventario.
export type InventoryPayload = {
	inventory  : AnimalInventory,
}

-- Payload de actualización económica.
export type EconomyPayload = {
	money      : number,
	delta      : number,   -- cuánto se ganó en este tick (para animación UI)
}

-- Payload de asignación de parcela.
export type PlotPayload = {
	plotId     : number,
	cframe     : CFrame,   -- posición/orientación de la parcela
}

-- Payload de anuncio global (Legendary / Mythic).
export type AnnouncementPayload = {
	playerName : string,
	rarityId   : string,
	speciesId  : string,
}

-- Payload de datos iniciales al cargar.
export type DataLoadedPayload = {
	money      : number,
	inventory  : AnimalInventory,
	stats      : PlayerStats,
	rebirths   : number,
	plotId     : number?,
}

return Types
