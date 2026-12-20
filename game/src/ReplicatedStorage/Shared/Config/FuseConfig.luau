--!strict
-- FuseConfig — nilai tuning sistem sekring (dibaca FuseService & client).
local deepFreeze = require(script.Parent.Parent.Util.DeepFreeze)

return deepFreeze({
	FusesRequired = 5,

	-- Interaksi (ProximityPrompt)
	ActionText = "Ambil Sekring",
	ObjectText = "Sekring",
	HoldDuration = 0.5,
	PromptMaxDistance = 8, -- jarak prompt muncul di client
	-- Server menolak jika lebih jauh dari ini. Sedikit lebih besar dari prompt
	-- supaya pemain dengan ping tinggi tidak ditolak tanpa alasan.
	ServerMaxDistance = 12,
	RequiresLineOfSight = true, -- tidak bisa diambil menembus tembok
	InteractCooldown = 0.4, -- detik antar percobaan per pemain (anti-spam)

	-- Tampilan sekring
	Size = Vector3.new(0.8, 1.6, 0.8),
	Color = Color3.fromRGB(255, 196, 40),
	LightColor = Color3.fromRGB(255, 190, 90),
	LightRange = 9,
	LightBrightness = 1.4,
})
