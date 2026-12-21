--!strict
--[[
	AudioConfig — suara umpan balik objektif (diputar di client).

	Default memakai suara bawaan client Roblox (rbxasset://) supaya tidak
	bergantung pada aset Creator Store. Kalau suaranya kurang cocok atau
	tidak terdengar, ganti SoundId dengan aset audio milikmu
	("rbxassetid://<id>") dari Creator Store. Kosongkan SoundId ("") untuk mematikan.
]]
local deepFreeze = require(script.Parent.Parent.Util.DeepFreeze)

return deepFreeze({
	Feedback = {
		FuseCollected = { SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.5, PlaybackSpeed = 1.15 },
		FuseInstalled = { SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.5, PlaybackSpeed = 0.8 },
		PanelPowered = { SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.8, PlaybackSpeed = 0.5 },
		PlayerEscaped = { SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.6, PlaybackSpeed = 1.4 },
		MatchCompleted = { SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.8, PlaybackSpeed = 1.0 },
	},
})
