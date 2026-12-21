--!strict
--[[
	LobbyMain (Script) — titik masuk server place Lobby.
	Pola sama dengan place Game: require → Init(registry) → Start().
]]
local ServerScriptService = game:GetService("ServerScriptService")
local ServicesFolder = ServerScriptService:WaitForChild("Services")

local LOAD_ORDER = {
	"QueueService",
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
		warn(("[LobbyMain] Service '%s' tidak ditemukan"):format(name))
		continue
	end
	local ok, result = pcall(require, moduleScript)
	if not ok then
		warn(("[LobbyMain] Gagal require '%s': %s"):format(name, tostring(result)))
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
			warn(("[LobbyMain] %s:Init() error: %s"):format(entry.name, tostring(err)))
		end
	end
end

for _, entry in ipairs(loaded) do
	local start = entry.service.Start
	if start then
		task.spawn(function()
			local ok, err = pcall(start, entry.service)
			if not ok then
				warn(("[LobbyMain] %s:Start() error: %s"):format(entry.name, tostring(err)))
			end
		end)
	end
end
