--!strict
-- GamepassService.luau
-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  Comprueba qué gamepasses posee cada jugador y expone sus efectos.║
-- ║  En Studio permite "simular" la compra para probar sin pagar.     ║
-- ╚══════════════════════════════════════════════════════════════════╝

local Players            = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService         = game:GetService("RunService")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")

local Gamepasses = require(ReplicatedStorage.Shared.Config.Gamepasses)
local Remotes    = require(ReplicatedStorage.Shared.Remotes)

local GamepassService = {}

-- userId -> { [key] = boolean }
local owned: { [number]: { [string]: boolean } } = {}

-- ── Propiedad ───────────────────────────────────────────────────────

local function checkOwnership(player: Player)
	local map: { [string]: boolean } = {}
	for _, key in Gamepasses.order do
		local pass = Gamepasses.passes[key]
		local has = false
		if pass.id and pass.id > 0 then
			local ok, res = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			has = ok and res == true
		end
		map[key] = has
	end
	owned[player.UserId] = map
end

local function sendState(player: Player)
	Remotes.get(Remotes.Names.GamepassState):FireClient(player, {
		owned = owned[player.UserId] or {},
	})
end

-- Aura dorada para VIP (visible para todos).
local function applyAura(player: Player)
	local char = player.Character
	if not char then return end
	local hasVip = GamepassService.has(player, "VIP")
	local existing = char:FindFirstChild("VIPAura")
	if hasVip and not existing then
		local h = Instance.new("Highlight")
		h.Name = "VIPAura"
		h.FillColor = Color3.fromRGB(255, 215, 0)
		h.FillTransparency = 0.65
		h.OutlineColor = Color3.fromRGB(255, 235, 130)
		h.Parent = char
	elseif not hasVip and existing then
		existing:Destroy()
	end
end

-- ── API pública (efectos) ───────────────────────────────────────────

function GamepassService.has(player: Player, key: string): boolean
	local map = owned[player.UserId]
	return map ~= nil and map[key] == true
end

function GamepassService.getMoneyMultiplier(player: Player): number
	return if GamepassService.has(player, "VIP") then Gamepasses.passes.VIP.moneyMultiplier else 1
end

function GamepassService.getLuck(player: Player): number
	return if GamepassService.has(player, "Lucky") then Gamepasses.passes.Lucky.luck else 1
end

function GamepassService.hasAutoSell(player: Player): boolean
	return GamepassService.has(player, "AutoSell")
end

-- SOLO Studio: simular que el jugador compró un pase (para pruebas).
function GamepassService.debugGrant(player: Player, key: string)
	if not RunService:IsStudio() then return end
	if not Gamepasses.passes[key] then return end
	owned[player.UserId] = owned[player.UserId] or {}
	owned[player.UserId][key] = true
	applyAura(player)
	sendState(player)
end

function GamepassService.start()
	local function setup(player: Player)
		checkOwnership(player)
		sendState(player)
		player.CharacterAdded:Connect(function() applyAura(player) end)
		if player.Character then applyAura(player) end
	end

	Players.PlayerAdded:Connect(setup)
	for _, p in Players:GetPlayers() do
		task.spawn(setup, p)
	end
	Players.PlayerRemoving:Connect(function(p) owned[p.UserId] = nil end)

	-- Compra real completada -> actualizar y avisar.
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, gamePassId, wasPurchased)
		if not wasPurchased then return end
		for key, pass in Gamepasses.passes do
			if pass.id == gamePassId then
				owned[plr.UserId] = owned[plr.UserId] or {}
				owned[plr.UserId][key] = true
				applyAura(plr)
				sendState(plr)
			end
		end
	end)

	print("[Gamepass] GamepassService iniciado. ✅")
end

return GamepassService
