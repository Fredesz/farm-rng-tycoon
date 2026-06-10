--!strict
-- TradeController.luau — capa de red para el sistema de intercambios.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local TradeController = {}

TradeController.OnTradeIncoming = Remotes.get(Remotes.Names.TradeIncoming).OnClientEvent
TradeController.OnTradeState    = Remotes.get(Remotes.Names.TradeState).OnClientEvent
TradeController.OnTradeResolved = Remotes.get(Remotes.Names.TradeResolved).OnClientEvent

function TradeController.requestTrade(toUserId: number)
	Remotes.get(Remotes.Names.TradeRequest):FireServer(toUserId)
end

function TradeController.updateOffer(uids: { string })
	Remotes.get(Remotes.Names.TradeUpdateOffer):FireServer(uids)
end

function TradeController.confirm(value: boolean)
	Remotes.get(Remotes.Names.TradeConfirm):FireServer(value)
end

function TradeController.cancel()
	Remotes.get(Remotes.Names.TradeCancel):FireServer()
end

return TradeController
