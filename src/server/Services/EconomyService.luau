--!strict
-- EconomyService.luau
-- Tick económico: cada N segundos suma ingresos a todos los jugadores
-- según los animales colocados en su parcela.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy  = require(ReplicatedStorage.Shared.Config.Economy)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Animals  = require(ReplicatedStorage.Shared.Config.Animals)
local Remotes  = require(ReplicatedStorage.Shared.Remotes)
local Types    = require(ReplicatedStorage.Shared.Types)

local DataService     = require(script.Parent.DataService)
local GamepassService = require(script.Parent.GamepassService)

local EconomyService = {}

-- Calcula los ingresos por tick de UN animal.
function EconomyService.incomeFor(animal: Types.AnimalInstance): number
	local species = Animals.getById(animal.speciesId)
	local mult    = Rarities.getMultiplier(animal.rarityId)
	if not species then return 0 end
	return species.baseIncome * mult
end

-- Añade `amount` al dinero del jugador y notifica al cliente.
function EconomyService.addMoney(player: Player, amount: number)
	local profile = DataService.get(player)
	if not profile or amount <= 0 then return end
	profile.money += amount
	profile.stats.totalEarned += amount

	local remote = Remotes.get(Remotes.Names.EconomyUpdate)
	remote:FireClient(player, {
		money = profile.money,
		delta = amount,
	} :: Types.EconomyPayload)
end

-- Fija el dinero a un valor exacto (lo usa el renacimiento al reiniciar).
function EconomyService.setMoney(player: Player, amount: number)
	local profile = DataService.get(player)
	if not profile then return end
	profile.money = amount
	Remotes.get(Remotes.Names.EconomyUpdate):FireClient(player, {
		money = amount,
		delta = 0,
	} :: Types.EconomyPayload)
end

-- Descuenta dinero. Devuelve true si había suficiente.
function EconomyService.spendMoney(player: Player, amount: number): boolean
	local profile = DataService.get(player)
	if not profile or profile.money < amount then return false end
	profile.money -= amount
	local remote = Remotes.get(Remotes.Names.EconomyUpdate)
	remote:FireClient(player, {
		money = profile.money,
		delta = -amount,
	} :: Types.EconomyPayload)
	return true
end

-- Loop principal: corre en el servidor, procesa todos los jugadores cada tick.
local function runEconomyLoop()
	while true do
		task.wait(Economy.IncomeTick)
		for _, player in Players:GetPlayers() do
			local profile = DataService.get(player)
			if not profile then continue end

			local tickIncome = 0
			for _, animal in profile.inventory do
				-- Solo los animales colocados en parcela (placedAt ~= nil) generan.
				if animal.placedAt ~= nil then
					tickIncome += EconomyService.incomeFor(animal)
				end
			end

			if tickIncome > 0 then
				local mult = GamepassService.getMoneyMultiplier(player)
				EconomyService.addMoney(player, math.floor(tickIncome * mult))
			end
		end
	end
end

function EconomyService.start()
	task.spawn(runEconomyLoop)
	print("[Economy] EconomyService iniciado. ✅")
end

return EconomyService
