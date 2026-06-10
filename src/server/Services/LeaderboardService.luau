--!strict
-- LeaderboardService.luau
-- Rankings de jugadores. Dos niveles:
--   • LOCAL (servidor actual): dinero / animales / rareza, en vivo cada 5s.
--   • GLOBAL (todos los servidores): top dinero, vía OrderedDataStore.

local Players           = game:GetService("Players")
local DataStoreService  = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Remotes  = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)

local LeaderboardService = {}

local LOCAL_INTERVAL  = 5   -- refresco del ranking local (s)
local GLOBAL_INTERVAL = 30  -- refresco/escritura del ranking global (s)

-- OrderedDataStore para el ranking global de dinero.
local odsMoney = DataStoreService:GetOrderedDataStore("GlobalMoney_v1")
local nameCache: { [number]: string } = {}
local cachedGlobal: { { name: string, money: number } } = {}

-- Rango numérico de cada rareza (mayor = más rara).
local rarityRank: { [string]: number } = {}
for i, r in Rarities.List do
	rarityRank[r.id] = i
end

-- ── Ranking local ───────────────────────────────────────────────────

local function computeLocal()
	local entries: { { name: string, money: number, animals: number, topRarity: string? } } = {}
	for _, player in Players:GetPlayers() do
		local profile = DataService.get(player)
		if not profile then continue end
		table.insert(entries, {
			name = player.Name, money = profile.money,
			animals = profile.stats.totalRolls, topRarity = profile.stats.highestRarityId,
		})
	end

	local byMoney, byAnimals, byRarity = table.clone(entries), table.clone(entries), table.clone(entries)
	table.sort(byMoney,   function(a, b) return a.money   > b.money   end)
	table.sort(byAnimals, function(a, b) return a.animals > b.animals end)
	table.sort(byRarity,  function(a, b)
		local ra = if a.topRarity then rarityRank[a.topRarity] or 0 else 0
		local rb = if b.topRarity then rarityRank[b.topRarity] or 0 else 0
		return ra > rb
	end)
	return byMoney, byAnimals, byRarity
end

-- ── Ranking global (OrderedDataStore) ───────────────────────────────

local function resolveName(userId: number): string
	if nameCache[userId] then return nameCache[userId] end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	local n = if ok then name else ("User" .. userId)
	nameCache[userId] = n
	return n
end

-- Escribe el dinero de cada jugador online en el ODS.
local function pushGlobalScores()
	for _, player in Players:GetPlayers() do
		local profile = DataService.get(player)
		if profile then
			nameCache[player.UserId] = player.Name
			pcall(function()
				odsMoney:SetAsync(tostring(player.UserId), math.floor(profile.money))
			end)
		end
	end
end

-- Lee el top 10 global del ODS (cacheado; si falla, conserva el anterior).
local function fetchGlobal()
	local ok, pages = pcall(function()
		return odsMoney:GetSortedAsync(false, 10)
	end)
	if not ok then return end
	local list: { { name: string, money: number } } = {}
	for _, entry in pages:GetCurrentPage() do
		local userId = tonumber(entry.key)
		if userId then
			table.insert(list, { name = resolveName(userId), money = entry.value })
		end
	end
	cachedGlobal = list
end

-- ── Difusión ────────────────────────────────────────────────────────

local function broadcast()
	local byMoney, byAnimals, byRarity = computeLocal()
	Remotes.get(Remotes.Names.LeaderboardUpdate):FireAllClients({
		byMoney   = byMoney,
		byAnimals = byAnimals,
		byRarity  = byRarity,
		global    = cachedGlobal,
	})
end

function LeaderboardService.start()
	-- Bucle local (rápido).
	task.spawn(function()
		while true do
			broadcast()
			task.wait(LOCAL_INTERVAL)
		end
	end)

	-- Bucle global (lento: escribe y lee el ODS).
	task.spawn(function()
		while true do
			pushGlobalScores()
			fetchGlobal()
			task.wait(GLOBAL_INTERVAL)
		end
	end)

	-- Al salir, fija su dinero en el ODS global.
	Players.PlayerRemoving:Connect(function(player)
		local profile = DataService.get(player)
		if profile then
			pcall(function()
				odsMoney:SetAsync(tostring(player.UserId), math.floor(profile.money))
			end)
		end
	end)

	print("[Leaderboard] LeaderboardService iniciado (local + global). ✅")
end

return LeaderboardService
