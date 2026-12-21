--!strict
-- EnemyConfig — nilai tuning AI Pak Darto dan konsekuensi tertangkap.
local deepFreeze = require(script.Parent.Parent.Util.DeepFreeze)

return deepFreeze({
	Name = "Pak Darto",
	DetectionRange = 62,
	FieldOfView = 110, -- derajat
	CaptureRange = 4.5,
	PatrolSpeed = 8,
	ChaseSpeed = 15,
	SearchDuration = 6,
	InvestigateTimeout = 5,
	IdleDuration = 1.5,
	ThinkInterval = 0.1, -- detik antar keputusan AI (0,2 terlalu lambat untuk kejar mulus)
	RepathInterval = 1.25, -- repath saat patroli/investigasi
	ChaseRepathInterval = 0.5, -- repath saat mengejar target yang jauh/terhalang
	DirectChaseRange = 24, -- target terlihat dalam jarak ini dikejar lurus tanpa pathfinding
	-- Probe jalur kejar lurus: spherecast di bawah pusat root (setinggi lutut-dada).
	DirectChaseProbeHeightOffset = -1.4,
	DirectChaseProbeRadius = 1.2,
	WaypointReachDistance = 3.5,
	InitialDetectionDelay = 8,
	SpawnSafeRadius = 28, -- juga dipakai untuk membuang patrol point dekat spawn
	SpawnSafeDuration = 8, -- detik perlindungan zona spawn setelah respawn/capture (bukan permanen)
	PatrolStuckTimeout = 6,
	PatrolProgressDistance = 1,
	AgentRadius = 2,
	AgentHeight = 5,
	CaptureDuration = 6,
	CaptureProtectionDuration = 3,
	-- Pak Darto menahan posisi di depan pemain selama urutan capture. Selesai saat pemain
	-- dipindah ke spawn; batas ini hanya pengaman kalau atribut Captured tidak pernah reset.
	CaptureHoldMaxDuration = 6.5,
	CaptureSpawnOffset = Vector3.new(0, 3, 0),
	-- Warna placeholder rig blocky; model final/animasi bisa menggantinya.
	BodyColor = Color3.fromRGB(62, 54, 48),
	ShirtColor = Color3.fromRGB(105, 48, 38),
	PantsColor = Color3.fromRGB(35, 34, 38),
})
