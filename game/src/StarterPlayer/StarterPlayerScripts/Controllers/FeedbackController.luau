--!strict
--[[
	FeedbackController — umpan balik visual & suara untuk event objektif.

	Mendengarkan RemoteEvent Remotes.ObjectiveFeedback (server -> client SAJA;
	tidak ada OnServerEvent di server, jadi client tidak bisa mengirim apa pun).
	Payload divalidasi bentuknya sebelum dipakai.
]]

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ObjectiveRules = require(Shared:WaitForChild("Objective"):WaitForChild("ObjectiveRules"))
local AudioConfig = require(Shared:WaitForChild("Config"):WaitForChild("AudioConfig"))

local FeedbackController = {}

local player = Players.LocalPlayer
local hud: any

local function playSound(kind: string)
	local entry = (AudioConfig.Feedback :: any)[kind]
	if not entry or entry.SoundId == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = entry.SoundId
	sound.Volume = entry.Volume
	sound.PlaybackSpeed = entry.PlaybackSpeed
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 5)
end

-- Kilatan cahaya kecil di posisi sekring yang diambil (hanya visual, lokal)
local function flashAt(position: Vector3)
	local flash = Instance.new("Part")
	flash.Anchored = true
	flash.CanCollide = false
	flash.CanQuery = false
	flash.CanTouch = false
	flash.CastShadow = false
	flash.Shape = Enum.PartType.Ball
	flash.Material = Enum.Material.Neon
	flash.Color = Color3.fromRGB(255, 210, 90)
	flash.Size = Vector3.new(1, 1, 1)
	flash.Position = position
	flash.Parent = workspace
	TweenService:Create(flash, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(5, 5, 5),
		Transparency = 1,
	}):Play()
	Debris:AddItem(flash, 0.6)
end

local function onFeedback(payload: any)
	if type(payload) ~= "table" or type(payload.kind) ~= "string" then
		return
	end
	local feedback = {
		kind = payload.kind,
		by = if type(payload.by) == "string" then payload.by else nil,
		count = if type(payload.count) == "number" then payload.count else nil,
		required = if type(payload.required) == "number" then payload.required else nil,
	}
	local text = ObjectiveRules.feedbackText(feedback, player.DisplayName)
	if text and hud then
		hud:ShowToast(text, if feedback.kind == "PanelPowered" then 5 else 3)
	end
	playSound(feedback.kind)
	if feedback.kind == "FuseCollected" and typeof(payload.position) == "Vector3" then
		flashAt(payload.position)
	end
end

function FeedbackController:Init(registry: { [string]: any })
	hud = registry.HUDController
end

function FeedbackController:Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("ObjectiveFeedback") :: RemoteEvent
	remote.OnClientEvent:Connect(onFeedback)
end

return FeedbackController
