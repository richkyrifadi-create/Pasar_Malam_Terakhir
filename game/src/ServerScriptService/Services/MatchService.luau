--!strict
--[[
	MatchService — lifecycle match.

	Fase A: pencahayaan, validasi map, state bersama (ReplicatedStorage.GameState).
	Fase B: gerbang, escape trigger, dan kondisi menang.

	Alur (keputusan Richky 2026-12-20):
	  Exploring --(panel menyala)--> PowerRestored --(semua pemain lewat gerbang)--> Completed
	  Menyalakan panel hanya MEMBUKA gerbang. Pemain baru dianggap kabur jika
	  server melihat karakternya bergerak wajar dari dalam pasar, melewati
	  jalur gerbang (EscapeGatePassage), lalu masuk EscapeZone.
	  Tidak ada RemoteEvent "aku menang" dari client: kemenangan murni keputusan server.

	State bersama disimpan sebagai ATRIBUT di folder ReplicatedStorage.GameState.
	Hanya server yang mengubahnya; client cukup membaca.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local ObjectiveRules = require(ReplicatedStorage.Shared.Objective.ObjectiveRules)
local LightingSetup = require(ServerScriptService.Modules.LightingSetup)
local MapValidator = require(ServerScriptService.Modules.MapValidator)
local CharacterUtil = require(ServerScriptService.Modules.CharacterUtil)
local RemoteRegistry = require(ServerScriptService.Modules.RemoteRegistry)
local MatchConfigLoader = require(ServerScriptService.Modules.MatchConfigLoader)
local LobbyConfig = require(ReplicatedStorage.Shared.Config.LobbyConfig)

local Phases = GameConfig.Phases
local EscapeCfg = GameConfig.Escape

local MatchService = {}

local gameState: Folder
local mapReport: MapValidator.Report? = nil
local feedbackRemote: RemoteEvent
local gate: BasePart? = nil
local escapeZone: BasePart? = nil
local gatePassage: BasePart? = nil
local marketBounds: BasePart? = nil

-- Pelacak pelarian per pemain (anti-teleport + wajib lewat gerbang)
local trackers: { [Player]: ObjectiveRules.EscapeTracker } = {}
local ESCAPE_LIMITS: ObjectiveRules.EscapeLimits = {
	maxSpeed = EscapeCfg.MaxPlausibleSpeed,
	margin = EscapeCfg.PlausibilityMargin,
	maxElapsed = EscapeCfg.MaxSampleElapsed,
	maxRejectStreak = EscapeCfg.MaxRejectStreak,
}

-- ---------------------------------------------------------------------------
-- State bersama
-- ---------------------------------------------------------------------------
local function createGameState(): Folder
	local existing = ReplicatedStorage:FindFirstChild("GameState")
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "GameState"
	folder:SetAttribute("Phase", Phases.Loading)
	folder:SetAttribute("Version", GameConfig.Version)
	folder:SetAttribute("MapValid", false)
	folder:SetAttribute("GateOpen", false)
	folder:SetAttribute("EscapedCount", 0)
	folder:SetAttribute("PlayerCount", 0)
	folder:SetAttribute("MatchResult", "")
	-- Level kesulitan dari antrean Lobby (default Normal sampai konfigurasi terbaca).
	folder:SetAttribute("Difficulty", LobbyConfig.DefaultDifficulty)
	folder:SetAttribute("DifficultySource", "Pending")
	folder:SetAttribute("Mode", "")
	folder.Parent = ReplicatedStorage
	return folder
end

function MatchService:GetGameState(): Folder
	return gameState
end

function MatchService:GetPhase(): string
	return gameState:GetAttribute("Phase") :: string
end

function MatchService:SetPhase(phase: string)
	local valid = false
	for _, p in pairs(Phases) do
		if p == phase then
			valid = true
			break
		end
	end
	if not valid then
		warn(("[MatchService] Fase tidak dikenal: %s"):format(tostring(phase)))
		return
	end
	gameState:SetAttribute("Phase", phase)
	print("[MatchService] Fase -> " .. phase)
end

function MatchService:GetMapReport(): MapValidator.Report?
	return mapReport
end

-- Reset baseline escape setelah teleport server yang sah (mis. konsekuensi capture).
function MatchService:ResetEscapeTracker(player: Player)
	trackers[player] = nil
end

-- ---------------------------------------------------------------------------
-- Gerbang
-- ---------------------------------------------------------------------------
local function openGate()
	local g = gate
	if not g then
		warn("[MatchService] MainGate tidak ditemukan, gerbang tidak bisa dibuka")
		return
	end
	g:SetAttribute("Locked", false)
	-- Gerbang turun ke dalam tanah. Collision dimatikan saat animasi selesai,
	-- dan juga dipaksa lewat task.delay kalau tween terganggu.
	local tween = TweenService:Create(
		g,
		TweenInfo.new(EscapeCfg.GateOpenDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ CFrame = g.CFrame - Vector3.new(0, EscapeCfg.GateSinkDepth, 0) }
	)
	local finished = false
	local function finish()
		if finished then
			return
		end
		finished = true
		g.CanCollide = false
		g.CanQuery = false
		gameState:SetAttribute("GateOpen", true)
		print("[MatchService] Gerbang terbuka")
	end
	tween.Completed:Connect(finish)
	tween:Play()
	task.delay(EscapeCfg.GateOpenDuration + 0.5, finish)
end

-- ---------------------------------------------------------------------------
-- Escape
-- ---------------------------------------------------------------------------
local function updateCounts()
	local flags = {}
	for _, player in ipairs(Players:GetPlayers()) do
		table.insert(flags, player:GetAttribute("Escaped") == true)
	end
	local summary = ObjectiveRules.evaluateEscape(flags)
	gameState:SetAttribute("EscapedCount", summary.escaped)
	gameState:SetAttribute("PlayerCount", summary.total)
	return summary
end

local function checkCompletion()
	if MatchService:GetPhase() ~= Phases.PowerRestored then
		return
	end
	local summary = updateCounts()
	if summary.complete then
		gameState:SetAttribute("MatchResult", "Escaped")
		MatchService:SetPhase(Phases.Completed)
		feedbackRemote:FireAllClients({ kind = "MatchCompleted" })
		print(("[MatchService] MATCH SELESAI — %d pemain berhasil kabur"):format(summary.escaped))
	end
end

local function markEscaped(player: Player)
	player:SetAttribute("Escaped", true)
	feedbackRemote:FireAllClients({ kind = "PlayerEscaped", by = player.DisplayName })
	print(("[MatchService] %s berhasil kabur"):format(player.Name))
	checkCompletion()
end

local function inside(part: BasePart, position: Vector3): boolean
	local localPos = part.CFrame:PointToObjectSpace(position)
	local size = part.Size
	return ObjectiveRules.isInsideBox(localPos.X, localPos.Y, localPos.Z, size.X, size.Y, size.Z)
end

-- Satu putaran pengecekan posisi semua pemain.
-- Pemain kabur hanya jika pelacak melihat: dalam pasar -> jalur gerbang -> EscapeZone,
-- dengan setiap perpindahan wajar (lihat ObjectiveRules.stepEscapeTracker).
local function escapeTick()
	local zone, passage, market = escapeZone, gatePassage, marketBounds
	if not zone or not passage or not market then
		return
	end
	local gateOpen = gameState:GetAttribute("GateOpen") == true
	local now = os.clock()
	for _, player in ipairs(Players:GetPlayers()) do
		local root = CharacterUtil.getAliveRoot(player)
		if root and player:GetAttribute("Escaped") ~= true then
			local position = root.Position
			local tracker = trackers[player]
			if not tracker then
				tracker = ObjectiveRules.newEscapeTracker()
				trackers[player] = tracker
			end
			local result = ObjectiveRules.stepEscapeTracker(tracker, {
				x = position.X,
				y = position.Y,
				z = position.Z,
				t = now,
				inMarket = inside(market, position),
				-- jalur gerbang hanya dihitung setelah gerbang benar-benar terbuka
				inGate = gateOpen and inside(passage, position),
				inZone = inside(zone, position),
			}, ESCAPE_LIMITS)

			if result == ObjectiveRules.EscapeStep.Escaped then
				markEscaped(player)
			elseif result == ObjectiveRules.EscapeStep.Rejected then
				warn(("[MatchService] Perpindahan tidak wajar dari %s diabaikan"):format(player.Name))
			elseif result == ObjectiveRules.EscapeStep.Rebaselined then
				warn(("[MatchService] Posisi %s diatur ulang; progres pelarian direset"):format(player.Name))
			end
		end
	end
end

local function runEscapeLoop()
	task.spawn(function()
		while MatchService:GetPhase() == Phases.PowerRestored do
			local ok, err = pcall(escapeTick)
			if not ok then
				warn("[MatchService] escapeTick error: " .. tostring(err))
			end
			task.wait(EscapeCfg.CheckInterval)
		end
	end)
end

-- Dipanggil PowerPanelService setelah panel berhasil dinyalakan.
function MatchService:OnPowerRestored(byPlayer: Player?)
	if self:GetPhase() ~= Phases.Exploring then
		return
	end
	self:SetPhase(Phases.PowerRestored)
	openGate()
	runEscapeLoop()
	if byPlayer then
		print(("[MatchService] Listrik dipulihkan oleh %s"):format(byPlayer.Name))
	end
end

-- ---------------------------------------------------------------------------
-- Siklus hidup service
-- ---------------------------------------------------------------------------
local function findTagged(tag: string): BasePart?
	for _, instance in ipairs(CollectionService:GetTagged(tag)) do
		if instance:IsA("BasePart") and instance:IsDescendantOf(workspace) then
			return instance
		end
	end
	return nil
end

function MatchService:Init(_registry: { [string]: any })
	gameState = createGameState()
	feedbackRemote = RemoteRegistry.getEvent("ObjectiveFeedback")

	LightingSetup.apply()

	local report = MapValidator.validate()
	mapReport = report
	gameState:SetAttribute("MapValid", report.ok)
	if GameConfig.Debug.PrintMapReport then
		MapValidator.printReport(report)
	end
	if GameConfig.Map.HideMarkersAtRuntime then
		MapValidator.hideMarkers()
	end

	gate = findTagged(GameConfig.Tags.MainGate)
	escapeZone = findTagged(GameConfig.Tags.EscapeZone)
	gatePassage = findTagged(GameConfig.Tags.EscapeGatePassage)
	marketBounds = findTagged(GameConfig.Tags.MarketBounds)
	if not escapeZone or not gatePassage or not marketBounds then
		warn("[MatchService] EscapeZone / EscapeGatePassage / MarketBounds hilang: pelarian tidak bisa dideteksi")
	end
	if gate then
		gate:SetAttribute("Locked", true)
	end
end

function MatchService:Start()
	task.spawn(function()
		-- Error tak terduga tidak boleh meninggalkan DifficultySource = "Pending".
		local ok, loaded = pcall(MatchConfigLoader.load)
		local config = if ok then loaded else { difficulty = LobbyConfig.DefaultDifficulty, mode = nil, source = "Default" }
		if not ok then
			warn("[MatchService] Gagal memuat konfigurasi match: " .. tostring(loaded))
		end
		gameState:SetAttribute("Difficulty", config.difficulty)
		gameState:SetAttribute("DifficultySource", config.source)
		gameState:SetAttribute("Mode", config.mode or "")
		-- Sistem lain (Difficulty System) harus menunggu DifficultySource ~= "Pending".
		print(("[MatchService] Difficulty: %s (%s)"):format(config.difficulty, config.source))
	end)

	-- Respawn memindahkan karakter jauh: buang sampel lama supaya tidak dianggap teleport
	local function watchPlayer(player: Player)
		player.CharacterAdded:Connect(function()
			-- karakter baru muncul di spawn: mulai pelacakan dari awal
			trackers[player] = nil
		end)
	end
	Players.PlayerAdded:Connect(function(player: Player)
		watchPlayer(player)
		updateCounts()
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		watchPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		trackers[player] = nil
		-- Tunggu pemain benar-benar keluar dari daftar sebelum menghitung ulang
		task.defer(function()
			updateCounts()
			checkCompletion()
		end)
	end)
	updateCounts()

	self:SetPhase(Phases.Exploring)
	print(("[MatchService] %s v%s — fase: %s"):format(GameConfig.GameTitle, GameConfig.Version, self:GetPhase()))
end

return MatchService
