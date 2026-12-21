--!strict
--[[
	PlayerStateService — pengaturan & status pemain.
	Fase A: menerapkan GameConfig.Player ke setiap pemain dan karakter
	(kecepatan jalan, tinggi lompat, batas zoom kamera, shift-lock).
	Fase B: atribut pemain `Escaped` (false saat masuk; hanya MatchService yang
	mengubahnya menjadi true). Fase berikutnya: status hiding/tertangkap.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)

local PlayerStateService = {}

local function configureCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid then
		warn(("[PlayerStateService] Humanoid tidak ditemukan di %s"):format(character:GetFullName()))
		return
	end
	local cfg = GameConfig.Player
	humanoid.WalkSpeed = cfg.WalkSpeed
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = cfg.JumpHeight
end

local function configurePlayer(player: Player)
	local cfg = GameConfig.Player
	player.CameraMinZoomDistance = cfg.CameraMinZoomDistance
	player.CameraMaxZoomDistance = cfg.CameraMaxZoomDistance
	player.DevEnableMouseLock = cfg.AllowShiftLock
	player:SetAttribute("Escaped", false)
	player:SetAttribute("Captured", false)
	player:SetAttribute("CaptureProtected", false)

	player.CharacterAdded:Connect(configureCharacter)
	if player.Character then
		task.spawn(configureCharacter, player.Character)
	end
end

function PlayerStateService:Init(_registry: { [string]: any }) end

function PlayerStateService:Start()
	-- PlayerAdded bisa terlewat untuk pemain yang masuk sebelum script jalan
	-- (sering terjadi di Play Solo), jadi pemain yang sudah ada juga diproses.
	Players.PlayerAdded:Connect(configurePlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(configurePlayer, player)
	end
end

return PlayerStateService
