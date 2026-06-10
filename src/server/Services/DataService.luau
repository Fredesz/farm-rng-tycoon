--!strict
-- DataService.luau
-- Carga y guarda el perfil de cada jugador en DataStore.
-- Es la ÚNICA parte del juego que habla con DataStore.

local Players           = game:GetService("Players")
local DataStoreService  = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Economy    = require(ReplicatedStorage.Shared.Config.Economy)
local Types      = require(ReplicatedStorage.Shared.Types)

local DataService = {}

local store = DataStoreService:GetDataStore(GameConfig.DataStoreName)
local sessions: { [number]: Types.Profile } = {}
local saveEnabled = true
local MAX_RETRIES = 3

local function key(userId: number): string
	return "player_" .. userId
end

local function defaultProfile(): Types.Profile
	return {
		money     = Economy.StartingMoney,
		inventory = {},
		stats     = { totalRolls = 0, totalEarned = 0, highestRarityId = nil },
		rebirths  = 0,
		dataVersion = GameConfig.DataVersion,
	}
end

local function loadProfile(userId: number): Types.Profile
	local data, ok, err
	for i = 1, MAX_RETRIES do
		ok, err = pcall(function()
			data = store:GetAsync(key(userId))
		end)
		if ok then break end
		task.wait(i)
	end
	if not ok then
		warn("[Data] CARGA fallida para " .. userId .. ": " .. tostring(err))
		saveEnabled = false
		return defaultProfile()
	end
	local profile = (data :: any) or defaultProfile()
	-- Migración: rellenar campos nuevos que perfiles antiguos no tenían.
	if profile.rebirths == nil then
		profile.rebirths = 0
	end
	return profile
end

local function saveProfile(userId: number)
	if not saveEnabled then return end
	local profile = sessions[userId]
	if not profile then return end
	local ok, err
	for i = 1, MAX_RETRIES do
		ok, err = pcall(function()
			store:SetAsync(key(userId), profile)
		end)
		if ok then break end
		task.wait(i)
	end
	if not ok then
		warn("[Data] GUARDADO fallido para " .. userId .. ": " .. tostring(err))
	end
end

local function onPlayerAdded(player: Player)
	local profile = loadProfile(player.UserId)
	sessions[player.UserId] = profile
	print(string.format("[Data] Perfil cargado: %s | dinero: %d | animales: %d",
		player.Name, profile.money, (function()
			local n = 0; for _ in profile.inventory do n += 1 end; return n
		end)()))
end

local function onPlayerRemoving(player: Player)
	saveProfile(player.UserId)
	sessions[player.UserId] = nil
end

-- ── API pública ────────────────────────────────────────────────────

function DataService.get(player: Player): Types.Profile?
	return sessions[player.UserId]
end

function DataService.save(player: Player)
	saveProfile(player.UserId)
end

-- Guardado con throttle: para eventos frecuentes (vender, comerciar).
-- Evita superar los límites de escritura del DataStore (mín. recomendado ~6s).
local lastSaveAt: { [number]: number } = {}
local SAVE_THROTTLE = 8

function DataService.requestSave(player: Player)
	local now = os.clock()
	local last = lastSaveAt[player.UserId] or -math.huge
	if now - last >= SAVE_THROTTLE then
		lastSaveAt[player.UserId] = now
		saveProfile(player.UserId)
	end
end

function DataService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	for _, p in Players:GetPlayers() do
		if not sessions[p.UserId] then
			task.spawn(onPlayerAdded, p)
		end
	end

	task.spawn(function()
		while true do
			task.wait(GameConfig.AutoSaveSeconds)
			for userId in sessions do saveProfile(userId) end
		end
	end)

	game:BindToClose(function()
		for userId in sessions do saveProfile(userId) end
	end)

	print("[Data] DataService iniciado. ✅")
end

return DataService
