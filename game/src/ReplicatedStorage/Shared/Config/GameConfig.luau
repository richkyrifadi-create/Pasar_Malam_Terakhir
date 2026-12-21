--!strict
--[[
	GameConfig — pengaturan umum game (dibaca server DAN client).

	Semua angka yang bisa di-tuning ada di sini, bukan di dalam logika.
	Config per sistem:
	  - FuseConfig, PowerPanelConfig, AudioConfig (Fase B)
	  - EnemyConfig   (Fase C, Pak Darto)
	  - HidingConfig  (Fase D)
]]

local deepFreeze = require(script.Parent.Parent.Util.DeepFreeze)
local ObjectiveRules = require(script.Parent.Parent.Objective.ObjectiveRules)

local GameConfig = {
	GameTitle = "Pasar Malam Terakhir",
	Version = "0.2.0-faseB",

	-- Jumlah pemain dirancang 1-4. Batas sebenarnya diatur di
	-- Game Settings > Places > Max Players (tidak bisa diatur lewat script).
	MaxPlayers = 4,

	-- Pengaturan karakter pemain (diterapkan server setiap karakter muncul)
	Player = {
		WalkSpeed = 12, -- jalan pelan & tegang; lari ditambahkan di Fase D/E
		JumpHeight = 4, -- cukup untuk naik tangga kecil, tidak bisa lompati pagar (12 stud)
		-- Kamera dibatasi dekat supaya pemain tidak bisa "mengintip" dari atas tembok
		CameraMinZoomDistance = 0.5,
		CameraMaxZoomDistance = 12,
		-- Shift dipakai untuk lari nanti, jadi shift-lock dimatikan
		AllowShiftLock = false,
	},

	-- Pencahayaan malam: gelap tapi tetap bisa dinavigasi di layar HP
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

	-- Kabut tipis (Atmosphere). Density terlalu tinggi bikin frustrasi di HP.
	Atmosphere = {
		Density = 0.36,
		Offset = 0.15,
		Color = Color3.fromRGB(70, 66, 86),
		Decay = Color3.fromRGB(34, 30, 44),
		Glare = 0,
		Haze = 1.4,
	},

	-- Warna redup / agak pucat
	ColorCorrection = {
		Saturation = -0.3,
		Contrast = 0.08,
		Brightness = 0.02,
		TintColor = Color3.fromRGB(225, 228, 245),
	},

	-- Nama folder di Workspace yang wajib ada & jumlah minimal isinya
	Map = {
		-- Mengikuti docs/TECHNICAL_ARCHITECTURE.md
		Folders = {
			Map = "Map",
			FuseSpawns = "FuseSpawns",
			Enemy = "Enemy", -- berisi PatrolPoints (dan model Pak Darto di Fase C)
			HidingSpots = "HidingSpots",
			Objectives = "Objectives", -- berisi ElectricalPanel
		},
		MinFuseSpawns = 5,
		MinFuseZones = 5, -- tiap sekring sebaiknya dari zona berbeda
		MinPatrolPoints = 8,
		MinHidingSpots = 6,
		-- Marker (titik sekring/patroli) terlihat di Studio, disembunyikan saat game jalan
		HideMarkersAtRuntime = true,
	},

	-- Nama tag CollectionService yang dipakai lintas sistem
	Tags = {
		FuseSpawn = "FuseSpawn",
		PatrolPoint = "PatrolPoint",
		HidingSpot = "HidingSpot",
		ElectricalPanel = "ElectricalPanel",
		MainGate = "MainGate",
		EscapeZone = "EscapeZone",
		EscapeGatePassage = "EscapeGatePassage", -- jalur gerbang yang wajib dilewati
		MarketBounds = "MarketBounds", -- area dalam pagar pasar
		Fuse = "Fuse", -- sekring yang di-spawn saat runtime
		FlickerLight = "FlickerLight",
	},

	-- Fase permainan di ReplicatedStorage.GameState (atribut "Phase").
	-- Sumbernya ObjectiveRules.Phase supaya server, client, dan tes memakai nama yang sama.
	-- Loading -> Exploring -> PowerRestored -> Completed
	Phases = ObjectiveRules.Phase,

	-- Gerbang & pelarian (keputusan Richky 2026-12-20: menang = keluar lewat gerbang)
	Escape = {
		GateOpenDuration = 3, -- detik animasi gerbang turun ke tanah
		GateSinkDepth = 11.5, -- seberapa dalam gerbang turun
		CheckInterval = 0.2, -- detik antar pengecekan posisi pemain di escape trigger
		-- Anti-teleport (lihat ObjectiveRules.stepEscapeTracker):
		MaxPlausibleSpeed = 40, -- stud/detik; jauh di atas kecepatan lari normal
		PlausibilityMargin = 8, -- toleransi stud per sampel
		MaxSampleElapsed = 1, -- detik; selang lebih lama tidak menambah jarak yang diizinkan
		MaxRejectStreak = 10, -- sampel ditolak berturut-turut sebelum baseline diatur ulang (progres direset)
	},

	Debug = {
		-- Cetak laporan validasi map ke Output saat server mulai
		PrintMapReport = true,
		-- Tulis alasan interaksi yang ditolak server (jarak, cooldown, dll) ke Output
		LogRejectedInteractions = true,
	},
}

return deepFreeze(GameConfig)
