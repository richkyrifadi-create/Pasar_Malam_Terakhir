--!strict
--[[
	QueueRules — aturan antrean lobby per level kesulitan yang MURNI (tanpa API Roblox).

	Satu zona = satu level kesulitan (Easy / Normal / Hard). Pemain memilih level
	dengan masuk ke zonanya sendiri, jadi tidak ada leader yang memilih untuk orang lain.

	Keputusan Richky (2026-12-21):
	  - Hitung mundur mulai saat pemain pertama masuk zona.
	  - Durasi 15–30 detik, tergantung jumlah pemain di zona (makin banyak makin cepat).
	  - Solo / co-op otomatis dari jumlah pemain saat berangkat.

	Aturan tambahan (dikonfirmasi Richky 2026-12-21: 1=30, 2=25, 3=20, 4=15 dtk):
	  - Sisa waktu hanya bisa berkurang; pemain keluar tidak menambah waktu.
	  - Zona kosong = hitung mundur batal.
	  - Zona penuh menolak pemain baru; satu zona hanya berangkat sekali per rombongan.
]]

local QueueRules = {}

QueueRules.Difficulty = table.freeze({
	Easy = "Easy",
	Normal = "Normal",
	Hard = "Hard",
})

QueueRules.Mode = table.freeze({
	Solo = "Solo",
	Coop = "Coop",
})

QueueRules.ZonePhase = table.freeze({
	Waiting = "Waiting", -- kosong
	Counting = "Counting", -- ada pemain, hitung mundur berjalan
	Launching = "Launching", -- rombongan sedang diteleport; zona terkunci
})

QueueRules.Reason = table.freeze({
	Full = "Full",
	Launching = "Launching",
	AlreadyQueued = "AlreadyQueued",
	NotQueued = "NotQueued",
})

export type Zone = {
	difficulty: string,
	phase: string,
	members: { number }, -- userId sesuai urutan masuk
	deadline: number?, -- waktu server saat berangkat
}

export type Settings = {
	maxPlayers: number,
	countdownByPlayers: { number },
}

export type Launch = {
	difficulty: string,
	mode: string,
	members: { number },
}

local function indexOf(list: { number }, value: number): number?
	for index, item in ipairs(list) do
		if item == value then return index end
	end
	return nil
end

function QueueRules.isValidDifficulty(value: any): boolean
	return type(value) == "string" and QueueRules.Difficulty[value] == value
end

function QueueRules.newZone(difficulty: string): Zone
	assert(QueueRules.isValidDifficulty(difficulty), "difficulty tidak valid: " .. tostring(difficulty))
	return { difficulty = difficulty, phase = QueueRules.ZonePhase.Waiting, members = {}, deadline = nil }
end

-- Durasi hitung mundur untuk jumlah pemain tertentu (dibatasi ke isi tabel).
function QueueRules.countdownFor(count: number, settings: Settings): number
	local list = settings.countdownByPlayers
	local index = math.clamp(count, 1, #list)
	return list[index]
end

function QueueRules.modeFor(count: number): string
	return if count <= 1 then QueueRules.Mode.Solo else QueueRules.Mode.Coop
end

-- Cek tanpa mengubah zona: dipakai sebelum pemain meninggalkan zona lamanya.
function QueueRules.canJoin(zone: Zone, userId: number, settings: Settings): (boolean, string?)
	if zone.phase == QueueRules.ZonePhase.Launching then return false, QueueRules.Reason.Launching end
	if indexOf(zone.members, userId) then return false, QueueRules.Reason.AlreadyQueued end
	if #zone.members >= settings.maxPlayers then return false, QueueRules.Reason.Full end
	return true, nil
end

function QueueRules.join(zone: Zone, userId: number, now: number, settings: Settings): (boolean, string?)
	local allowed, reason = QueueRules.canJoin(zone, userId, settings)
	if not allowed then return false, reason end
	table.insert(zone.members, userId)
	local target = now + QueueRules.countdownFor(#zone.members, settings)
	-- Sisa waktu hanya boleh memendek.
	local current = zone.deadline
	zone.deadline = if current then math.min(current, target) else target
	zone.phase = QueueRules.ZonePhase.Counting
	return true, nil
end

QueueRules.Move = table.freeze({
	None = "None", -- tetap seperti sekarang
	Leave = "Leave", -- keluar dari zona lama (tidak berdiri di zona mana pun)
	Join = "Join", -- tinggalkan zona lama (kalau ada) lalu masuk zona baru
	RejectOut = "RejectOut", -- ditolak, belum antre di mana pun: pindah ke luar zona tujuan
	RejectKeep = "RejectKeep", -- ditolak, tetap antre di zona lama: kembalikan ke zona lama
})

--[[
	Rencana perpindahan untuk satu pemain dalam satu polling.
	current = zona tempat pemain antre (atau nil), standing = zona tempat ia berdiri (atau nil).
	Zona baru dicek DULU; slot di zona lama hanya dilepas kalau zona baru benar-benar menerima.
]]
function QueueRules.planMove(current: Zone?, standing: Zone?, userId: number, settings: Settings): (string, string?)
	if standing == current then return QueueRules.Move.None, nil end
	if standing == nil then return QueueRules.Move.Leave, nil end
	local allowed, reason = QueueRules.canJoin(standing, userId, settings)
	if allowed then return QueueRules.Move.Join, nil end
	if current then return QueueRules.Move.RejectKeep, reason end
	return QueueRules.Move.RejectOut, reason
end

-- Pesan penolakan; angka kapasitas dari pengaturan, bukan ditulis tetap.
function QueueRules.rejectMessage(reason: string?, difficulty: string, maxPlayers: number, keptDifficulty: string?): string
	local text
	if reason == QueueRules.Reason.Full then
		text = ("Antrean %s penuh (%d/%d)."):format(string.upper(difficulty), maxPlayers, maxPlayers)
	else
		text = ("Rombongan %s sedang berangkat."):format(string.upper(difficulty))
	end
	if keptDifficulty then
		return text .. (" Kamu tetap di antrean %s."):format(string.upper(keptDifficulty))
	end
	return text .. " Tunggu rombongan berikutnya."
end

-- Titik keluar cadangan bila ExitPoint tidak ada, dalam koordinat lokal zona:
-- di lantai, di depan sisi +Z zona (sama dengan posisi ExitPoint dari build_lobby.py).
function QueueRules.fallbackExitOffset(_sizeX: number, sizeY: number, sizeZ: number, margin: number): (number, number, number)
	return 0, -sizeY / 2 + 0.5, sizeZ / 2 + margin
end

-- Pembatas pesan: pesan yang sama ke pemain yang sama paling sering sekali per cooldown.
export type NoticeLimiter = { [number]: { [string]: number } }

function QueueRules.newNoticeLimiter(): NoticeLimiter
	return {}
end

function QueueRules.shouldNotify(limiter: NoticeLimiter, userId: number, key: string, now: number, cooldown: number): boolean
	local perPlayer = limiter[userId]
	if not perPlayer then
		perPlayer = {}
		limiter[userId] = perPlayer
	end
	local last = perPlayer[key]
	if last and now - last < cooldown then return false end
	perPlayer[key] = now
	return true
end

function QueueRules.forgetNotices(limiter: NoticeLimiter, userId: number)
	limiter[userId] = nil
end

function QueueRules.leave(zone: Zone, userId: number): (boolean, string?)
	if zone.phase == QueueRules.ZonePhase.Launching then return false, QueueRules.Reason.Launching end
	local index = indexOf(zone.members, userId)
	if not index then return false, QueueRules.Reason.NotQueued end
	table.remove(zone.members, index)
	if #zone.members == 0 then
		zone.phase = QueueRules.ZonePhase.Waiting
		zone.deadline = nil
	end
	return true, nil
end

function QueueRules.remaining(zone: Zone, now: number): number?
	local deadline = zone.deadline
	if zone.phase ~= QueueRules.ZonePhase.Counting or not deadline then return nil end
	return math.max(0, deadline - now)
end

function QueueRules.shouldLaunch(zone: Zone, now: number): boolean
	local deadline = zone.deadline
	return zone.phase == QueueRules.ZonePhase.Counting and #zone.members > 0 and deadline ~= nil and now >= deadline
end

-- Mengunci zona dan mengembalikan rombongan tepat SATU kali.
function QueueRules.beginLaunch(zone: Zone, now: number): Launch?
	if not QueueRules.shouldLaunch(zone, now) then return nil end
	zone.phase = QueueRules.ZonePhase.Launching
	local members = table.clone(zone.members)
	return { difficulty = zone.difficulty, mode = QueueRules.modeFor(#members), members = members }
end

-- Setelah teleport selesai (berhasil atau gagal), zona dibuka lagi dan dikosongkan.
-- Pemain yang gagal diteleport dikembalikan ke lobby oleh service, bukan diantrekan otomatis.
function QueueRules.finishLaunch(zone: Zone)
	zone.phase = QueueRules.ZonePhase.Waiting
	zone.members = {}
	zone.deadline = nil
end

QueueRules.ConfigSource = table.freeze({
	Lobby = "Lobby", -- MemoryStore yang ditulis server Lobby (utama, aman dari client)
	TeleportData = "TeleportData", -- cadangan bila MemoryStore tidak terbaca
	Default = "Default", -- di luar reserved server (mis. tes Studio)
})

QueueRules.LaunchDecision = table.freeze({
	Teleport = "Teleport",
	AbortNoPlayers = "AbortNoPlayers",
	AbortNoServer = "AbortNoServer",
	AbortConfigNotSaved = "AbortConfigNotSaved",
})

export type MatchConfig = {
	difficulty: string,
	mode: string?,
	source: string,
}

local function readConfig(value: any): (string?, string?)
	if type(value) ~= "table" or not QueueRules.isValidDifficulty(value.difficulty) then return nil, nil end
	local mode = if value.mode == QueueRules.Mode.Solo or value.mode == QueueRules.Mode.Coop then value.mode else nil
	return value.difficulty, mode
end

-- Konfigurasi dari MemoryStore/TeleportData dianggap valid hanya bila difficulty-nya valid.
function QueueRules.isValidMatchConfig(value: any): boolean
	local difficulty = readConfig(value)
	return difficulty ~= nil
end

-- Place Game: tentukan konfigurasi match.
--   1. storeValue: MemoryStore (ditulis server Lobby; sumber utama).
--   2. teleportData: data teleport rombongan (cadangan; level yang sama dengan zona antrean).
--   3. default: hanya bila keduanya tidak ada (server bukan dari lobby, mis. Studio).
-- Jadi kegagalan baca MemoryStore tidak lagi diam-diam mengubah level ke Normal.
function QueueRules.resolveMatchConfig(storeValue: any, teleportData: any, default: string): MatchConfig
	local difficulty, mode = readConfig(storeValue)
	if difficulty then
		return { difficulty = difficulty, mode = mode, source = QueueRules.ConfigSource.Lobby }
	end
	difficulty, mode = readConfig(teleportData)
	if difficulty then
		return { difficulty = difficulty, mode = mode, source = QueueRules.ConfigSource.TeleportData }
	end
	return { difficulty = default, mode = nil, source = QueueRules.ConfigSource.Default }
end

-- Dipakai MatchConfigLoader: TeleportData hanya dibaca (readTeleportData bisa yield)
-- bila nilai MemoryStore tidak ada ATAU tidak valid. MemoryStore valid selalu prioritas.
function QueueRules.selectMatchConfig(storeValue: any, readTeleportData: () -> any, default: string): MatchConfig
	if QueueRules.isValidMatchConfig(storeValue) then
		return QueueRules.resolveMatchConfig(storeValue, nil, default)
	end
	return QueueRules.resolveMatchConfig(nil, readTeleportData(), default)
end

-- Ambil TeleportData dari join data pemain (place Game). Mengembalikan nil kalau
-- join data tidak ada / bukan tabel / tidak berasal dari place Lobby (bila ID-nya diketahui).
-- Hasilnya tetap divalidasi lagi oleh resolveMatchConfig.
function QueueRules.extractTeleportData(joinData: any, lobbyPlaceId: number): any
	if type(joinData) ~= "table" then return nil end
	if lobbyPlaceId ~= 0 and joinData.SourcePlaceId ~= lobbyPlaceId then return nil end
	local data = joinData.TeleportData
	if type(data) ~= "table" then return nil end
	return data
end

-- Kompatibilitas: hanya level dari satu sumber.
function QueueRules.resolveDifficulty(storeValue: any, default: string): string
	return QueueRules.resolveMatchConfig(storeValue, nil, default).difficulty
end

-- Server Lobby: boleh teleport atau harus batal? Teleport TANPA konfigurasi tersimpan
-- dilarang, karena server Game bisa memakai level yang salah.
function QueueRules.decideLaunch(groupSize: number, serverReserved: boolean, configSaved: boolean): string
	if groupSize <= 0 then return QueueRules.LaunchDecision.AbortNoPlayers end
	if not serverReserved then return QueueRules.LaunchDecision.AbortNoServer end
	if not configSaved then return QueueRules.LaunchDecision.AbortConfigNotSaved end
	return QueueRules.LaunchDecision.Teleport
end

-- Pelacak pemain yang sedang diteleport (key = userId, value = waktu mulai).
-- Dipakai server Lobby supaya pemain yang gagal teleport (sebagian atau semua rombongan)
-- selalu dipulihkan: status launching dihapus dan bisa antre lagi.
export type LaunchTracker = { [number]: number }

function QueueRules.newLaunchTracker(): LaunchTracker
	return {}
end

function QueueRules.markLaunching(tracker: LaunchTracker, userIds: { number }, now: number)
	for _, userId in ipairs(userIds) do
		tracker[userId] = now
	end
end

function QueueRules.isLaunching(tracker: LaunchTracker, userId: number): boolean
	return tracker[userId] ~= nil
end

-- Hapus status launching. Mengembalikan true kalau pemain memang sedang launching
-- (dipakai untuk TeleportInitFailed: hanya pemain yang gagal yang dipulihkan).
function QueueRules.clearLaunching(tracker: LaunchTracker, userId: number): boolean
	local was = tracker[userId] ~= nil
	tracker[userId] = nil
	return was
end

function QueueRules.isLaunchStale(startedAt: number?, now: number, timeout: number): boolean
	if startedAt == nil then return false end
	return now - startedAt >= timeout
end

-- Pemain yang sudah ditandai launching tapi tidak pernah keluar server sampai timeout.
function QueueRules.staleLaunches(tracker: LaunchTracker, now: number, timeout: number): { number }
	local stale = {}
	for userId, startedAt in pairs(tracker) do
		if QueueRules.isLaunchStale(startedAt, now, timeout) then
			table.insert(stale, userId)
		end
	end
	table.sort(stale)
	return stale
end

return QueueRules
