--!nocheck
local T = load_module("tests/TestKit.luau")
local R = load_module("src/ReplicatedStorage/Shared/Enemy/EnemyRules.luau")

local function cap(over)
	local c = { distance = 3, captureRange = 4.5, protected = false, spawnSafe = false, hasLineOfSight = true }
	for k, v in pairs(over or {}) do c[k] = v end
	return c
end

local function hold(over)
	local c = { elapsed = 1, holdDuration = 6.5, targetPresent = true, targetStillCaptured = true }
	for k, v in pairs(over or {}) do c[k] = v end
	return c
end

print("EnemyRules")

-- Zona aman spawn (keputusan Richky: hanya sementara)
T.test("baru respawn + di dalam radius = aman", function()
	T.eq(R.isSpawnSafe(10, 100, 108, 28), true)
end)
T.test("jendela waktu habis = tidak aman walau di spawn", function()
	T.eq(R.isSpawnSafe(10, 108, 108, 28), false)
	T.eq(R.isSpawnSafe(0, 200, 108, 28), false)
end)
T.test("masih dalam jendela tapi sudah keluar radius = tidak aman", function()
	T.eq(R.isSpawnSafe(28.01, 100, 108, 28), false)
end)
T.test("tepat di batas radius masih aman", function()
	T.eq(R.isSpawnSafe(28, 100, 108, 28), true)
end)
T.test("belum pernah diberi jendela (nil) = tidak aman", function()
	T.eq(R.isSpawnSafe(5, 100, nil, 28), false)
end)
T.test("nilai rusak (NaN/inf) tidak memberi perlindungan", function()
	T.eq(R.isSpawnSafe(0 / 0, 100, 108, 28), false)
	T.eq(R.isSpawnSafe(5, 100, math.huge, 28), false)
	T.eq(R.isSpawnSafe(5, 100, 0 / 0, 28), false)
end)

-- Syarat tangkap
T.test("dalam jarak tangkap + terlihat = tertangkap", function()
	T.eq(R.canCapture(cap()), true)
end)
T.test("tepat di batas jarak tangkap = tertangkap", function()
	T.eq(R.canCapture(cap({ distance = 4.5 })), true)
end)
T.test("di luar jarak tangkap = tidak", function()
	T.eq(R.canCapture(cap({ distance = 4.51 })), false)
end)
T.test("pemain terlindungi / sudah tertangkap / kabur = tidak", function()
	T.eq(R.canCapture(cap({ protected = true })), false)
end)
T.test("pemain dalam zona aman spawn = tidak", function()
	T.eq(R.canCapture(cap({ spawnSafe = true })), false)
end)
T.test("terhalang dinding (tanpa LOS) = tidak", function()
	T.eq(R.canCapture(cap({ hasLineOfSight = false })), false)
end)
T.test("jarak NaN/inf/negatif = tidak", function()
	T.eq(R.canCapture(cap({ distance = 0 / 0 })), false)
	T.eq(R.canCapture(cap({ distance = math.huge })), false)
	T.eq(R.canCapture(cap({ distance = -1 })), false)
end)

-- Kejar langsung
T.test("dekat + terlihat = kejar langsung", function()
	T.eq(R.shouldDirectChase(10, 24, true), true)
end)
T.test("jauh = pakai pathfinding", function()
	T.eq(R.shouldDirectChase(30, 24, true), false)
end)
T.test("terhalang = pakai pathfinding walau dekat", function()
	T.eq(R.shouldDirectChase(5, 24, false), false)
end)
T.test("jarak NaN = pakai pathfinding", function()
	T.eq(R.shouldDirectChase(0 / 0, 24, true), false)
end)

-- Menahan tangkapan
T.test("masih tertangkap dan belum habis waktu = tetap menahan", function()
	T.eq(R.isCaptureHoldDone(hold()), false)
end)
T.test("pemain sudah dipindah ke spawn = selesai menahan", function()
	T.eq(R.isCaptureHoldDone(hold({ targetStillCaptured = false })), true)
end)
T.test("pemain keluar server = selesai menahan", function()
	T.eq(R.isCaptureHoldDone(hold({ targetPresent = false })), true)
end)
T.test("batas waktu pengaman tercapai = selesai menahan", function()
	T.eq(R.isCaptureHoldDone(hold({ elapsed = 6.5 })), true)
end)

T.finish("EnemyRules")
