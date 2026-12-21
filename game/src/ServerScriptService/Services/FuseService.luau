--!strict
--[[
	FuseService — lima sekring (Fase B).

	Alur:
	  1. Saat Start, pilih 5 titik dari marker bertag FuseSpawn (1 per zona).
	  2. Buat part sekring + ProximityPrompt di tiap titik.
	  3. Saat prompt dipicu, SERVER memvalidasi (fase, karakter hidup, jarak,
	     belum diambil, cooldown) lewat ObjectiveRules, lalu mencatat pengambilan.
	  4. Progres tim disimpan di GameState.FusesCollected (dibaca HUD).

	Anti-duplikat: status `collected` diubah SEBELUM ada yield apa pun dan
	prompt langsung dihancurkan, jadi dua pemain yang menekan bersamaan
	hanya menghasilkan satu pengambilan (event Roblox diproses berurutan).
	Tidak ada RemoteEvent dari client: client tidak bisa mengklaim sekring.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local FuseConfig = require(ReplicatedStorage.Shared.Config.FuseConfig)
local ObjectiveRules = require(ReplicatedStorage.Shared.Objective.ObjectiveRules)
local FuseSelection = require(ReplicatedStorage.Shared.Objective.FuseSelection)
local CharacterUtil = require(ServerScriptService.Modules.CharacterUtil)
local RemoteRegistry = require(ServerScriptService.Modules.RemoteRegistry)

type FuseRecord = {
	fuseId: string,
	spawnId: string,
	zone: string,
	part: BasePart,
	prompt: ProximityPrompt?,
	collected: boolean,
	collectedBy: number?,
}

local FuseService = {}

local registry: { [string]: any }
local gameState: Folder
local feedbackRemote: RemoteEvent
local fuseFolder: Folder

local fuses: { [string]: FuseRecord } = {}
local collectedCount = 0
local lastAttempt: { [Player]: number } = {}

local function logRejected(player: Player, action: string, reason: string?)
	if GameConfig.Debug.LogRejectedInteractions then
		print(("[FuseService] %s ditolak untuk %s: %s"):format(action, player.Name, tostring(reason)))
	end
end

function FuseService:GetCollectedCount(): number
	return collectedCount
end

function FuseService:GetRequired(): number
	return FuseConfig.FusesRequired
end

local function onFuseTriggered(player: Player, fuseId: string)
	local record = fuses[fuseId]
	if not record then
		return
	end

	local now = os.clock()
	local last = lastAttempt[player]
	lastAttempt[player] = now

	local root = CharacterUtil.getAliveRoot(player)
	local ok, reason = ObjectiveRules.canCollectFuse({
		phase = gameState:GetAttribute("Phase") :: string,
		alive = root ~= nil,
		escaped = player:GetAttribute("Escaped") == true,
		distance = if root then (root.Position - record.part.Position).Magnitude else math.huge,
		maxDistance = FuseConfig.ServerMaxDistance,
		onCooldown = last ~= nil and now - last < FuseConfig.InteractCooldown,
		alreadyCollected = record.collected,
	})
	if not ok then
		logRejected(player, "Ambil " .. fuseId, reason)
		return
	end

	-- Komit status dulu (tanpa yield) -> mencegah pengambilan ganda
	record.collected = true
	record.collectedBy = player.UserId
	collectedCount += 1

	local position = record.part.Position
	if record.prompt then
		record.prompt:Destroy()
		record.prompt = nil
	end
	record.part:Destroy()

	gameState:SetAttribute("FusesCollected", collectedCount)
	feedbackRemote:FireAllClients({
		kind = "FuseCollected",
		by = player.DisplayName,
		count = collectedCount,
		required = FuseConfig.FusesRequired,
		position = position,
	})
	print(("[FuseService] %s mengambil %s (%s) — %d/%d"):format(
		player.Name, fuseId, record.spawnId, collectedCount, FuseConfig.FusesRequired))

	local panel = registry.PowerPanelService
	if panel and panel.OnFusesChanged then
		panel:OnFusesChanged()
	end
end

local function createFuse(fuseId: string, spawnPart: BasePart, spawnId: string, zone: string): FuseRecord
	local part = Instance.new("Part")
	part.Name = fuseId
	part.Size = FuseConfig.Size
	part.CFrame = spawnPart.CFrame
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = FuseConfig.Color
	part:SetAttribute("FuseId", fuseId)
	part:SetAttribute("SpawnId", spawnId)
	part:SetAttribute("Zone", zone)

	local light = Instance.new("PointLight")
	light.Color = FuseConfig.LightColor
	light.Range = FuseConfig.LightRange
	light.Brightness = FuseConfig.LightBrightness
	light.Shadows = false
	light.Parent = part

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = FuseConfig.ActionText
	prompt.ObjectText = FuseConfig.ObjectText
	prompt.HoldDuration = FuseConfig.HoldDuration
	prompt.MaxActivationDistance = FuseConfig.PromptMaxDistance
	prompt.RequiresLineOfSight = FuseConfig.RequiresLineOfSight
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Parent = part

	part.Parent = fuseFolder
	CollectionService:AddTag(part, GameConfig.Tags.Fuse)

	local record: FuseRecord = {
		fuseId = fuseId,
		spawnId = spawnId,
		zone = zone,
		part = part,
		prompt = prompt,
		collected = false,
		collectedBy = nil,
	}
	prompt.Triggered:Connect(function(player: Player)
		onFuseTriggered(player, fuseId)
	end)
	return record
end

type SpawnEntry = { id: string, zone: string, part: BasePart }

local function spawnFuses()
	local spawns: { SpawnEntry } = {}
	for _, instance in ipairs(CollectionService:GetTagged(GameConfig.Tags.FuseSpawn)) do
		if instance:IsA("BasePart") and instance:IsDescendantOf(workspace) then
			local id = instance:GetAttribute("SpawnId")
			local zone = instance:GetAttribute("Zone")
			if type(id) == "string" then
				table.insert(spawns, { id = id, zone = if type(zone) == "string" then zone else "Unknown", part = instance })
			end
		end
	end
	-- Urutkan dulu supaya hasil hanya bergantung pada RNG, bukan urutan GetTagged
	table.sort(spawns, function(a, b)
		return a.id < b.id
	end)

	local rng = Random.new()
	local chosen, err = FuseSelection.select(spawns, FuseConfig.FusesRequired, function(a: number, b: number): number
		return rng:NextInteger(a, b)
	end)
	if err then
		warn("[FuseService] " .. err)
		return
	end

	for index, spawnInfo in ipairs(chosen) do
		local fuseId = ("FUSE_%d"):format(index)
		fuses[fuseId] = createFuse(fuseId, spawnInfo.part, spawnInfo.id, spawnInfo.zone)
	end

	local summary = {}
	for index, spawnInfo in ipairs(chosen) do
		table.insert(summary, ("FUSE_%d=%s"):format(index, spawnInfo.id))
	end
	print("[FuseService] Sekring di-spawn: " .. table.concat(summary, ", "))
end

function FuseService:Init(reg: { [string]: any })
	registry = reg
	gameState = reg.MatchService:GetGameState()
	gameState:SetAttribute("FusesCollected", 0)
	gameState:SetAttribute("FusesRequired", FuseConfig.FusesRequired)
	feedbackRemote = RemoteRegistry.getEvent("ObjectiveFeedback")

	local objectives = workspace:FindFirstChild(GameConfig.Map.Folders.Objectives)
	fuseFolder = Instance.new("Folder")
	fuseFolder.Name = "Fuses"
	fuseFolder.Parent = objectives or workspace
end

function FuseService:Start()
	spawnFuses()
	Players.PlayerRemoving:Connect(function(player: Player)
		lastAttempt[player] = nil
	end)
end

return FuseService
