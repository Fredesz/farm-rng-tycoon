--!strict
-- RebirthController.luau — red del sistema de renacimiento.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local RebirthController = {}

RebirthController.OnRebirthUpdate = Remotes.get(Remotes.Names.RebirthUpdate).OnClientEvent

function RebirthController.requestRebirth()
	Remotes.get(Remotes.Names.RebirthRequest):FireServer()
end

return RebirthController
