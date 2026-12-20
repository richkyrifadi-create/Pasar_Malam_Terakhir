--!strict
-- PowerPanelConfig — nilai tuning panel listrik (dibaca PowerPanelService).
local deepFreeze = require(script.Parent.Parent.Util.DeepFreeze)

return deepFreeze({
	ObjectText = "Panel Listrik",
	InstallActionText = "Pasang Sekring (%d)", -- %d = jumlah sekring yang akan dipasang
	ActivateActionText = "Nyalakan Panel",
	InstallHoldDuration = 0.8,
	ActivateHoldDuration = 1.5, -- sedikit lebih lama: momen penting
	PromptMaxDistance = 8,
	ServerMaxDistance = 12,
	RequiresLineOfSight = true,
	InteractCooldown = 0.5,

	SlotOffColor = Color3.fromRGB(60, 30, 30),
	SlotOnColor = Color3.fromRGB(90, 255, 120),
	LeverOnColor = Color3.fromRGB(90, 255, 120),
})
