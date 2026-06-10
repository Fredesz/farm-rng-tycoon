--!strict
-- LeaderboardService.luau
-- Calcula y publica los rankings de los jugadores conectados.
-- Rankings: dinero total, animales obtenidos, rareza más alta.
--
-- Nota: para un ranking GLOBAL entre servidores haría falta OrderedDataStore.
-- Para el MVP rankeamos a los jugadores del servidor actual.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Remotes  = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)

local LeaderboardService = {}

local UPDATE_INTERVAL = 5  -- segundos entre actualizaciones

-- Rango numérico de cada rareza (mayor = más rara).
local rarityRank: { [string]: number } = {}
for i, r in Rarities.List do
	rarityRank[r.id] = i
end

local function computeLeaderboard()
	local entries: { { name: string, money: number, animals: number, topRarity: string? } } = {}

	for _, player in Players:GetPlayers() do
		local profile = DataService.get(player)
		if not profile then continue end
		table.insert(entries, {
			name      = player.Name,
			money     = profile.money,
			animals   = profile.stats.totalRolls,
			topRarity = profile.stats.highestRarityId,
		})
	end

	local byMoney   = table.clone(entries)
	local byAnimals = table.clone(entries)
	local byRarity  = table.clone(entries)

	table.sort(byMoney,   function(a, b) return a.money   > b.money   end)
	table.sort(byAnimals, function(a, b) return a.animals > b.animals end)
	table.sort(byRarity,  function(a, b)
		local ra = if a.topRarity then rarityRank[a.topRarity] or 0 else 0
		local rb = if b.topRarity then rarityRank[b.topRarity] or 0 else 0
		return ra > rb
	end)

	return { byMoney = byMoney, byAnimals = byAnimals, byRarity = byRarity }
end

local function broadcast()
	local data = computeLeaderboard()
	Remotes.get(Remotes.Names.LeaderboardUpdate):FireAllClients(data)
end

function LeaderboardService.start()
	task.spawn(function()
		while true do
			broadcast()
			task.wait(UPDATE_INTERVAL)
		end
	end)

	-- Empuje extra poco después de que alguien entre (datos frescos rápido).
	Players.PlayerAdded:Connect(function()
		task.wait(2)
		broadcast()
	end)

	print("[Leaderboard] LeaderboardService iniciado. ✅")
end

return LeaderboardService
