--!strict
-- VisualEffectsService.luau
-- Orquesta los efectos especiales para Legendary y Mythic.
-- El servidor DECIDE cuándo lanzar un efecto.
-- El cliente EJECUTA el efecto visual (partículas, sonido, UI).

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Remotes    = require(ReplicatedStorage.Shared.Remotes)
local Types      = require(ReplicatedStorage.Shared.Types)

local VisualEffectsService = {}

-- Tipos de efecto que el cliente puede recibir.
-- El cliente interpreta cada tipo y reproduce el efecto correspondiente.
VisualEffectsService.EffectTypes = {
	ROLL_COMMON    = "roll_common",
	ROLL_RARE      = "roll_rare",
	ROLL_LEGENDARY = "roll_legendary",  -- partículas + sonido especial
	ROLL_MYTHIC    = "roll_mythic",     -- pantalla especial + aura + anuncio
}

-- Dispara un efecto para el jugador que tiró.
local function fireEffect(player: Player, effectType: string, payload: any)
	Remotes.get(Remotes.Names.VisualEffect):FireClient(player, {
		effectType = effectType,
		payload    = payload,
	})
end

-- Comprueba si una rareza merece anuncio global y, si es así, lo envía a todos.
function VisualEffectsService.onRollResult(player: Player, speciesId: string, rarityId: string)
	local isGlobal = false
	for _, r in GameConfig.GlobalAnnounceRarities do
		if r == rarityId then isGlobal = true; break end
	end

	local effectType
	if rarityId == "Mythic" then
		effectType = VisualEffectsService.EffectTypes.ROLL_MYTHIC
	elseif rarityId == "Legendary" then
		effectType = VisualEffectsService.EffectTypes.ROLL_LEGENDARY
	elseif rarityId == "Rare" or rarityId == "Epic" then
		effectType = VisualEffectsService.EffectTypes.ROLL_RARE
	else
		effectType = VisualEffectsService.EffectTypes.ROLL_COMMON
	end

	fireEffect(player, effectType, { speciesId = speciesId, rarityId = rarityId })

	if isGlobal then
		local announcement: Types.AnnouncementPayload = {
			playerName = player.Name,
			rarityId   = rarityId,
			speciesId  = speciesId,
		}
		Remotes.get(Remotes.Names.GlobalAnnouncement):FireAllClients(announcement)
		print(string.format("[VFX] 🌟 ANUNCIO GLOBAL: %s obtuvo %s %s!",
			player.Name, rarityId, speciesId))
	end
end

function VisualEffectsService.start()
	print("[VFX] VisualEffectsService iniciado. ✅")
end

return VisualEffectsService
