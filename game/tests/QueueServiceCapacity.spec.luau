--!nocheck
--[[
	Simulasi QueueService (place Lobby) ASLI dengan API Roblox palsu (tests/LobbyHarness.luau).
	Mengaudit kapasitas zona (L4) dan tiga perbaikan Richky 2026-12-21:
	  1. pesan penuh memakai MaxPlayersPerZone,
	  2. titik keluar cadangan + tanpa pesan berulang kalau ExitPoint hilang,
	  3. pindah dari zona A ke zona B yang penuh tidak menghilangkan slot di A.
	Bukan pengganti playtest Studio.
]]
local T = load_module("tests/TestKit.luau")
local H = load_module("tests/LobbyHarness.luau")

print("QueueServiceCapacity")

-- Skenario 1: kapasitas default (4) ----------------------------------------------
do
	local w = H.newWorld()
	local HARD = w.zones.Hard
	for id = 1, 5 do w.addPlayer(id) end
	local ps = w.players

	T.test("4 pemain masuk zona Hard: semua antre, 4/4, hitung mundur 15 dtk", function()
		for id = 1, 4 do w.stepInto(ps[id], HARD) end
		w.poll()
		T.eq(HARD:GetAttribute("Count"), 4)
		T.eq(HARD:GetAttribute("MaxPlayers"), 4)
		T.eq(HARD:GetAttribute("Phase"), "Counting")
		T.eq(HARD:GetAttribute("Deadline"), w.clock + 15)
		for id = 1, 4 do T.eq(ps[id]:GetAttribute("QueuedDifficulty"), "Hard") end
	end)

	local deadlineBefore
	T.test("pemain ke-5 masuk: ditolak, tetap 4/4, dipindah keluar, pesan (4/4)", function()
		deadlineBefore = HARD:GetAttribute("Deadline")
		w.clock += 2
		w.stepInto(ps[5], HARD)
		w.poll()
		T.eq(HARD:GetAttribute("Count"), 4)
		T.eq(ps[5]:GetAttribute("QueuedDifficulty"), "")
		T.eq(w.isInside(ps[5], HARD), false, "pemain 5 sudah di luar zona")
		local texts = w.noticesFor(ps[5])
		T.eq(#texts, 1)
		T.truthy(string.find(texts[1], "penuh (4/4)", 1, true), "pesan penuh (4/4): " .. texts[1])
	end)

	T.test("hitung mundur & anggota 4 pemain tidak terganggu oleh pemain ke-5", function()
		T.eq(HARD:GetAttribute("Deadline"), deadlineBefore)
		T.eq(HARD:GetAttribute("Phase"), "Counting")
		for id = 1, 4 do
			T.eq(ps[id]:GetAttribute("QueuedDifficulty"), "Hard")
			T.eq(w.isInside(ps[id], HARD), true)
		end
	end)

	T.test("pemain ke-5 yang terus mencoba masuk tetap ditolak tiap kali", function()
		for _ = 1, 3 do
			w.clock += 0.25
			w.stepInto(ps[5], HARD)
			w.poll()
			T.eq(HARD:GetAttribute("Count"), 4)
			T.eq(w.isInside(ps[5], HARD), false)
		end
		T.eq(HARD:GetAttribute("Deadline"), deadlineBefore)
	end)

	T.test("pemain ke-5 tidak masuk daftar rombongan saat waktu habis", function()
		w.clock = deadlineBefore
		w.poll()
		T.eq(#w.spawned, 1, "satu keberangkatan")
		local plan = w.spawned[1].args[2]
		T.eq(#plan.members, 4)
		for _, id in ipairs(plan.members) do T.truthy(id ~= 5, "pemain 5 bukan anggota") end
		T.eq(HARD:GetAttribute("Phase"), "Launching")
	end)
end

-- Skenario 2: pesan mengikuti MaxPlayersPerZone ------------------------------------
do
	local w = H.newWorld({ maxPlayers = 3 })
	local NORMAL = w.zones.Normal
	for id = 1, 4 do w.addPlayer(id) end

	T.test("[Temuan 1] MaxPlayersPerZone = 3: pemain ke-4 ditolak, pesan (3/3) bukan (4/4)", function()
		for id = 1, 3 do w.stepInto(w.players[id], NORMAL) end
		w.poll()
		T.eq(NORMAL:GetAttribute("Count"), 3)
		T.eq(NORMAL:GetAttribute("MaxPlayers"), 3)
		w.stepInto(w.players[4], NORMAL)
		w.poll()
		T.eq(NORMAL:GetAttribute("Count"), 3)
		local texts = w.noticesFor(w.players[4])
		T.eq(#texts, 1)
		T.truthy(string.find(texts[1], "(3/3)", 1, true), "pesan (3/3): " .. texts[1])
		T.eq(string.find(texts[1], "4/4", 1, true), nil, "tidak ada 4/4")
	end)
end

-- Skenario 3: ExitPoint zona Hard hilang -------------------------------------------
do
	local w = H.newWorld({ missingExit = { Hard = true } })
	local HARD = w.zones.Hard
	for id = 1, 5 do w.addPlayer(id) end
	local p5 = w.players[5]

	T.test("[Temuan 2] ExitPoint hilang: server memberi peringatan saat Init", function()
		local found = false
		for _, msg in ipairs(w.warnings) do
			if string.find(msg, "ExitPoint", 1, true) and string.find(msg, "Hard", 1, true) then found = true end
		end
		T.truthy(found, "warning ExitPoint")
	end)

	T.test("[Temuan 2] ExitPoint hilang: pemain ke-5 tetap dipindah ke titik cadangan di luar zona", function()
		for id = 1, 4 do w.stepInto(w.players[id], HARD) end
		w.poll()
		w.stepInto(p5, HARD)
		w.poll()
		T.eq(HARD:GetAttribute("Count"), 4)
		T.eq(w.isInside(p5, HARD), false, "di luar zona")
		-- Titik cadangan = posisi ExitPoint dari build_lobby.py (x 40, z -5), 3 stud di atas lantai.
		local pos = p5._root.Position
		T.eq(pos.X, 40); T.eq(pos.Z, -5); T.eq(pos.Y, 3.5)
		T.eq(#w.noticesFor(p5), 1)
	end)

	T.test("[Temuan 2] pemain yang terus masuk tiap 0,25 dtk tidak dibanjiri pesan", function()
		local before = #w.noticesFor(p5)
		for _ = 1, 8 do -- 2 detik
			w.clock += 0.25
			w.stepInto(p5, HARD)
			w.poll()
			T.eq(w.isInside(p5, HARD), false)
		end
		T.eq(#w.noticesFor(p5) - before, 0, "tidak ada pesan ulang dalam cooldown")
		w.clock += 1.5 -- lewat cooldown 3 dtk sejak pesan pertama
		w.stepInto(p5, HARD)
		w.poll()
		T.eq(#w.noticesFor(p5) - before, 1, "pesan muncul lagi setelah cooldown")
		T.eq(HARD:GetAttribute("Count"), 4)
	end)
end

-- Skenario 4: pindah dari zona A ke zona B yang penuh ------------------------------
do
	local w = H.newWorld()
	local EASY, NORMAL, HARD = w.zones.Easy, w.zones.Normal, w.zones.Hard
	for id = 1, 5 do w.addPlayer(id) end
	local p5 = w.players[5]
	local easyDeadline

	T.test("[Temuan 3] pemain di Easy pindah ke Normal yang penuh: slot Easy tetap", function()
		for id = 1, 4 do w.stepInto(w.players[id], NORMAL) end
		w.stepInto(p5, EASY)
		w.poll()
		T.eq(NORMAL:GetAttribute("Count"), 4)
		T.eq(EASY:GetAttribute("Count"), 1)
		easyDeadline = EASY:GetAttribute("Deadline")
		local normalDeadline = NORMAL:GetAttribute("Deadline")

		w.clock += 1
		w.stepInto(p5, NORMAL)
		w.poll()
		T.eq(p5:GetAttribute("QueuedDifficulty"), "Easy")
		T.eq(EASY:GetAttribute("Count"), 1)
		T.eq(EASY:GetAttribute("Phase"), "Counting")
		T.eq(EASY:GetAttribute("Deadline"), easyDeadline, "countdown Easy tidak berubah")
		T.eq(NORMAL:GetAttribute("Count"), 4)
		T.eq(NORMAL:GetAttribute("Deadline"), normalDeadline, "countdown Normal tidak berubah")
		T.eq(w.isInside(p5, EASY), true, "dikembalikan ke dalam zona Easy")
		T.eq(w.isInside(p5, NORMAL), false)
		local texts = w.noticesFor(p5)
		T.truthy(string.find(texts[#texts], "tetap di antrean EASY", 1, true), "pesan: " .. texts[#texts])
	end)

	T.test("[Temuan 3] polling berikutnya konsisten: tetap di Easy, tanpa pesan baru", function()
		local before = #w.notices
		w.clock += 0.25
		w.poll()
		T.eq(p5:GetAttribute("QueuedDifficulty"), "Easy")
		T.eq(EASY:GetAttribute("Count"), 1)
		T.eq(EASY:GetAttribute("Deadline"), easyDeadline)
		T.eq(#w.notices, before)
	end)

	T.test("pindah dari Easy ke Hard yang masih kosong tetap berjalan (perilaku lama)", function()
		w.clock += 0.25
		w.stepInto(p5, HARD)
		w.poll()
		T.eq(p5:GetAttribute("QueuedDifficulty"), "Hard")
		T.eq(EASY:GetAttribute("Count"), 0)
		T.eq(EASY:GetAttribute("Phase"), "Waiting")
		T.eq(HARD:GetAttribute("Count"), 1)
	end)

	T.test("L3 tetap: keluar zona ke area kosong = keluar antrean", function()
		w.clock += 0.25
		p5._root.Position = H.v3(0, 3, 30)
		w.poll()
		T.eq(p5:GetAttribute("QueuedDifficulty"), "")
		T.eq(HARD:GetAttribute("Count"), 0)
		T.eq(HARD:GetAttribute("Phase"), "Waiting")
	end)
end

T.finish("QueueServiceCapacity")
