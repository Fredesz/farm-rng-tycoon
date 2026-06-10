--!strict
-- Config/GameConfig.luau
-- Configuración global del servidor y del ciclo de vida del juego.

local GameConfig = {}

-- DataStore
GameConfig.DataStoreName     = "FarmRNG_v1"
GameConfig.DataVersion       = 1
GameConfig.AutoSaveSeconds   = 60

-- Tiradas
GameConfig.RollCooldownSeconds = 1  -- tiempo mínimo entre tiradas (anti-spam)

-- Parcelas
GameConfig.MaxPlots          = 8   -- parcelas simultáneas en el servidor
GameConfig.PlotSize          = Vector3.new(60, 1, 60)   -- tamaño de cada parcela
GameConfig.PlotSpacing       = 20  -- separación entre parcelas (studs)

-- Lobby
GameConfig.LobbyPosition     = Vector3.new(0, 0, 0)

-- Efectos especiales
-- Rarezas que disparan anuncio global al ser obtenidas.
GameConfig.GlobalAnnounceRarities = { "Legendary", "Mythic" }

return GameConfig
