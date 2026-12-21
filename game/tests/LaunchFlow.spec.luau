--!nocheck
-- Tes integrasi alur berangkat Lobby dengan dependensi palsu (tanpa Studio).
local T = load_module("tests/TestKit.luau")
local Q = load_module("src/ReplicatedStorage/Shared/Lobby/QueueRules.luau")
-- LaunchFlow memakai require(script.Parent.QueueRules); di runner tes kita sediakan shim-nya.
script = { Parent = { QueueRules = Q } }
require = function(m) return m end
local F = load_module("src/ReplicatedStorage/Shared/Lobby/LaunchFlow.luau")
local O, D = F.Outcome, Q.Difficulty

local S = { maxPlayers = 4, countdownByPlayers = { 30, 25, 20, 15 } }

-- Dunia palsu: siapa yang ada di server, apa yang disimpan, siapa yang diteleport.
local function world(opts)
	opts = opts or {}
	local w = {
		clock = 200,
		present = {},
		saved = nil,
		teleported = nil,
		teleportData = nil,
		returned = {},
		steps = {},
	}
	for _, id in ipairs(opts.present or {}) do w.present[id] = true end
	w.deps = {
		teleportEnabled = opts.teleportEnabled ~= false,
		pipelineGrace = 60,
		now = function() return w.clock end,
		isPresent = function(id) return w.present[id] == true end,
		reserve = function()
			table.insert(w.steps, "reserve")
			if opts.onReserve then opts.onReserve(w) end
			if opts.reserveFails then return false, nil, nil end
			return true, "code", "psid-1"
		end,
		save = function(psid, config)
			table.insert(w.steps, "save")
			if opts.saveError then error("MemoryStore down") end
			if opts.saveFails then return false end
			w.saved = { psid = psid, config = config }
			return true
		end,
		teleport = function(code, ids, data)
			table.insert(w.steps, "teleport")
			w.teleported = ids
			w.teleportData = data
			if opts.onTeleport then opts.onTeleport(w) end
			return not opts.teleportFails
		end,
		returnToLobby = function(id, message)
			w.returned[id] = message
		end,
	}
	return w
end

local function queued(ids, difficulty)
	local zone = Q.newZone(difficulty or D.Hard)
	for _, id in ipairs(ids) do Q.join(zone, id, 100, S) end
	local plan = Q.beginLaunch(zone, 200)
	return zone, plan
end

print("LaunchFlow")

T.test("normal: 3 pemain berangkat Co-op, konfigurasi disimpan lalu teleport", function()
	local w = world({ present = { 1, 2, 3 } })
	local zone, plan = queued({ 1, 2, 3 })
	local tr = Q.newLaunchTracker()
	local r = F.run(w.deps, zone, plan, tr)
	T.eq(r.outcome, O.Teleported)
	T.eq(w.saved.config.mode, "Coop"); T.eq(w.saved.config.difficulty, "Hard")
	T.eq(table.concat(w.steps, ","), "reserve,save,teleport")
	T.eq(zone.phase, Q.ZonePhase.Waiting)
	T.eq(Q.isLaunching(tr, 1), true) -- menunggu keluar server
end)

-- Temuan review 1: mode dihitung ulang
T.test("2 pemain, 1 disconnect selama reserve: disimpan & diteleport sebagai Solo", function()
	local w = world({ present = { 1, 2 }, onReserve = function(w) w.present[2] = nil end })
	local zone, plan = queued({ 1, 2 })
	T.eq(plan.mode, "Coop")
	local tr = Q.newLaunchTracker()
	local r = F.run(w.deps, zone, plan, tr)
	T.eq(r.outcome, O.Teleported)
	T.eq(w.saved.config.mode, "Solo"); T.eq(#w.saved.config.members, 1)
	T.eq(#w.teleported, 1); T.eq(w.teleported[1], 1)
	T.eq(w.teleportData.mode, "Solo")
	T.eq(Q.isLaunching(tr, 2), false) -- yang keluar tidak tertinggal di tracker
end)
T.test("semua disconnect selama reserve: batal, tidak menyimpan/teleport", function()
	local w = world({ present = { 1 }, onReserve = function(w) w.present[1] = nil end })
	local zone, plan = queued({ 1 })
	local tr = Q.newLaunchTracker()
	local r = F.run(w.deps, zone, plan, tr)
	T.eq(r.outcome, O.AbortNoPlayers)
	T.eq(w.saved, nil); T.eq(w.teleported, nil)
	T.eq(Q.isLaunching(tr, 1), false); T.eq(zone.phase, Q.ZonePhase.Waiting)
end)

-- Temuan review 2: teleport gagal sebagian (integrasi)
T.test("teleport gagal SEBAGIAN: pemain 2 gagal, 1 & 3 tetap berangkat, 2 bisa antre lagi", function()
	local tr = Q.newLaunchTracker()
	local w
	w = world({ present = { 1, 2, 3 }, onTeleport = function(w)
		-- TeleportInitFailed untuk pemain 2 datang saat TeleportAsync masih berjalan
		F.onTeleportFailed(w.deps, tr, 2)
	end })
	local zone, plan = queued({ 1, 2, 3 })
	local r = F.run(w.deps, zone, plan, tr)
	T.eq(r.outcome, O.Teleported)
	T.eq(Q.isLaunching(tr, 1), true); T.eq(Q.isLaunching(tr, 3), true)
	T.eq(Q.isLaunching(tr, 2), false)
	T.eq(w.returned[2], F.Message.InitFailed)
	T.eq(w.returned[1], nil); T.eq(w.returned[3], nil)
	-- pemain 2 antre lagi di zona yang sudah dibuka
	T.eq((Q.join(zone, 2, 300, S)), true)
	T.eq(#zone.members, 1); T.eq(zone.phase, Q.ZonePhase.Counting)
end)
T.test("TeleportInitFailed SETELAH TeleportAsync kembali: hanya pemain itu dipulihkan", function()
	local tr = Q.newLaunchTracker()
	local w = world({ present = { 1, 2 } })
	local zone, plan = queued({ 1, 2 })
	F.run(w.deps, zone, plan, tr)
	T.eq(F.onTeleportFailed(w.deps, tr, 1), true)
	T.eq(Q.isLaunching(tr, 1), false); T.eq(Q.isLaunching(tr, 2), true)
	T.eq(F.onTeleportFailed(w.deps, tr, 1), false) -- event ganda diabaikan
end)
T.test("pemain berhasil tapi tidak pernah keluar server: watchdog mengembalikan setelah 30 dtk", function()
	local tr = Q.newLaunchTracker()
	local w = world({ present = { 1, 2 } })
	local zone, plan = queued({ 1, 2 })
	F.run(w.deps, zone, plan, tr) -- jam watchdog mulai di 200
	w.present[1] = nil; Q.clearLaunching(tr, 1) -- pemain 1 benar-benar pindah server
	w.clock = 229
	T.eq(#F.sweepStuck(w.deps, tr, 30), 0)
	w.clock = 230
	local stuck = F.sweepStuck(w.deps, tr, 30)
	T.eq(#stuck, 1); T.eq(stuck[1], 2); T.eq(w.returned[2], F.Message.Stuck)
	T.eq(Q.isLaunching(tr, 2), false)
end)
T.test("selama proses berangkat watchdog belum bekerja (grace)", function()
	local tr = Q.newLaunchTracker()
	local w = world({ present = { 1 }, onReserve = function(w)
		w.clock = 250 -- retry lama
		T.eq(#F.sweepStuck(w.deps, tr, 30), 0)
	end })
	local zone, plan = queued({ 1 })
	F.run(w.deps, zone, plan, tr)
end)

-- Kegagalan lain: zona & pemain selalu pulih
T.test("TeleportAsync gagal total: semua dikembalikan, zona terbuka", function()
	local tr = Q.newLaunchTracker()
	local w = world({ present = { 1, 2 }, teleportFails = true })
	local zone, plan = queued({ 1, 2 })
	local r = F.run(w.deps, zone, plan, tr)
	T.eq(r.outcome, O.TeleportFailed)
	T.eq(w.returned[1], F.Message.TeleportFailed); T.eq(w.returned[2], F.Message.TeleportFailed)
	T.eq(Q.isLaunching(tr, 1), false); T.eq(zone.phase, Q.ZonePhase.Waiting)
end)
T.test("konfigurasi gagal disimpan: TIDAK teleport, semua dikembalikan", function()
	local tr = Q.newLaunchTracker()
	local w = world({ present = { 1 }, saveFails = true })
	local zone, plan = queued({ 1 })
	local r = F.run(w.deps, zone, plan, tr)
	T.eq(r.outcome, O.AbortConfigNotSaved); T.eq(w.teleported, nil)
	T.eq(w.returned[1], F.Message.AbortConfigNotSaved)
end)
T.test("reserve gagal: tidak menyimpan, tidak teleport", function()
	local tr = Q.newLaunchTracker()
	local w = world({ present = { 1 }, reserveFails = true })
	local zone, plan = queued({ 1 })
	local r = F.run(w.deps, zone, plan, tr)
	T.eq(r.outcome, O.AbortNoServer); T.eq(w.saved, nil); T.eq(w.teleported, nil)
end)
T.test("error tak terduga di tengah alur: zona tetap dibuka, pemain dipulihkan", function()
	local tr = Q.newLaunchTracker()
	local w = world({ present = { 1, 2 }, saveError = true })
	local zone, plan = queued({ 1, 2 })
	local r = F.run(w.deps, zone, plan, tr)
	T.eq(r.outcome, O.Error)
	T.eq(zone.phase, Q.ZonePhase.Waiting)
	T.eq(Q.isLaunching(tr, 1), false); T.eq(w.returned[2], F.Message.Error)
end)
T.test("Studio / Place ID kosong: dilewati, semua dikembalikan", function()
	local tr = Q.newLaunchTracker()
	local w = world({ present = { 1 }, teleportEnabled = false })
	local zone, plan = queued({ 1 })
	local r = F.run(w.deps, zone, plan, tr)
	T.eq(r.outcome, O.SkippedStudio); T.eq(#w.steps, 0)
	T.eq(Q.isLaunching(tr, 1), false); T.eq(zone.phase, Q.ZonePhase.Waiting)
end)

-- Review final #2: setiap keputusan punya pesan yang tepat
T.test("pesan per keputusan batal", function()
	local LD = Q.LaunchDecision
	T.eq(F.messageFor(LD.AbortNoPlayers), F.Message.AbortNoPlayers)
	T.eq(F.messageFor(LD.AbortNoServer), F.Message.AbortNoServer)
	T.eq(F.messageFor(LD.AbortConfigNotSaved), F.Message.AbortConfigNotSaved)
	T.eq(F.messageFor("Unknown"), F.Message.Error)
	T.truthy(F.Message.AbortNoPlayers ~= F.Message.AbortConfigNotSaved, "pesan berbeda")
end)
T.test("AbortNoPlayers tidak memakai pesan gagal simpan", function()
	-- Pemain 2 masih di server tapi sudah tidak terdaftar aktif (isPresent palsu false saat refresh,
	-- true saat pengembalian) untuk memastikan pesan yang dipakai adalah AbortNoPlayers.
	local calls = 0
	local w = world({ present = { 1 } })
	w.deps.isPresent = function(id)
		calls += 1
		return calls > 1 -- false saat refresh, true saat dikembalikan
	end
	local zone, plan = queued({ 1 })
	local r = F.run(w.deps, zone, plan, Q.newLaunchTracker())
	T.eq(r.outcome, O.AbortNoPlayers)
	T.eq(w.returned[1], F.Message.AbortNoPlayers)
end)

T.finish("LaunchFlow")
