--!strict
--[[
	QueueService — antrean lobby per level kesulitan (place Lobby, server).

	Zona ditemukan lewat tag CollectionService "QueueZone" + atribut Difficulty.
	Server mengecek posisi karakter secara berkala; berdiri di dalam zona = ikut antre.
	Semua keputusan (masuk, keluar, hitung mundur, berangkat) ada di QueueRules (murni, diuji).

	State untuk client ditulis sebagai atribut di part zona:
	  Difficulty, Phase, Count, MaxPlayers, Deadline (waktu server, 0 = tidak ada)
	dan atribut pemain QueuedDifficulty ("" = tidak antre).

	Berangkat: ReserveServer -> tulis konfigurasi ke MemoryStore (key = PrivateServerId)
	-> TeleportAsync rombongan. Di Studio / Place ID belum diisi, teleport dilewati.
]]

local CollectionService = game:GetService("CollectionService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local LobbyConfig = require(ReplicatedStorage.Shared.Config.LobbyConfig)
local QueueRules = require(ReplicatedStorage.Shared.Lobby.QueueRules)

type ZoneEntry = {
	part: BasePart,
	exitPoint: BasePart?,
	state: QueueRules.Zone,
}

local QueueService = {}

local SETTINGS: QueueRules.Settings = {
	maxPlayers = LobbyConfig.MaxPlayersPerZone,
	countdownByPlayers = LobbyConfig.CountdownByPlayers :: any,
}

local zones: { ZoneEntry } = {}
local launching: { [Player]: boolean } = {} -- pemain yang sedang diteleport; diabaikan oleh polling
local noticeRemote: RemoteEvent
local leaveRemote: RemoteEvent
local lastLeaveRequest: { [Player]: number } = {}

local function notify(player: Player, text: string)
	noticeRemote:FireClient(player, text)
end

local function getRoot(player: Player): BasePart?
	local character = player.Character
	if not character then return nil end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then return nil end
	return root
end

local function isInside(part: BasePart, position: Vector3): boolean
	local localPos = part.CFrame:PointToObjectSpace(position)
	local half = part.Size / 2
	return math.abs(localPos.X) <= half.X and math.abs(localPos.Y) <= half.Y and math.abs(localPos.Z) <= half.Z
end

local function zoneOf(player: Player): ZoneEntry?
	for _, entry in ipairs(zones) do
		if table.find(entry.state.members, player.UserId) then return entry end
	end
	return nil
end

local function moveOut(player: Player, entry: ZoneEntry)
	local character = player.Character
	local target = entry.exitPoint
	if character and target then
		character:PivotTo(target.CFrame + Vector3.new(0, 3, 0))
	end
end

local function publish(entry: ZoneEntry)
	local state = entry.state
	entry.part:SetAttribute("Phase", state.phase)
	entry.part:SetAttribute("Count", #state.members)
	entry.part:SetAttribute("MaxPlayers", SETTINGS.maxPlayers)
	entry.part:SetAttribute("Deadline", state.deadline or 0)
end

local function setQueued(player: Player, difficulty: string)
	player:SetAttribute("QueuedDifficulty", difficulty)
end

local function playersFromIds(ids: { number }): { Player }
	local list = {}
	for _, userId in ipairs(ids) do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			table.insert(list, player)
		end
	end
	return list
end

local function withRetries<T>(label: string, fn: () -> T): (boolean, T?)
	for attempt = 1, LobbyConfig.TeleportRetries do
		local ok, result = pcall(fn)
		if ok then return true, result end
		warn(("[QueueService] %s gagal (percobaan %d): %s"):format(label, attempt, tostring(result)))
		task.wait(LobbyConfig.TeleportRetryDelay)
	end
	return false, nil
end

local function launch(entry: ZoneEntry, plan: QueueRules.Launch)
	local group = playersFromIds(plan.members)
	for _, player in ipairs(group) do
		launching[player] = true
		notify(player, ("Berangkat ke Pasar Malam (%s, %s)…"):format(plan.difficulty, plan.mode))
	end

	local function abort(message: string)
		for _, player in ipairs(group) do
			launching[player] = nil
			setQueued(player, "")
			if player.Parent == Players then
				moveOut(player, entry)
				notify(player, message)
			end
		end
	end

	if RunService:IsStudio() or LobbyConfig.GamePlaceId == 0 then
		print(("[QueueService] Teleport dilewati (Studio/GamePlaceId kosong): %s, %s, %d pemain")
			:format(plan.difficulty, plan.mode, #group))
		abort("Teleport hanya berjalan di game yang sudah dipublish. Hitung mundur berhasil.")
		QueueRules.finishLaunch(entry.state)
		publish(entry)
		return
	end

	local reserved, accessCode, privateServerId = false, nil :: string?, nil :: string?
	reserved = withRetries("ReserveServer", function()
		accessCode, privateServerId = TeleportService:ReserveServer(LobbyConfig.GamePlaceId)
		return true
	end)
	if not reserved or not accessCode or not privateServerId then
		abort("Gagal menyiapkan server. Coba masuk antrean lagi.")
		QueueRules.finishLaunch(entry.state)
		publish(entry)
		return
	end

	-- Konfigurasi match disimpan server-ke-server; place Game membacanya lewat PrivateServerId.
	local map = MemoryStoreService:GetSortedMap(LobbyConfig.MatchConfigMapName)
	local stored = withRetries("MemoryStore SetAsync", function()
		return map:SetAsync(privateServerId :: string, {
			difficulty = plan.difficulty,
			mode = plan.mode,
			members = plan.members,
		}, LobbyConfig.MatchConfigTtl)
	end)
	if not stored then
		-- Tetap berangkat; place Game akan memakai Normal dan mencatat peringatan.
		warn("[QueueService] Konfigurasi match tidak tersimpan; place Game akan memakai default")
	end

	local options = Instance.new("TeleportOptions")
	options.ReservedServerAccessCode = accessCode :: string
	local teleported = withRetries("TeleportAsync", function()
		return TeleportService:TeleportAsync(LobbyConfig.GamePlaceId, playersFromIds(plan.members), options)
	end)
	if not teleported then
		abort("Teleport gagal. Coba masuk antrean lagi.")
	end
	QueueRules.finishLaunch(entry.state)
	publish(entry)
end

local function poll()
	local now = workspace:GetServerTimeNow()
	for _, player in ipairs(Players:GetPlayers()) do
		if not launching[player] then
			local root = getRoot(player)
			local current = zoneOf(player)
			local standingIn: ZoneEntry? = nil
			if root then
				for _, entry in ipairs(zones) do
					if isInside(entry.part, root.Position) then
						standingIn = entry
						break
					end
				end
			end
			if current and current ~= standingIn then
				local ok = QueueRules.leave(current.state, player.UserId)
				if ok then
					setQueued(player, "")
				end
			end
			if standingIn and standingIn ~= current then
				local ok, reason = QueueRules.join(standingIn.state, player.UserId, now, SETTINGS)
				if ok then
					setQueued(player, standingIn.state.difficulty)
				elseif reason == QueueRules.Reason.Full then
					moveOut(player, standingIn)
					notify(player, "Antrean ini penuh (4/4). Tunggu rombongan berikutnya.")
				elseif reason == QueueRules.Reason.Launching then
					moveOut(player, standingIn)
					notify(player, "Rombongan ini sedang berangkat. Tunggu sebentar.")
				end
			end
		end
	end
	for _, entry in ipairs(zones) do
		local plan = QueueRules.beginLaunch(entry.state, now)
		if plan then
			task.spawn(launch, entry, plan)
		end
		publish(entry)
	end
end

function QueueService:Init(_registry: { [string]: any })
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	noticeRemote = remotes:WaitForChild("LobbyNotice") :: RemoteEvent
	leaveRemote = remotes:WaitForChild("LeaveQueue") :: RemoteEvent

	for _, instance in ipairs(CollectionService:GetTagged("QueueZone")) do
		local difficulty = instance:GetAttribute("Difficulty")
		if instance:IsA("BasePart") and QueueRules.isValidDifficulty(difficulty) then
			local parent = instance.Parent
			local exitPoint = parent and parent:FindFirstChild("ExitPoint")
			local entry: ZoneEntry = {
				part = instance,
				exitPoint = if exitPoint and exitPoint:IsA("BasePart") then exitPoint else nil,
				state = QueueRules.newZone(difficulty :: string),
			}
			table.insert(zones, entry)
			publish(entry)
		else
			warn(("[QueueService] QueueZone tidak valid: %s"):format(instance:GetFullName()))
		end
	end
	if #zones == 0 then
		warn("[QueueService] Tidak ada QueueZone; lobby tidak berfungsi")
	end
end

function QueueService:Start()
	Players.PlayerAdded:Connect(function(player)
		setQueued(player, "")
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		setQueued(player, "")
	end
	Players.PlayerRemoving:Connect(function(player)
		launching[player] = nil
		lastLeaveRequest[player] = nil
		local entry = zoneOf(player)
		if entry then
			QueueRules.leave(entry.state, player.UserId)
			publish(entry)
		end
	end)

	-- Teleport bisa gagal setelah TeleportAsync kembali (mis. server tujuan penuh/error).
	TeleportService.TeleportInitFailed:Connect(function(player, result, message)
		if not launching[player] then return end
		launching[player] = nil
		setQueued(player, "")
		warn(("[QueueService] TeleportInitFailed %s: %s %s"):format(player.Name, tostring(result), tostring(message)))
		local spawn = CollectionService:GetTagged("LobbySpawn")[1]
		local character = player.Character
		if character and spawn and spawn:IsA("BasePart") then
			character:PivotTo(spawn.CFrame + Vector3.new(0, 3, 0))
		end
		notify(player, "Teleport gagal. Coba masuk antrean lagi.")
	end)

	-- Tombol "Keluar antrean" (penting untuk mobile): server memindahkan pemain ke luar zona.
	leaveRemote.OnServerEvent:Connect(function(player)
		local now = os.clock()
		if now - (lastLeaveRequest[player] or 0) < 0.5 then return end
		lastLeaveRequest[player] = now
		if launching[player] then return end
		local entry = zoneOf(player)
		if entry then
			moveOut(player, entry)
		end
	end)

	task.spawn(function()
		while true do
			local ok, err = pcall(poll)
			if not ok then
				warn("[QueueService] poll error: " .. tostring(err))
			end
			task.wait(LobbyConfig.ZonePollInterval)
		end
	end)
end

return QueueService
