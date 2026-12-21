--!strict
--[[
	GameConfig — pengaturan umum game (dibaca server DAN client).
	Semua angka yang bisa di-tuning berada di config per sistem.
]]
local deepFreeze = require(script.Parent.Parent.Util.DeepFreeze)
local ObjectiveRules = require(script.Parent.Parent.Objective.ObjectiveRules)

local GameConfig = {
	GameTitle = "Pasar Malam Terakhir",
	Version = "0.3.0-faseC",
	MaxPlayers = 4,

	Player = {
		WalkSpeed = 12,
		JumpHeight = 4,
		CameraMinZoomDistance = 0.5,
		CameraMaxZoomDistance = 12,
		AllowShiftLock = false,
	},

	Lighting = {
		ClockTime = 0.5,
		Brightness = 1.2,
		Ambient = Color3.fromRGB(46, 44, 56),
		OutdoorAmbient = Color3.fromRGB(78, 74, 92),
		EnvironmentDiffuseScale = 0.25,
		EnvironmentSpecularScale = 0.2,
		ExposureCompensation = 0.2,
		GlobalShadows = true,
	},

	Atmosphere = {
		Density = 0.36,
		Offset = 0.15,
		Color = Color3.fromRGB(70, 66, 86),
		Decay = Color3.fromRGB(34, 30, 44),
		Glare = 0,
		Haze = 1.4,
	},

	ColorCorrection = {
		Saturation = -0.3,
		Contrast = 0.08,
		Brightness = 0.02,
		TintColor = Color3.fromRGB(225, 228, 245),
	},

	Map = {
		Folders = {
			Map = "Map",
			FuseSpawns = "FuseSpawns",
			Enemy = "Enemy",
			HidingSpots = "HidingSpots",
			Objectives = "Objectives",
		},
		MinFuseSpawns = 5,
		MinFuseZones = 5,
		MinPatrolPoints = 8,
		MinHidingSpots = 6,
		HideMarkersAtRuntime = true,
	},

	Tags = {
		FuseSpawn = "FuseSpawn",
		PatrolPoint = "PatrolPoint",
		HidingSpot = "HidingSpot",
		ElectricalPanel = "ElectricalPanel",
		MainGate = "MainGate",
		EscapeZone = "EscapeZone",
		EscapeGatePassage = "EscapeGatePassage",
		MarketBounds = "MarketBounds",
		Fuse = "Fuse",
		FlickerLight = "FlickerLight",
	},

	Phases = ObjectiveRules.Phase,

	Escape = {
		GateOpenDuration = 3,
		GateSinkDepth = 11.5,
		CheckInterval = 0.2,
		MaxPlausibleSpeed = 40,
		PlausibilityMargin = 8,
		MaxSampleElapsed = 1,
		MaxRejectStreak = 10,
	},

	Debug = {
		PrintMapReport = true,
		LogRejectedInteractions = true,
	},
}

return deepFreeze(GameConfig)
