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
local launching = QueueRules.newLaunchTracker() -- userId yang sedang diteleport; diabaikan polling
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

local ABORT_MESSAGES: { [string]: string } = {
	[QueueRules.LaunchDecision.AbortNoServer] = "Gagal menyiapkan server. Coba masuk antrean lagi.",
	[QueueRules.LaunchDecision.AbortConfigNotSaved] = "Gagal menyimpan level permainan. Coba masuk antrean lagi.",
}

-- Isi proses berangkat. Boleh error/yield; pemanggil menjamin zona selalu dibuka lagi.
local function runLaunch(entry: ZoneEntry, plan: QueueRules.Launch, group: { Player })
	if RunService:IsStudio() or LobbyConfig.GamePlaceId == 0 then
		print(("[QueueService] Teleport dilewati (Studio/GamePlaceId kosong): %s, %s, %d pemain")
			:format(plan.difficulty, plan.mode, #group))
		for _, player in ipairs(group) do
			returnToLobby(player, entry, "Teleport hanya berjalan di game yang sudah dipublish. Hitung mundur berhasil.")
		end
		return
	end

	local accessCode: string? = nil
	local privateServerId: string? = nil
	local reserved = withRetries("ReserveServer", function()
		accessCode, privateServerId = TeleportService:ReserveServer(LobbyConfig.GamePlaceId)
		return true
	end) and accessCode ~= nil and privateServerId ~= nil

	-- Konfigurasi WAJIB tersimpan sebelum teleport; kalau gagal, batal (bukan berangkat dengan level salah).
	local configSaved = false
	if reserved then
		configSaved = withRetries("MemoryStore SetAsync", function()
			-- GetSortedMap juga di dalam pcall: kegagalannya ikut di-retry, bukan menghentikan proses.
			local map = MemoryStoreService:GetSortedMap(LobbyConfig.MatchConfigMapName)
			return map:SetAsync(privateServerId :: string, {
				difficulty = plan.difficulty,
				mode = plan.mode,
				members = plan.members,
			}, LobbyConfig.MatchConfigTtl)
		end)
	end

	local present = playersFromIds(plan.members)
	local decision = QueueRules.decideLaunch(#present, reserved, configSaved)
	if decision ~= QueueRules.LaunchDecision.Teleport then
		warn("[QueueService] Berangkat dibatalkan: " .. decision)
		for _, player in ipairs(group) do
			returnToLobby(player, entry, ABORT_MESSAGES[decision] or "Keberangkatan dibatalkan.")
		end
		return
	end

	local options = Instance.new("TeleportOptions")
	options.ReservedServerAccessCode = accessCode :: string
	-- Cadangan bila server Game gagal membaca MemoryStore (level tetap sama dengan zona).
	options:SetTeleportData({ difficulty = plan.difficulty, mode = plan.mode })
	local teleported = withRetries("TeleportAsync", function()
		return TeleportService:TeleportAsync(LobbyConfig.GamePlaceId, playersFromIds(plan.members), options)
	end)
	if not teleported then
		for _, player in ipairs(group) do
			returnToLobby(player, entry, "Teleport gagal. Coba masuk antrean lagi.")
		end
		return
	end
	-- Mulai jam watchdog sekarang, hanya untuk pemain yang masih berstatus launching.
	local started: { number } = {}
	for _, userId in ipairs(plan.members) do
		if QueueRules.isLaunching(launching, userId) then
			table.insert(started, userId)
		end
	end
	QueueRules.markLaunching(launching, started, os.clock())
	-- Berhasil: pemain tetap ditandai launching sampai keluar server, TeleportInitFailed,
	-- atau watchdog LaunchStuckTimeout mengembalikan mereka ke lobby.
end

local function launch(entry: ZoneEntry, plan: QueueRules.Launch)
	local group = playersFromIds(plan.members)
	-- Selama proses reserve/simpan/teleport (bisa beberapa kali retry), watchdog belum boleh
	-- menganggap macet: jam watchdog dimulai setelah TeleportAsync berhasil (lihat runLaunch).
	QueueRules.markLaunching(launching, plan.members, os.clock() + LobbyConfig.LaunchPipelineGrace)
	for _, player in ipairs(group) do
		notify(player, ("Berangkat ke Pasar Malam (%s, %s)…"):format(plan.difficulty, plan.mode))
	end
	local ok, err = pcall(runLaunch, entry, plan, group)
	if not ok then
		warn("[QueueService] Error saat berangkat: " .. tostring(err))
		for _, player in ipairs(group) do
			returnToLobby(player, entry, "Terjadi masalah saat berangkat. Coba masuk antrean lagi.")
		end
	end
	-- Apa pun hasilnya, zona selalu dibuka lagi supaya antrean tidak macet.
	QueueRules.finishLaunch(entry.state)
	publish(entry)
end

local function poll()
	local now = workspace:GetServerTimeNow()
	-- Watchdog: pemain yang sudah lama "sedang teleport" tapi masih di server dikembalikan.
	for _, userId in ipairs(QueueRules.staleLaunches(launching, os.clock(), LobbyConfig.LaunchStuckTimeout)) do
		local stuck = Players:GetPlayerByUserId(userId)
		if stuck then
			warn(("[QueueService] %s tidak keluar setelah teleport; dikembalikan ke lobby"):format(stuck.Name))
			returnToLobby(stuck, nil, "Teleport tidak selesai. Silakan masuk antrean lagi.")
		else
			QueueRules.clearLaunching(launching, userId)
		end
	end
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
		QueueRules.clearLaunching(launching, player.UserId)
		lastLeaveRequest[player] = nil
		local entry = zoneOf(player)
		if entry then
			QueueRules.leave(entry.state, player.UserId)
			publish(entry)
		end
	end)

	-- Teleport bisa gagal setelah TeleportAsync kembali (mis. server tujuan penuh/error).
	TeleportService.TeleportInitFailed:Connect(function(player, result, message)
		-- Hanya pemain yang gagal yang dipulihkan; anggota rombongan lain tetap berangkat.
		if not QueueRules.isLaunching(launching, player.UserId) then return end
		warn(("[QueueService] TeleportInitFailed %s: %s %s"):format(player.Name, tostring(result), tostring(message)))
		returnToLobby(player, nil, "Teleport gagal. Coba masuk antrean lagi.")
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
