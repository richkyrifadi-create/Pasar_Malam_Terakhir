--!strict
--[[
	PowerPanelService — panel listrik utama (Fase B).

	Satu ProximityPrompt di InteractPoint panel. Aksinya berubah sesuai state
	(ObjectiveRules.panelAction):
	  - "Pasang Sekring (n)" : memasang semua sekring tim yang belum terpasang
	  - "Nyalakan Panel"     : hanya jika 5/5 terpasang
	  - nonaktif             : tidak ada yang bisa dilakukan / sudah menyala

	Sekring yang dikumpulkan masuk ke stok tim (bukan per pemain), jadi siapa
	pun boleh memasangnya. Setelah panel menyala, MatchService membuka gerbang.
	Menyalakan panel BUKAN kemenangan.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local PowerPanelConfig = require(ReplicatedStorage.Shared.Config.PowerPanelConfig)
local ObjectiveRules = require(ReplicatedStorage.Shared.Objective.ObjectiveRules)
local CharacterUtil = require(ServerScriptService.Modules.CharacterUtil)
local RemoteRegistry = require(ServerScriptService.Modules.RemoteRegistry)

local PanelAction = ObjectiveRules.PanelAction

local PowerPanelService = {}

local registry: { [string]: any }
local gameState: Folder
local feedbackRemote: RemoteEvent

local panel: Instance? = nil
local interactPoint: BasePart? = nil
local prompt: ProximityPrompt? = nil
local slots: { BasePart } = {}

local installed = 0
local powered = false
local lastAttempt: { [Player]: number } = {}

local function logRejected(player: Player, action: string, reason: string?)
	if GameConfig.Debug.LogRejectedInteractions then
		print(("[PowerPanelService] %s ditolak untuk %s: %s"):format(action, player.Name, tostring(reason)))
	end
end

local function required(): number
	return registry.FuseService:GetRequired()
end

local function collected(): number
	return registry.FuseService:GetCollectedCount()
end

local function panelState()
	return { collected = collected(), installed = installed, required = required(), powered = powered }
end

local function setSlotLit(index: number, lit: boolean)
	local slot = slots[index]
	if slot then
		slot.Color = if lit then PowerPanelConfig.SlotOnColor else PowerPanelConfig.SlotOffColor
	end
end

-- Sesuaikan teks & status prompt dengan aksi yang tersedia sekarang.
local function refreshPrompt()
	if not prompt then
		return
	end
	local state = panelState()
	local action = ObjectiveRules.panelAction(state)
	if action == PanelAction.Install then
		prompt.ActionText = PowerPanelConfig.InstallActionText:format(state.collected - state.installed)
		prompt.HoldDuration = PowerPanelConfig.InstallHoldDuration
		prompt.Enabled = true
	elseif action == PanelAction.Activate then
		prompt.ActionText = PowerPanelConfig.ActivateActionText
		prompt.HoldDuration = PowerPanelConfig.ActivateHoldDuration
		prompt.Enabled = true
	else
		prompt.Enabled = false
	end
end

function PowerPanelService:OnFusesChanged()
	refreshPrompt()
end

function PowerPanelService:IsPowered(): boolean
	return powered
end

local function onPanelTriggered(player: Player)
	local point = interactPoint
	if not point then
		return
	end
	local now = os.clock()
	local last = lastAttempt[player]
	lastAttempt[player] = now

	local root = CharacterUtil.getAliveRoot(player)
	local state = panelState()
	local ctx = {
		phase = gameState:GetAttribute("Phase") :: string,
		alive = root ~= nil,
		escaped = player:GetAttribute("Escaped") == true,
		distance = if root then (root.Position - point.Position).Magnitude else math.huge,
		maxDistance = PowerPanelConfig.ServerMaxDistance,
		onCooldown = last ~= nil and now - last < PowerPanelConfig.InteractCooldown,
		collected = state.collected,
		installed = state.installed,
		required = state.required,
		powered = state.powered,
	}

	-- Aksi ditentukan ulang di server dari state server (bukan dari teks prompt di client)
	local action = ObjectiveRules.panelAction(state)
	if action == PanelAction.Install then
		local ok, reason = ObjectiveRules.canInstallFuses(ctx)
		if not ok then
			logRejected(player, "Pasang sekring", reason)
			return
		end
		local from = installed + 1
		installed = state.collected
		for i = from, installed do
			setSlotLit(i, true)
		end
		gameState:SetAttribute("FusesInstalled", installed)
		feedbackRemote:FireAllClients({ kind = "FuseInstalled", by = player.DisplayName, count = installed, required = state.required })
		print(("[PowerPanelService] %s memasang sekring — %d/%d terpasang"):format(player.Name, installed, state.required))
	elseif action == PanelAction.Activate then
		local ok, reason = ObjectiveRules.canActivatePanel(ctx)
		if not ok then
			logRejected(player, "Nyalakan panel", reason)
			return
		end
		powered = true
		if panel then
			panel:SetAttribute("Powered", true)
			local lever = panel:FindFirstChild("Lever")
			if lever and lever:IsA("BasePart") then
				lever.Color = PowerPanelConfig.LeverOnColor
				lever.Material = Enum.Material.Neon
			end
		end
		gameState:SetAttribute("PanelPowered", true)
		feedbackRemote:FireAllClients({ kind = "PanelPowered", by = player.DisplayName })
		print(("[PowerPanelService] %s menyalakan panel listrik"):format(player.Name))
		registry.MatchService:OnPowerRestored(player)
	else
		logRejected(player, "Panel", "NoAction")
	end
	refreshPrompt()
end

function PowerPanelService:Init(reg: { [string]: any })
	registry = reg
	gameState = reg.MatchService:GetGameState()
	gameState:SetAttribute("FusesInstalled", 0)
	gameState:SetAttribute("PanelPowered", false)
	feedbackRemote = RemoteRegistry.getEvent("ObjectiveFeedback")

	for _, instance in ipairs(CollectionService:GetTagged(GameConfig.Tags.ElectricalPanel)) do
		if instance:IsDescendantOf(workspace) then
			panel = instance
			break
		end
	end
	if not panel then
		warn("[PowerPanelService] Panel listrik (tag ElectricalPanel) tidak ditemukan")
		return
	end
	local found = (panel :: Instance):FindFirstChild("InteractPoint")
	if not found or not found:IsA("BasePart") then
		warn("[PowerPanelService] Panel tidak punya InteractPoint")
		return
	end
	interactPoint = found
	for i = 1, required() do
		local slot = (panel :: Instance):FindFirstChild("FuseSlot" .. i)
		if slot and slot:IsA("BasePart") then
			slots[i] = slot
			setSlotLit(i, false)
		end
	end
	;(panel :: Instance):SetAttribute("Powered", false)

	local newPrompt = Instance.new("ProximityPrompt")
	newPrompt.ObjectText = PowerPanelConfig.ObjectText
	newPrompt.MaxActivationDistance = PowerPanelConfig.PromptMaxDistance
	newPrompt.RequiresLineOfSight = PowerPanelConfig.RequiresLineOfSight
	newPrompt.KeyboardKeyCode = Enum.KeyCode.E
	newPrompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	newPrompt.Enabled = false
	newPrompt.Parent = found
	newPrompt.Triggered:Connect(onPanelTriggered)
	prompt = newPrompt
end

function PowerPanelService:Start()
	refreshPrompt()
	Players.PlayerRemoving:Connect(function(player: Player)
		lastAttempt[player] = nil
	end)
end

return PowerPanelService
