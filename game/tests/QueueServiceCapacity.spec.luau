--!nocheck
--[[
	Simulasi QueueService (place Lobby) dengan API Roblox palsu.
	Tujuan: mengaudit kapasitas zona (L4) TANPA Studio dan TANPA mengubah implementasi.
	File QueueService.luau dimuat apa adanya; hanya lingkungan Roblox-nya yang dipalsukan:
	pemain, karakter, zona (kotak sejajar sumbu), jam server, remote, dan task.spawn/task.wait.
]]
local T = load_module("tests/TestKit.luau")

-- Vector3 / CFrame minimal ------------------------------------------------------
local V3 = {}
V3.__index = V3
local function v3(x, y, z) return setmetatable({ X = x, Y = y, Z = z }, V3) end
V3.__add = function(a, b) return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3.__sub = function(a, b) return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3.__div = function(a, s) return v3(a.X / s, a.Y / s, a.Z / s) end
Vector3 = { new = v3 }

local CF = {}
CF.__index = CF
local function cf(pos) return setmetatable({ Position = pos }, CF) end
CF.__add = function(c, v) return cf(c.Position + v) end
function CF:PointToObjectSpace(p) return p - self.Position end -- zona tidak diputar

warn = function() end

-- Objek dengan atribut ----------------------------------------------------------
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

-- Dunia -------------------------------------------------------------------------
local clock = 1000
local notices = {}
local playerList = {}
local spawned = {}

local function makeZone(difficulty, x, z)
	local model = {}
	local exitPoint = { CFrame = cf(v3(x, 0.5, z + 15)), IsA = function(_, c) return c == "BasePart" end }
	local zone = withAttributes({
		Name = "Zone", CFrame = cf(v3(x, 5, z)), Size = v3(18, 10, 18), Parent = model,
		IsA = function(_, c) return c == "BasePart" end,
		GetFullName = function() return "Lobby.Queue_" .. difficulty .. ".Zone" end,
	})
	zone:SetAttribute("Difficulty", difficulty)
	function model:FindFirstChild(name) if name == "ExitPoint" then return exitPoint end end
	return zone
end
local zones = { makeZone("Easy", -40, -20), makeZone("Normal", 0, -20), makeZone("Hard", 40, -20) }
local HARD = zones[3]

local function makePlayer(userId)
	local root = { Position = v3(0, 3, 30), IsA = function(_, c) return c == "BasePart" end }
	local humanoid = { Health = 100 }
	local character = {}
	function character:FindFirstChildOfClass(c) if c == "Humanoid" then return humanoid end end
	function character:FindFirstChild(n) if n == "HumanoidRootPart" then return root end end
	function character:PivotTo(c) root.Position = c.Position end
	local p = withAttributes({ UserId = userId, Name = "P" .. userId, Character = character, Parent = nil, _root = root })
	return p
end

local Players = { PlayerAdded = signal(), PlayerRemoving = signal() }
function Players:GetPlayers() return table.clone(playerList) end
function Players:GetPlayerByUserId(id)
	for _, p in ipairs(playerList) do if p.UserId == id then return p end end
end
local function addPlayer(id)
	local p = makePlayer(id)
	p.Parent = Players
	table.insert(playerList, p)
	Players.PlayerAdded:Fire(p)
	return p
end

local function remote(name)
	local r = { OnServerEvent = signal() }
	function r:FireClient(player, text) table.insert(notices, { player = player, text = text, remote = name }) end
	return r
end
local remotes = { LobbyNotice = remote("LobbyNotice"), LeaveQueue = remote("LeaveQueue") }
function remotes:WaitForChild(n) return self[n] end

-- Modul shared asli
local deepFreeze = load_module("src/ReplicatedStorage/Shared/Util/DeepFreeze.luau")
script = { Parent = { Parent = { Util = { DeepFreeze = deepFreeze } } } }
require = function(m) return m end
local LobbyConfig = load_module("src/ReplicatedStorage/Shared/Config/LobbyConfig.luau")
local Q = load_module("src/ReplicatedStorage/Shared/Lobby/QueueRules.luau")
script = { Parent = { QueueRules = Q } }
local F = load_module("src/ReplicatedStorage/Shared/Lobby/LaunchFlow.luau")

local ReplicatedStorage = {
	Shared = { Config = { LobbyConfig = LobbyConfig }, Lobby = { QueueRules = Q, LaunchFlow = F } },
}
function ReplicatedStorage:WaitForChild(n) if n == "Remotes" then return remotes end end

local services = {
	CollectionService = { GetTagged = function(_, tag) if tag == "QueueZone" then return zones end return {} end },
	MemoryStoreService = {},
	Players = Players,
	ReplicatedStorage = ReplicatedStorage,
	RunService = { IsStudio = function() return true end },
	TeleportService = { TeleportInitFailed = signal() },
}
game = { GetService = function(_, name) return services[name] end }
workspace = { GetServerTimeNow = function() return clock end }

-- task: loop poll dijalankan sebagai coroutine; satu resume = satu poll
local pollLoop
task = {
	spawn = function(fn, ...)
		if pollLoop == nil then
			pollLoop = coroutine.create(fn)
		else
			table.insert(spawned, { fn = fn, args = { ... } })
		end
	end,
	wait = function() coroutine.yield() end,
}

-- Muat QueueService ASLI
local QueueService = load_module("lobby/ServerScriptService/Services/QueueService.luau")
QueueService:Init({})
QueueService:Start()
local function poll()
	assert(coroutine.resume(pollLoop))
end

local function stepInto(player, zone)
	player._root.Position = zone.CFrame.Position + v3(0, -2, 0)
end
local function isInsideHard(player)
	local d = player._root.Position - HARD.CFrame.Position
	return math.abs(d.X) <= 9 and math.abs(d.Y) <= 5 and math.abs(d.Z) <= 9
end

print("QueueServiceCapacity")
local ps = {}
for id = 1, 5 do ps[id] = addPlayer(id) end

T.test("4 pemain masuk zona Hard: semua antre, 4/4, hitung mundur 15 dtk", function()
	for id = 1, 4 do stepInto(ps[id], HARD) end
	poll()
	T.eq(HARD:GetAttribute("Count"), 4)
	T.eq(HARD:GetAttribute("MaxPlayers"), 4)
	T.eq(HARD:GetAttribute("Phase"), "Counting")
	T.eq(HARD:GetAttribute("Deadline"), clock + 15)
	for id = 1, 4 do T.eq(ps[id]:GetAttribute("QueuedDifficulty"), "Hard") end
end)

local deadlineBefore
T.test("pemain ke-5 masuk: ditolak, tetap 4/4, dipindah keluar, diberi pesan", function()
	deadlineBefore = HARD:GetAttribute("Deadline")
	clock += 2
	stepInto(ps[5], HARD)
	poll()
	T.eq(HARD:GetAttribute("Count"), 4)
	T.eq(ps[5]:GetAttribute("QueuedDifficulty"), "")
	T.eq(isInsideHard(ps[5]), false, "pemain 5 sudah di luar zona")
	local last = notices[#notices]
	T.eq(last.player, ps[5]); T.truthy(string.find(last.text, "penuh"), "pesan penuh")
end)

T.test("hitung mundur & anggota 4 pemain tidak terganggu oleh pemain ke-5", function()
	T.eq(HARD:GetAttribute("Deadline"), deadlineBefore)
	T.eq(HARD:GetAttribute("Phase"), "Counting")
	for id = 1, 4 do
		T.eq(ps[id]:GetAttribute("QueuedDifficulty"), "Hard")
		T.eq(isInsideHard(ps[id]), true)
	end
end)

T.test("pemain ke-5 yang terus mencoba masuk tetap ditolak tiap kali", function()
	for _ = 1, 3 do
		clock += 0.25
		stepInto(ps[5], HARD)
		poll()
		T.eq(HARD:GetAttribute("Count"), 4)
		T.eq(isInsideHard(ps[5]), false)
	end
	T.eq(HARD:GetAttribute("Deadline"), deadlineBefore)
end)

T.test("pemain ke-5 tidak masuk daftar rombongan saat waktu habis", function()
	clock = deadlineBefore
	poll()
	T.eq(#spawned, 1, "satu keberangkatan")
	local plan = spawned[1].args[2]
	T.eq(#plan.members, 4)
	for _, id in ipairs(plan.members) do T.truthy(id ~= 5, "pemain 5 bukan anggota") end
	T.eq(HARD:GetAttribute("Phase"), "Launching")
end)

T.finish("QueueServiceCapacity")
