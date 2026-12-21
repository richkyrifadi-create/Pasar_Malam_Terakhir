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
local LaunchFlow = require(ReplicatedStorage.Shared.Lobby.LaunchFlow)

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
local launching = QueueRules.newLaunchTracker() -- userId yang sedang diteleport; diabaikan polling
local noticeRemote: RemoteEvent
local leaveRemote: RemoteEvent
local lastLeaveRequest: { [Player]: number } = {}
local noticeLimiter = QueueRules.newNoticeLimiter()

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

-- Posisi di luar zona: ExitPoint kalau ada, kalau tidak titik cadangan di depan zona.
local function exitPosition(entry: ZoneEntry): Vector3
	local target = entry.exitPoint
	if target then
		return target.CFrame.Position
	end
	local size = entry.part.Size
	local x, y, z = QueueRules.fallbackExitOffset(size.X, size.Y, size.Z, LobbyConfig.FallbackExitMargin)
	return entry.part.CFrame:PointToWorldSpace(Vector3.new(x, y, z))
end

local function moveOut(player: Player, entry: ZoneEntry)
	local character = player.Character
	if character then
		character:PivotTo(CFrame.new(exitPosition(entry) + Vector3.new(0, 3, 0)))
	end
end

-- Kembalikan pemain ke dalam zona tempat ia antre (lantai tengah zona).
local function moveInto(player: Player, entry: ZoneEntry)
	local character = player.Character
	if character then
		local size = entry.part.Size
		local floor = entry.part.CFrame:PointToWorldSpace(Vector3.new(0, -size.Y / 2 + 0.5, 0))
		character:PivotTo(CFrame.new(floor + Vector3.new(0, 3, 0)))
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

local function returnToLobby(player: Player, entry: ZoneEntry?, message: string)
	QueueRules.clearLaunching(launching, player.UserId)
	setQueued(player, "")
	if player.Parent ~= Players then return end
	local character = player.Character
	if character then
		if entry then
			moveOut(player, entry)
		else
			local spawn = CollectionService:GetTagged("LobbySpawn")[1]
			if spawn and spawn:IsA("BasePart") then
				character:PivotTo(spawn.CFrame + Vector3.new(0, 3, 0))
			end
		end
	end
	notify(player, message)
end

-- Implementasi Roblox asli untuk LaunchFlow (alurnya sendiri diuji di tests/LaunchFlow.spec.luau).
-- entry = zona asal (pemain dikembalikan ke depan zona); nil = ke spawn lobby.
local function makeDeps(entry: ZoneEntry?): LaunchFlow.Deps
	return {
		teleportEnabled = not RunService:IsStudio() and LobbyConfig.GamePlaceId ~= 0,
		pipelineGrace = LobbyConfig.LaunchPipelineGrace,
		now = os.clock,
		isPresent = function(userId: number): boolean
			return Players:GetPlayerByUserId(userId) ~= nil
		end,
		reserve = function(): (boolean, string?, string?)
			local accessCode: string? = nil
			local privateServerId: string? = nil
			local ok = withRetries("ReserveServer", function()
				accessCode, privateServerId = TeleportService:ReserveServer(LobbyConfig.GamePlaceId)
				return true
			end)
			return ok, accessCode, privateServerId
		end,
		save = function(privateServerId: string, config: { [string]: any }): boolean
			local ok = withRetries("MemoryStore SetAsync", function()
				-- GetSortedMap juga di dalam pcall: kegagalannya ikut di-retry.
				local map = MemoryStoreService:GetSortedMap(LobbyConfig.MatchConfigMapName)
				return map:SetAsync(privateServerId, config, LobbyConfig.MatchConfigTtl)
			end)
			return ok
		end,
		teleport = function(accessCode: string, userIds: { number }, data: { [string]: any }): boolean
			local options = Instance.new("TeleportOptions")
			options.ReservedServerAccessCode = accessCode
			-- Cadangan bila server Game gagal membaca MemoryStore (level sama dengan zona).
			options:SetTeleportData(data)
			local ok = withRetries("TeleportAsync", function()
				return TeleportService:TeleportAsync(LobbyConfig.GamePlaceId, playersFromIds(userIds), options)
			end)
			return ok
		end,
		returnToLobby = function(userId: number, message: string)
			local player = Players:GetPlayerByUserId(userId)
			if player then
				returnToLobby(player, entry, message)
			end
		end,
	}
end

local function launch(entry: ZoneEntry, plan: QueueRules.Launch)
	for _, player in ipairs(playersFromIds(plan.members)) do
		notify(player, ("Berangkat ke Pasar Malam (%s)…"):format(plan.difficulty))
	end
	local result = LaunchFlow.run(makeDeps(entry), entry.state, plan, launching)
	print(("[QueueService] Berangkat %s: %s (%s, %d pemain)")
		:format(plan.difficulty, result.outcome, tostring(result.mode), #result.members))
	publish(entry)
end

local function poll()
	local now = workspace:GetServerTimeNow()
	-- Watchdog: pemain yang sudah lama "sedang teleport" tapi masih di server dikembalikan.
	LaunchFlow.sweepStuck(makeDeps(nil), launching, LobbyConfig.LaunchStuckTimeout)
	for _, player in ipairs(Players:GetPlayers()) do
		if not QueueRules.isLaunching(launching, player.UserId) then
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
			local move, reason = QueueRules.planMove(
				if current then current.state else nil,
				if standingIn then standingIn.state else nil,
				player.UserId,
				SETTINGS
			)
			if (move == QueueRules.Move.Leave or move == QueueRules.Move.Join) and current then
				if QueueRules.leave(current.state, player.UserId) then
					setQueued(player, "")
				end
			end
			if move == QueueRules.Move.Join and standingIn then
				if QueueRules.join(standingIn.state, player.UserId, now, SETTINGS) then
					setQueued(player, standingIn.state.difficulty)
				end
			elseif (move == QueueRules.Move.RejectOut or move == QueueRules.Move.RejectKeep) and standingIn then
				-- Zona tujuan penuh / sedang berangkat. Slot di zona lama (kalau ada) tidak dilepas.
				local kept = if move == QueueRules.Move.RejectKeep then current else nil
				if kept then
					moveInto(player, kept)
				else
					moveOut(player, standingIn)
				end
				local key = (reason or "") .. ":" .. standingIn.state.difficulty
				if QueueRules.shouldNotify(noticeLimiter, player.UserId, key, now, LobbyConfig.RejectNoticeCooldown) then
					notify(player, QueueRules.rejectMessage(
						reason, standingIn.state.difficulty, SETTINGS.maxPlayers,
						if kept then kept.state.difficulty else nil
					))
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
			if not (exitPoint and exitPoint:IsA("BasePart")) then
				warn(("[QueueService] ExitPoint tidak ada untuk %s; memakai titik cadangan di depan zona"):format(instance:GetFullName()))
			end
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
		QueueRules.clearLaunching(launching, player.UserId)
		lastLeaveRequest[player] = nil
		QueueRules.forgetNotices(noticeLimiter, player.UserId)
		local entry = zoneOf(player)
		if entry then
			QueueRules.leave(entry.state, player.UserId)
			publish(entry)
		end
	end)

	-- Teleport bisa gagal setelah TeleportAsync kembali (mis. server tujuan penuh/error).
	TeleportService.TeleportInitFailed:Connect(function(player, result, message)
		-- Hanya pemain yang gagal yang dipulihkan; anggota rombongan lain tetap berangkat.
		if LaunchFlow.onTeleportFailed(makeDeps(nil), launching, player.UserId) then
			warn(("[QueueService] TeleportInitFailed %s: %s %s"):format(player.Name, tostring(result), tostring(message)))
		end
	end)

	-- Tombol "Keluar antrean" (penting untuk mobile): server memindahkan pemain ke luar zona.
	leaveRemote.OnServerEvent:Connect(function(player)
		local now = os.clock()
		if now - (lastLeaveRequest[player] or 0) < 0.5 then return end
		lastLeaveRequest[player] = now
		if QueueRules.isLaunching(launching, player.UserId) then return end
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
