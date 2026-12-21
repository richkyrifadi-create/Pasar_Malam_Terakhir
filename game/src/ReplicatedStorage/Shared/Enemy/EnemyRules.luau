--!strict
--[[
	EnemyRules — aturan AI Pak Darto yang MURNI (tanpa API Roblox).

	EnemyService memakai fungsi-fungsi ini untuk keputusan yang mudah salah
	(zona aman spawn, syarat tangkap, kejar langsung, selesai menahan tangkapan).
	Karena hanya menerima angka/boolean, modul ini diuji otomatis di game/tests.

	Keputusan Richky (2026-12-21):
	  - Zona aman spawn hanya berlaku SEBENTAR setelah respawn / capture,
	    bukan perlindungan permanen di sekitar spawn dan gerbang.
	  - Setelah menangkap, Pak Darto menahan posisinya di depan pemain sampai
	    urutan capture selesai, baru kembali berpatroli.
]]

local EnemyRules = {}

local function isFiniteNumber(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

-- Pemain dilindungi zona aman hanya jika masih dalam jendela waktu
-- (now < safeUntil) DAN masih berada di dalam radius spawn.
function EnemyRules.isSpawnSafe(distanceToSpawn: number, now: number, safeUntil: number?, radius: number): boolean
	if safeUntil == nil or not isFiniteNumber(safeUntil) then return false end
	if now >= safeUntil then return false end
	if not isFiniteNumber(distanceToSpawn) then return false end
	return distanceToSpawn <= radius
end

export type CaptureContext = {
	distance: number,
	captureRange: number,
	protected: boolean, -- Captured / CaptureProtected / Escaped
	spawnSafe: boolean,
	hasLineOfSight: boolean,
}

-- Syarat tangkap TIDAK memakai field of view: kalau Pak Darto sudah sedekat
-- jarak tangkap, pemain tertangkap walau sedikit berada di samping/belakangnya.
-- Line-of-sight tetap wajib supaya tidak menangkap menembus dinding tipis.
function EnemyRules.canCapture(c: CaptureContext): boolean
	if c.protected or c.spawnSafe then return false end
	if not isFiniteNumber(c.distance) or c.distance < 0 then return false end
	if c.distance > c.captureRange then return false end
	return c.hasLineOfSight
end

-- Dekat + terlihat langsung: kejar lurus dengan MoveTo tiap tick (mulus),
-- tanpa menunggu pathfinding yang hanya dihitung ulang per interval.
function EnemyRules.shouldDirectChase(distance: number, directRange: number, hasLineOfSight: boolean): boolean
	if not hasLineOfSight then return false end
	if not isFiniteNumber(distance) then return false end
	return distance <= directRange
end

export type HoldContext = {
	elapsed: number,
	holdDuration: number,
	targetPresent: boolean, -- pemain masih di server
	targetStillCaptured: boolean, -- atribut Captured masih true (belum dipindah ke spawn)
}

-- Pak Darto selesai menahan tangkapan jika pemain sudah dipindah ke spawn,
-- pemain keluar dari server, atau batas waktu tercapai (pengaman).
function EnemyRules.isCaptureHoldDone(c: HoldContext): boolean
	if not c.targetPresent then return true end
	if not c.targetStillCaptured then return true end
	return c.elapsed >= c.holdDuration
end

return EnemyRules
