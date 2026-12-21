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
	ThinkInterval = 0.2,
	RepathInterval = 1.25,
	WaypointReachDistance = 3.5,
	InitialDetectionDelay = 8,
	SpawnSafeRadius = 28,
	PatrolStuckTimeout = 6,
	PatrolProgressDistance = 1,
	AgentRadius = 2,
	AgentHeight = 5,
	CaptureDuration = 6,
	CaptureProtectionDuration = 3,
	CaptureSpawnOffset = Vector3.new(0, 3, 0),
	-- Warna placeholder rig blocky; model final/animasi bisa menggantinya.
	BodyColor = Color3.fromRGB(62, 54, 48),
	ShirtColor = Color3.fromRGB(105, 48, 38),
	PantsColor = Color3.fromRGB(35, 34, 38),
})
