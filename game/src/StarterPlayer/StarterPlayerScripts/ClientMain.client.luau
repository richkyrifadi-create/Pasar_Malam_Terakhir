--!strict
--[[
	ClientMain (LocalScript) — titik masuk client.
	Memuat controller di folder Controllers dengan pola yang sama dengan server:
	require → Init(registry) → Start().
	Client TIDAK menentukan hasil game; ia hanya menampilkan state dari server.
]]

local ControllersFolder = script.Parent:WaitForChild("Controllers")

local LOAD_ORDER = {
	"HUDController",
	"FeedbackController",
}

local registry: { [string]: any } = {}
local loaded: { { name: string, controller: any } } = {}

for _, name in ipairs(LOAD_ORDER) do
	local moduleScript = ControllersFolder:WaitForChild(name, 10)
	if not moduleScript or not moduleScript:IsA("ModuleScript") then
		warn(("[ClientMain] Controller '%s' tidak ditemukan"):format(name))
		continue
	end
	local ok, result = pcall(require, moduleScript)
	if not ok then
		warn(("[ClientMain] Gagal require '%s': %s"):format(name, tostring(result)))
		continue
	end
	registry[name] = result
	table.insert(loaded, { name = name, controller = result })
end

for _, entry in ipairs(loaded) do
	if entry.controller.Init then
		local ok, err = pcall(entry.controller.Init, entry.controller, registry)
		if not ok then
			warn(("[ClientMain] %s:Init() error: %s"):format(entry.name, tostring(err)))
		end
	end
end

for _, entry in ipairs(loaded) do
	if entry.controller.Start then
		task.spawn(function()
			local ok, err = pcall(entry.controller.Start, entry.controller)
			if not ok then
				warn(("[ClientMain] %s:Start() error: %s"):format(entry.name, tostring(err)))
			end
		end)
	end
end
