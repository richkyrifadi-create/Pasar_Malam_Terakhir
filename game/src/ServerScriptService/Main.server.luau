--!strict
--[[
	Main (Script) — satu-satunya titik masuk logika server.

	Memuat setiap service di folder Services dengan urutan tetap:
	  1. require semua module
	  2. panggil :Init(registry) di semua service (persiapan, tanpa yield panjang)
	  3. panggil :Start() di semua service (mulai event & loop)

	Service bisa saling mengakses lewat `registry` yang dikirim ke Init,
	misalnya registry.MatchService. Error di satu service dicatat jelas
	di Output dan tidak menghentikan service lainnya.
]]

local ServerScriptService = game:GetService("ServerScriptService")

local ServicesFolder = ServerScriptService:WaitForChild("Services")

-- Urutan muat (nama mengikuti docs/TECHNICAL_ARCHITECTURE.md).
-- Fase berikutnya menambahkan: EnemyService, HidingService.
-- MatchService harus pertama: service lain memakai GameState-nya di Init.
local LOAD_ORDER = {
	"MatchService",
	"PlayerStateService",
	"FuseService",
	"PowerPanelService",
}

type Service = {
	Init: ((self: any, registry: { [string]: any }) -> ())?,
	Start: ((self: any) -> ())?,
}

local registry: { [string]: Service } = {}
local loaded: { { name: string, service: Service } } = {}

for _, name in ipairs(LOAD_ORDER) do
	local moduleScript = ServicesFolder:FindFirstChild(name)
	if not moduleScript or not moduleScript:IsA("ModuleScript") then
		warn(("[Main] Service '%s' tidak ditemukan di ServerScriptService.Services"):format(name))
		continue
	end
	local ok, result = pcall(require, moduleScript)
	if not ok then
		warn(("[Main] Gagal require '%s': %s"):format(name, tostring(result)))
		continue
	end
	registry[name] = result
	table.insert(loaded, { name = name, service = result })
end

for _, entry in ipairs(loaded) do
	local init = entry.service.Init
	if init then
		local ok, err = pcall(init, entry.service, registry)
		if not ok then
			warn(("[Main] %s:Init() error: %s"):format(entry.name, tostring(err)))
		end
	end
end

for _, entry in ipairs(loaded) do
	local start = entry.service.Start
	if start then
		-- task.spawn supaya Start yang punya loop tidak memblokir service lain
		task.spawn(function()
			local ok, err = pcall(start, entry.service)
			if not ok then
				warn(("[Main] %s:Start() error: %s"):format(entry.name, tostring(err)))
			end
		end)
	end
end

print(("[Main] Server siap. %d service dimuat."):format(#loaded))
