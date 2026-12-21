--!nocheck
--[[
	LobbyHarness — dunia Roblox palsu untuk menjalankan QueueService (place Lobby) ASLI di luar Studio.
	QueueService.luau dimuat apa adanya; hanya lingkungan Roblox-nya yang dipalsukan:
	pemain, karakter, zona (kotak sejajar sumbu), jam server, remote, dan task.spawn/task.wait.

	local H = load_module("tests/LobbyHarness.luau")
	local w = H.newWorld({ maxPlayers = 3, missingExit = { Hard = true } })
	w.addPlayer(1); w.stepInto(w.players[1], w.zones.Hard); w.poll()

	Bukan pengganti playtest Studio: fisika, replikasi, dan UI tidak disimulasikan.
]]
local Harness = {}

-- Vector3 / CFrame minimal (zona tidak diputar) ----------------------------------
local V3 = {}
V3.__index = V3
local function v3(x, y, z) return setmetatable({ X = x, Y = y, Z = z }, V3) end
V3.__add = function(a, b) return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3.__sub = function(a, b) return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3.__div = function(a, s) return v3(a.X / s, a.Y / s, a.Z / s) end

local CF = {}
CF.__index = CF
local function cf(pos) return setmetatable({ Position = pos }, CF) end
CF.__add = function(c, v) return cf(c.Position + v) end
function CF:PointToObjectSpace(p) return p - self.Position end
function CF:PointToWorldSpace(p) return self.Position + p end

Harness.v3 = v3

local function withAttributes(obj)
	obj._attrs = {}
	function obj:SetAttribute(k, v) self._attrs[k] = v end
	function obj:GetAttribute(k) return self._attrs[k] end
	return obj
end

local function signal()
	local s = { handlers = {} }
	function s:Connect(fn) table.insert(self.handlers, fn); return {} end
	function s:Fire(...) for _, fn in ipairs(self.handlers) do fn(...) end end
	return s
end

local function isBasePart(_, c) return c == "BasePart" end

-- Posisi zona sama dengan tools/build_lobby.py (x -40/0/40, z -20, ukuran 18x10x18, ExitPoint z+15).
local ZONE_X = { Easy = -40, Normal = 0, Hard = 40 }
local ZONE_Z = -20

function Harness.newWorld(opts)
	opts = opts or {}
	local w = {
		clock = 1000,
		notices = {},
		warnings = {},
		spawned = {},
		players = {},
		zones = {},
	}
	local playerList = {}

	Vector3 = { new = v3 }
	CFrame = { new = function(pos) return cf(pos) end }
	warn = function(msg) table.insert(w.warnings, tostring(msg)) end

	local zoneList = {}
	for _, difficulty in ipairs({ "Easy", "Normal", "Hard" }) do
		local x = ZONE_X[difficulty]
		local model = {}
		local exitPoint = nil
		if not (opts.missingExit and opts.missingExit[difficulty]) then
			exitPoint = { CFrame = cf(v3(x, 0.5, ZONE_Z + 15)), IsA = isBasePart }
		end
		local zone = withAttributes({
			Name = "Zone", CFrame = cf(v3(x, 5, ZONE_Z)), Size = v3(18, 10, 18), Parent = model,
			IsA = isBasePart,
			GetFullName = function() return "Lobby.Queue_" .. difficulty .. ".Zone" end,
		})
		zone:SetAttribute("Difficulty", difficulty)
		function model:FindFirstChild(name) if name == "ExitPoint" then return exitPoint end end
		table.insert(zoneList, zone)
		w.zones[difficulty] = zone
	end

	local Players = { PlayerAdded = signal(), PlayerRemoving = signal() }
	function Players:GetPlayers() return table.clone(playerList) end
	function Players:GetPlayerByUserId(id)
		for _, p in ipairs(playerList) do if p.UserId == id then return p end end
	end

	function w.addPlayer(userId)
		local root = { Position = v3(0, 3, 30), IsA = isBasePart }
		local humanoid = { Health = 100 }
		local character = {}
		function character:FindFirstChildOfClass(c) if c == "Humanoid" then return humanoid end end
		function character:FindFirstChild(n) if n == "HumanoidRootPart" then return root end end
		function character:PivotTo(c) root.Position = c.Position end
		local p = withAttributes({ UserId = userId, Name = "P" .. userId, Character = character, Parent = Players, _root = root })
		table.insert(playerList, p)
		w.players[userId] = p
		Players.PlayerAdded:Fire(p)
		return p
	end

	local function remote(name)
		local r = { OnServerEvent = signal() }
		function r:FireClient(player, text) table.insert(w.notices, { player = player, text = text, remote = name }) end
		return r
	end
	local remotes = { LobbyNotice = remote("LobbyNotice"), LeaveQueue = remote("LeaveQueue") }
	function remotes:WaitForChild(n) return self[n] end

	-- Modul shared asli (LobbyConfig boleh di-override per skenario)
	local deepFreeze = load_module("src/ReplicatedStorage/Shared/Util/DeepFreeze.luau")
	script = { Parent = { Parent = { Util = { DeepFreeze = deepFreeze } } } }
	require = function(m) return m end
	local LobbyConfig = load_module("src/ReplicatedStorage/Shared/Config/LobbyConfig.luau")
	if opts.maxPlayers then
		LobbyConfig = table.clone(LobbyConfig)
		LobbyConfig.MaxPlayersPerZone = opts.maxPlayers
	end
	w.config = LobbyConfig
	local Q = load_module("src/ReplicatedStorage/Shared/Lobby/QueueRules.luau")
	script = { Parent = { QueueRules = Q } }
	local F = load_module("src/ReplicatedStorage/Shared/Lobby/LaunchFlow.luau")

	local ReplicatedStorage = {
		Shared = { Config = { LobbyConfig = LobbyConfig }, Lobby = { QueueRules = Q, LaunchFlow = F } },
	}
	function ReplicatedStorage:WaitForChild(n) if n == "Remotes" then return remotes end end

	local services = {
		CollectionService = { GetTagged = function(_, tag) if tag == "QueueZone" then return zoneList end return {} end },
		MemoryStoreService = {},
		Players = Players,
		ReplicatedStorage = ReplicatedStorage,
		RunService = { IsStudio = function() return true end },
		TeleportService = { TeleportInitFailed = signal() },
	}
	game = { GetService = function(_, name) return services[name] end }
	workspace = { GetServerTimeNow = function() return w.clock end }

	-- task: loop poll dijalankan sebagai coroutine; satu resume = satu poll
	local pollLoop
	task = {
		spawn = function(fn, ...)
			if pollLoop == nil then
				pollLoop = coroutine.create(fn)
			else
				table.insert(w.spawned, { fn = fn, args = { ... } })
			end
		end,
		wait = function() coroutine.yield() end,
	}

	local QueueService = load_module("lobby/ServerScriptService/Services/QueueService.luau")
	QueueService:Init({})
	QueueService:Start()

	function w.poll()
		assert(coroutine.resume(pollLoop))
		-- Error di dalam poll ditelan pcall QueueService; jadikan kegagalan tes.
		for _, msg in ipairs(w.warnings) do
			assert(not string.find(msg, "poll error", 1, true), msg)
		end
	end

	function w.stepInto(player, zone)
		player._root.Position = zone.CFrame.Position + v3(0, -2, 0)
	end

	function w.isInside(player, zone)
		local d = player._root.Position - zone.CFrame.Position
		return math.abs(d.X) <= 9 and math.abs(d.Y) <= 5 and math.abs(d.Z) <= 9
	end

	function w.noticesFor(player)
		local list = {}
		for _, n in ipairs(w.notices) do
			if n.player == player then table.insert(list, n.text) end
		end
		return list
	end

	return w
end

return Harness
