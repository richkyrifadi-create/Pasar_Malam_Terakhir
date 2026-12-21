--!nocheck
local T = load_module("tests/TestKit.luau")
local R = load_module("src/ReplicatedStorage/Shared/Objective/ObjectiveRules.luau")
local P, Reason, A = R.Phase, R.Reason, R.PanelAction

local function ctx(over)
	local c = { phase = P.Exploring, alive = true, escaped = false, distance = 3, maxDistance = 12, onCooldown = false,
		alreadyCollected = false, collected = 0, installed = 0, required = 5, powered = false }
	for k, v in pairs(over or {}) do c[k] = v end
	return c
end

print("ObjectiveRules")
T.test("sekring bisa diambil dalam kondisi normal", function()
	local ok, why = R.canCollectFuse(ctx())
	T.eq(ok, true); T.eq(why, nil)
end)
T.test("sekring yang sudah diambil ditolak (anti-duplikat)", function()
	local ok, why = R.canCollectFuse(ctx({ alreadyCollected = true }))
	T.eq(ok, false); T.eq(why, Reason.AlreadyCollected)
end)
T.test("terlalu jauh ditolak", function()
	local ok, why = R.canCollectFuse(ctx({ distance = 12.01 }))
	T.eq(ok, false); T.eq(why, Reason.TooFar)
end)
T.test("jarak NaN/inf (karakter hilang) ditolak", function()
	T.eq((R.canCollectFuse(ctx({ distance = 0 / 0 }))), false)
	T.eq((R.canCollectFuse(ctx({ distance = math.huge }))), false)
end)
T.test("pemain mati ditolak", function()
	local _, why = R.canCollectFuse(ctx({ alive = false }))
	T.eq(why, Reason.NotAlive)
end)
T.test("cooldown ditolak", function()
	local _, why = R.canCollectFuse(ctx({ onCooldown = true }))
	T.eq(why, Reason.Cooldown)
end)
T.test("di luar fase Exploring ditolak", function()
	for _, ph in ipairs({ P.Loading, P.PowerRestored, P.Completed }) do
		local _, why = R.canCollectFuse(ctx({ phase = ph }))
		T.eq(why, Reason.WrongPhase, ph)
	end
end)
T.test("pemain yang sudah kabur tidak bisa interaksi", function()
	local _, why = R.canCollectFuse(ctx({ escaped = true }))
	T.eq(why, Reason.Escaped)
end)

T.test("panelAction: urutan None -> Install -> Activate -> None", function()
	T.eq(R.panelAction({ collected = 0, installed = 0, required = 5, powered = false }), A.None)
	T.eq(R.panelAction({ collected = 2, installed = 0, required = 5, powered = false }), A.Install)
	T.eq(R.panelAction({ collected = 2, installed = 2, required = 5, powered = false }), A.None)
	T.eq(R.panelAction({ collected = 5, installed = 2, required = 5, powered = false }), A.Install)
	T.eq(R.panelAction({ collected = 5, installed = 5, required = 5, powered = false }), A.Activate)
	T.eq(R.panelAction({ collected = 5, installed = 5, required = 5, powered = true }), A.None)
end)
T.test("panel menolak aktivasi sebelum 5/5", function()
	local ok, why = R.canActivatePanel(ctx({ collected = 4, installed = 4 }))
	T.eq(ok, false); T.eq(why, Reason.NotEnoughFuses)
end)
T.test("panel menerima aktivasi pada 5/5", function()
	local ok = R.canActivatePanel(ctx({ collected = 5, installed = 5 }))
	T.eq(ok, true)
end)
T.test("panel tidak bisa diaktifkan dua kali", function()
	local _, why = R.canActivatePanel(ctx({ collected = 5, installed = 5, powered = true }))
	T.eq(why, Reason.AlreadyPowered)
end)
T.test("pasang sekring tanpa sekring baru ditolak", function()
	local _, why = R.canInstallFuses(ctx({ collected = 3, installed = 3 }))
	T.eq(why, Reason.NothingToInstall)
	T.eq((R.canInstallFuses(ctx({ collected = 3, installed = 1 }))), true)
end)

T.test("isInsideBox", function()
	T.eq(R.isInsideBox(0, 0, 0, 24, 8, 14), true)
	T.eq(R.isInsideBox(12, 4, 7, 24, 8, 14), true)
	T.eq(R.isInsideBox(12.1, 0, 0, 24, 8, 14), false)
	T.eq(R.isInsideBox(0, 0, -7.5, 24, 8, 14), false)
end)
T.test("isPlausibleMove menangkap teleport", function()
	T.eq(R.isPlausibleMove(5, 0.25, 30, 6), true)
	T.eq(R.isPlausibleMove(60, 0.25, 30, 6), false)
	T.eq(R.isPlausibleMove(1, -1, 30, 6), true)
end)
T.test("evaluateEscape: menang hanya jika semua pemain kabur", function()
	local s = R.evaluateEscape({})
	T.eq(s.complete, false, "tanpa pemain")
	s = R.evaluateEscape({ true, false })
	T.eq(s.complete, false); T.eq(s.escaped, 1); T.eq(s.total, 2)
	s = R.evaluateEscape({ true, true })
	T.eq(s.complete, true)
	T.eq(R.evaluateEscape({ true }).complete, true, "solo")
end)

local function st(over)
	local s = { phase = P.Exploring, collected = 0, installed = 0, required = 5, powered = false, gateOpen = false,
		localEscaped = false, escapedCount = 0, playerCount = 1 }
	for k, v in pairs(over or {}) do s[k] = v end
	return s
end
T.test("objectiveFor mengikuti alur objektif", function()
	T.eq((R.objectiveFor(st({ phase = P.Loading }))), "Loading")
	T.eq((R.objectiveFor(st())), "Collect")
	T.eq((R.objectiveFor(st({ collected = 5, installed = 3 }))), "Install")
	T.eq((R.objectiveFor(st({ collected = 5, installed = 5 }))), "Activate")
	T.eq((R.objectiveFor(st({ phase = P.PowerRestored, powered = true }))), "GateOpening")
	T.eq((R.objectiveFor(st({ phase = P.PowerRestored, powered = true, gateOpen = true }))), "Escape")
	T.eq((R.objectiveFor(st({ phase = P.PowerRestored, localEscaped = true }))), "WaitingForTeam")
	T.eq((R.objectiveFor(st({ phase = P.Completed, localEscaped = true }))), "Completed")
end)
T.test("panel menyala BUKAN kemenangan (objektif tetap 'Escape')", function()
	local key = R.objectiveFor(st({ phase = P.PowerRestored, powered = true, gateOpen = true }))
	T.truthy(key ~= "Completed")
end)
T.test("objectiveFor menampilkan progres", function()
	local _, text = R.objectiveFor(st({ collected = 3 }))
	T.truthy(string.find(text, "3/5", 1, true), text)
end)
T.test("feedbackText", function()
	T.eq(R.feedbackText({ kind = "FuseCollected", by = "Andi", count = 2, required = 5 }, "Budi"), "Andi menemukan sekring (2/5)")
	T.eq(R.feedbackText({ kind = "FuseCollected", by = "Budi", count = 2, required = 5 }, "Budi"), "Kamu menemukan sekring (2/5)")
	T.eq(R.feedbackText({ kind = "Unknown" }, "Budi"), nil)
end)

-- ---------------------------------------------------------------------------
-- Pelacak pelarian (review GPT PR #2)
-- Geometri meniru map: pasar z < 129, jalur gerbang z 123..135, EscapeZone z 134..148
-- ---------------------------------------------------------------------------
local LIM = { maxSpeed = 40, margin = 8, maxElapsed = 1, maxRejectStreak = 10 }
local ES = R.EscapeStep
local function sample(z, t, x)
	x = x or 0
	return {
		x = x, y = 3, z = z, t = t,
		inMarket = z < 129 and math.abs(x) < 149,
		inGate = z >= 123 and z <= 135 and math.abs(x) <= 10,
		inZone = z >= 134 and z <= 148 and math.abs(x) <= 14,
	}
end
-- Jalan lurus dari z0 ke z1 dengan kecepatan v, sampel tiap dt; kembalikan hasil terakhir & waktu
local function walk(tr, z0, z1, t0, v, dt)
	local t, z, res = t0, z0, nil
	while true do
		res = R.stepEscapeTracker(tr, sample(z, t), LIM)
		if res == ES.Escaped or z >= z1 then return res, t end
		z = math.min(z + v * dt, z1); t += dt
	end
end

T.test("escape sah: jalan dari spawn lewat gerbang ke zona", function()
	local tr = R.newEscapeTracker()
	local res = walk(tr, 116, 141, 0, 12, 0.2)
	T.eq(res, ES.Escaped)
end)
T.test("escape sah juga saat lari cepat (22 stud/s)", function()
	local tr = R.newEscapeTracker()
	T.eq((walk(tr, 100, 141, 0, 22, 0.2)), ES.Escaped)
end)
T.test("GPT: normal -> teleport ke zona ditolak -> tetap di zona -> BELUM kabur", function()
	local tr = R.newEscapeTracker()
	T.eq(R.stepEscapeTracker(tr, sample(60, 0.0), LIM), ES.Tracking)
	T.eq(R.stepEscapeTracker(tr, sample(62, 0.2), LIM), ES.Tracking)
	-- teleport 78 stud dalam 0.2 detik
	T.eq(R.stepEscapeTracker(tr, sample(140, 0.4), LIM), ES.Rejected)
	-- diam di zona beberapa tick: baseline lama (z=62) tetap dipakai -> terus ditolak
	for i = 1, 8 do
		local res = R.stepEscapeTracker(tr, sample(140, 0.4 + i * 0.2), LIM)
		T.truthy(res ~= ES.Escaped, "tick " .. i)
	end
	T.eq(tr.passedGate, false)
end)
T.test("menunggu lama tidak membuat teleport jadi wajar (maxElapsed)", function()
	local tr = R.newEscapeTracker()
	R.stepEscapeTracker(tr, sample(60, 0), LIM)
	-- 9 detik kemudian, lompat 80 stud: batas = 40*1 + 8 = 48 -> ditolak
	T.eq(R.stepEscapeTracker(tr, sample(140, 9), LIM), ES.Rejected)
end)
T.test("ditolak terus -> baseline ulang di zona, progres direset, tetap BELUM kabur", function()
	local tr = R.newEscapeTracker()
	R.stepEscapeTracker(tr, sample(60, 0), LIM)
	local last
	for i = 1, 10 do
		last = R.stepEscapeTracker(tr, sample(140, i * 0.2), LIM)
	end
	T.eq(last, ES.Rebaselined)
	T.eq(tr.seenInside, false); T.eq(tr.passedGate, false)
	-- diam di zona: wajar, tapi belum pernah terlihat di pasar -> tidak kabur
	for i = 11, 20 do
		T.truthy(R.stepEscapeTracker(tr, sample(140, i * 0.2), LIM) ~= ES.Escaped)
	end
end)
T.test("teleport ke jalur gerbang lalu jalan ke zona: ditolak (gerbang tidak terhitung)", function()
	local tr = R.newEscapeTracker()
	R.stepEscapeTracker(tr, sample(20, 0), LIM)
	T.eq(R.stepEscapeTracker(tr, sample(128, 0.2), LIM), ES.Rejected)
	T.eq(R.stepEscapeTracker(tr, sample(136, 0.4), LIM), ES.Rejected)
	T.eq(tr.passedGate, false)
end)
T.test("berada di luar pagar sebelum diamati (mis. noclip) tidak langsung kabur", function()
	local tr = R.newEscapeTracker()
	-- sampel pertama sudah di zona
	T.eq(R.stepEscapeTracker(tr, sample(140, 0), LIM), ES.Tracking)
	T.eq(R.stepEscapeTracker(tr, sample(141, 0.2), LIM), ES.Tracking)
	T.eq(tr.seenInside, false)
end)
T.test("lag/rubber-band di dalam pasar pulih dan tetap bisa kabur", function()
	local tr = R.newEscapeTracker()
	R.stepEscapeTracker(tr, sample(0, 0), LIM)
	-- server tiba-tiba melihat pemain 60 stud jauhnya berkali-kali (rubber-band)
	local t = 0
	for i = 1, 10 do t += 0.2; R.stepEscapeTracker(tr, sample(60, t), LIM) end
	T.eq(tr.hasBaseline, true); T.eq(tr.z, 60)
	-- lanjut jalan normal ke luar gerbang
	T.eq((walk(tr, 60, 141, t + 0.2, 12, 0.2)), ES.Escaped)
end)
T.test("jalan memutar di luar jalur gerbang (x jauh) tidak mengaktifkan passedGate", function()
	local tr = R.newEscapeTracker()
	R.stepEscapeTracker(tr, sample(120, 0, 40), LIM)
	R.stepEscapeTracker(tr, sample(124, 0.2, 40), LIM)
	T.eq(tr.passedGate, false)
end)

T.finish("ObjectiveRules")
