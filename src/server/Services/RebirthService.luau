--!strict
-- RebirthService.luau
-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  Renacimiento: reinicia el dinero a cambio de SUERTE permanente.  ║
-- ║  Cada renacimiento sube el contador y encarece el siguiente.      ║
-- ╚══════════════════════════════════════════════════════════════════╝

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local DataService    = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)

local RebirthService = {}

local function rebirthsOf(player: Player): number
	local profile = DataService.get(player)
	return if profile then profile.rebirths or 0 else 0
end

-- Suerte permanente del jugador por sus renacimientos.
function RebirthService.getRebirthLuck(player: Player): number
	return Rebirth.luckFor(rebirthsOf(player))
end

-- Envía al cliente su estado de renacimiento.
function RebirthService.sendState(player: Player)
	local rb = rebirthsOf(player)
	Remotes.get(Remotes.Names.RebirthUpdate):FireClient(player, {
		rebirths = rb,
		luck     = Rebirth.luckFor(rb),
		cost     = Rebirth.costFor(rb),
	})
end

-- Intenta renacer. Devuelve true si se hizo.
function RebirthService.rebirth(player: Player): boolean
	local profile = DataService.get(player)
	if not profile then return false end

	local rb = profile.rebirths or 0
	local cost = Rebirth.costFor(rb)
	if profile.money < cost then
		return false -- no tiene suficiente dinero
	end

	profile.rebirths = rb + 1
	EconomyService.setMoney(player, 0) -- reinicia el dinero
	DataService.save(player) -- guardado inmediato: el renacimiento es importante
	RebirthService.sendState(player)
	print(string.format("[Rebirth] %s renació (ahora %d, suerte x%.1f)", player.Name, profile.rebirths, Rebirth.luckFor(profile.rebirths)))
	return true
end

function RebirthService.start()
	local function setup(player: Player)
		task.spawn(function()
			local profile
			repeat profile = DataService.get(player); task.wait() until profile
			RebirthService.sendState(player)
		end)
	end

	Players.PlayerAdded:Connect(setup)
	for _, p in Players:GetPlayers() do setup(p) end

	print("[Rebirth] RebirthService iniciado. ✅")
end

return RebirthService
