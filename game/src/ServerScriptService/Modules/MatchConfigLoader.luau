--!strict
--[[
	MatchConfigLoader — place Game membaca konfigurasi match dari server Lobby.

	Server Lobby menulis { difficulty, mode, members } ke MemoryStore dengan key
	PrivateServerId milik reserved server. Jalurnya server-ke-server, jadi client
	tidak bisa memalsukan level kesulitan (beda dengan TeleportData yang lewat client).

	Di luar reserved server (Studio, server publik) atau bila gagal dibaca:
	level = LobbyConfig.DefaultDifficulty (Normal).
]]

local MemoryStoreService = game:GetService("MemoryStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LobbyConfig = require(ReplicatedStorage.Shared.Config.LobbyConfig)
local QueueRules = require(ReplicatedStorage.Shared.Lobby.QueueRules)

local MatchConfigLoader = {}

export type Result = {
	difficulty: string,
	mode: string?,
	source: string, -- "Lobby" | "Default"
}

local function isReservedServer(): boolean
	return game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
end

-- Memblokir (yield) sampai konfigurasi terbaca atau percobaan habis. Panggil dari task.spawn.
function MatchConfigLoader.load(): Result
	local default = LobbyConfig.DefaultDifficulty
	if not isReservedServer() then
		return { difficulty = default, mode = nil, source = "Default" }
	end
	local map = MemoryStoreService:GetSortedMap(LobbyConfig.MatchConfigMapName)
	for attempt = 1, LobbyConfig.MatchConfigReadRetries do
		local ok, value = pcall(function()
			return map:GetAsync(game.PrivateServerId)
		end)
		if ok and value ~= nil then
			local difficulty = QueueRules.resolveDifficulty(value, default)
			local mode = if type(value) == "table" and type(value.mode) == "string" then value.mode else nil
			return { difficulty = difficulty, mode = mode, source = "Lobby" }
		end
		if not ok then
			warn(("[MatchConfigLoader] Gagal membaca konfigurasi (percobaan %d): %s"):format(attempt, tostring(value)))
		end
		task.wait(LobbyConfig.MatchConfigReadDelay)
	end
	warn("[MatchConfigLoader] Konfigurasi match tidak ditemukan; memakai " .. default)
	return { difficulty = default, mode = nil, source = "Default" }
end

return MatchConfigLoader
