--!strict
--[[
	MatchConfigLoader — place Game membaca konfigurasi match dari server Lobby.

	Urutan sumber (QueueRules.resolveMatchConfig):
	  1. MemoryStore { difficulty, mode, members } dengan key PrivateServerId reserved server.
	     Ditulis server Lobby SEBELUM teleport (Lobby membatalkan teleport kalau gagal menyimpan).
	  2. TeleportData rombongan (cadangan bila MemoryStore tidak terbaca). Level-nya sama dengan
	     zona antrean, jadi kegagalan MemoryStore tidak membuat level berubah ke Normal.
	  3. LobbyConfig.DefaultDifficulty, hanya di luar reserved server (Studio / server publik).
]]

local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LobbyConfig = require(ReplicatedStorage.Shared.Config.LobbyConfig)
local QueueRules = require(ReplicatedStorage.Shared.Lobby.QueueRules)

local MatchConfigLoader = {}

local function isReservedServer(): boolean
	return game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
end

local function readStore(): any
	for attempt = 1, LobbyConfig.MatchConfigReadRetries do
		local ok, value = pcall(function()
			-- GetSortedMap di dalam pcall supaya kegagalannya ikut di-retry.
			local map = MemoryStoreService:GetSortedMap(LobbyConfig.MatchConfigMapName)
			return map:GetAsync(game.PrivateServerId)
		end)
		if ok and value ~= nil then
			return value
		end
		if not ok then
			warn(("[MatchConfigLoader] Gagal membaca MemoryStore (percobaan %d): %s"):format(attempt, tostring(value)))
		end
		task.wait(LobbyConfig.MatchConfigReadDelay)
	end
	return nil
end

local function readTeleportData(): any
	local first = Players:GetPlayers()[1]
	local deadline = os.clock() + LobbyConfig.FirstPlayerWait
	while not first and os.clock() < deadline do
		task.wait(0.5)
		first = Players:GetPlayers()[1]
	end
	if not first then return nil end
	local ok, joinData = pcall(function()
		return first:GetJoinData()
	end)
	if not ok or type(joinData) ~= "table" then return nil end
	if LobbyConfig.LobbyPlaceId ~= 0 and joinData.SourcePlaceId ~= LobbyConfig.LobbyPlaceId then
		return nil
	end
	return joinData.TeleportData
end

-- Memblokir (yield) sampai konfigurasi terbaca atau percobaan habis. Panggil dari task.spawn.
function MatchConfigLoader.load(): QueueRules.MatchConfig
	local default = LobbyConfig.DefaultDifficulty
	if not isReservedServer() then
		return QueueRules.resolveMatchConfig(nil, nil, default)
	end
	local storeValue = readStore()
	local teleportData = if storeValue == nil then readTeleportData() else nil
	local config = QueueRules.resolveMatchConfig(storeValue, teleportData, default)
	if config.source ~= QueueRules.ConfigSource.Lobby then
		warn(("[MatchConfigLoader] MemoryStore tidak terbaca; memakai %s (%s)"):format(config.difficulty, config.source))
	end
	return config
end

return MatchConfigLoader
