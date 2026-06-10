--!strict
-- init.client.luau  →  StarterPlayerScripts/Client
-- Bootstrap del cliente. Espera a Shared, luego arranca controllers y UI.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Esperar a que el servidor replique los módulos compartidos.
local Shared = ReplicatedStorage:WaitForChild("Shared")
Shared:WaitForChild("Remotes")
Shared:WaitForChild("Config")

-- UI
local HudController          = require(script.UI.HudController)
local InventoryController    = require(script.UI.InventoryController)
local NotificationController = require(script.UI.NotificationController)
local LeaderboardController  = require(script.UI.LeaderboardController)
local TradeUIController       = require(script.UI.TradeUIController)
local ShopController          = require(script.UI.ShopController)
local RebirthUIController      = require(script.UI.RebirthUIController)

print("[Client] ✅ Farm RNG Tycoon — Cliente listo.")

HudController.start()
InventoryController.start()
NotificationController.start()
LeaderboardController.start()
TradeUIController.start()
ShopController.start()
RebirthUIController.start()
