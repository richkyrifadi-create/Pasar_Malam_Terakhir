--!strict
--[[
	MatchService — lifecycle match (Fase A: fondasi).
	  - pencahayaan & kabut malam
	  - validasi map greybox + menyembunyikan marker
	  - state match bersama (ReplicatedStorage.GameState) yang dibaca client

	State bersama disimpan sebagai ATRIBUT di folder ReplicatedStorage.GameState,
	sehingga client cukup membaca/mendengarkan atribut — tidak perlu RemoteEvent
	untuk data sederhana. Hanya server yang boleh mengubahnya.

	Kondisi win/lose ditambahkan di fase berikutnya (lihat docs/TECHNICAL_ARCHITECTURE.md).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local LightingSetup = require(ServerScriptService.Modules.LightingSetup)
local MapValidator = require(ServerScriptService.Modules.MapValidator)

local MatchService = {}

local gameState: Folder
local mapReport: MapValidator.Report? = nil

local function createGameState(): Folder
	local existing = ReplicatedStorage:FindFirstChild("GameState")
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "GameState"
	folder:SetAttribute("Phase", GameConfig.Phases.Loading)
	folder:SetAttribute("Version", GameConfig.Version)
	folder:SetAttribute("MapValid", false)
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
	for _, p in pairs(GameConfig.Phases) do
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
end

function MatchService:GetMapReport(): MapValidator.Report?
	return mapReport
end

function MatchService:Init(_registry: { [string]: any })
	gameState = createGameState()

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
end

function MatchService:Start()
	self:SetPhase(GameConfig.Phases.Exploring)
	print(("[MatchService] %s v%s — fase: %s"):format(GameConfig.GameTitle, GameConfig.Version, self:GetPhase()))
end

return MatchService
