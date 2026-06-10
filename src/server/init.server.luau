--!strict
-- init.server.luau  →  ServerScriptService/Server
-- Bootstrap del servidor. Arranca los servicios en el orden correcto.
-- Regla: DataService primero (otros servicios dependen de él).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Remotes)

-- 1) Remotos antes que cualquier cliente los pida.
Remotes.init()

-- 2) Servicios (orden importa: Data → Plot → Economy → Leaderboard → VFX → Trading).
local DataService          = require(script.Services.DataService)
local GamepassService      = require(script.Services.GamepassService)
local RebirthService       = require(script.Services.RebirthService)
local PlotService          = require(script.Services.PlotService)
local MapService           = require(script.Services.MapService)
local AnimalRenderer       = require(script.Services.AnimalRenderer)
local EconomyService       = require(script.Services.EconomyService)
local LeaderboardService   = require(script.Services.LeaderboardService)
local VisualEffectsService = require(script.Services.VisualEffectsService)
local TradingService       = require(script.Services.TradingService)
local RemoteHandler        = require(script.Net.RemoteHandler)

DataService.start()
GamepassService.start()
RebirthService.start()
PlotService.start()
MapService.start()      -- después de PlotService: usa sus posiciones de parcela
AnimalRenderer.start()  -- después de MapService: necesita las parcelas físicas
EconomyService.start()
LeaderboardService.start()
VisualEffectsService.start()
TradingService.start()

-- 3) Conectar remotos a servicios (siempre al final, cuando todo está listo).
RemoteHandler.start()

print("[Server] ✅ Farm RNG Tycoon — Servidor listo.")
