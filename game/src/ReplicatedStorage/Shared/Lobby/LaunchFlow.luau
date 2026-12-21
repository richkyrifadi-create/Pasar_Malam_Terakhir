--!strict
--[[
	LaunchFlow — alur berangkat rombongan dari place Lobby, TANPA API Roblox langsung.

	Semua efek samping (reserve server, simpan MemoryStore, teleport, kembalikan pemain)
	disuntikkan lewat `deps`. QueueService memberi implementasi Roblox asli; tes memberi
	implementasi palsu. Dengan begitu alur lengkapnya (termasuk teleport gagal sebagian dan
	error di tengah jalan) bisa diuji otomatis tanpa Studio.

	Jaminan:
	  - Zona SELALU dibuka lagi (finishLaunch), apa pun yang terjadi.
	  - Daftar pemain aktif dan mode DIHITUNG ULANG tepat sebelum konfigurasi disimpan,
	    jadi pemain yang disconnect selama hitungan/retry tidak membuat mode salah.
	  - Konfigurasi wajib tersimpan sebelum teleport; kalau tidak, batal.
	  - Pemain yang gagal (semua atau sebagian) dihapus dari status launching dan
	    dikembalikan ke lobby, sehingga bisa antre lagi.
]]

local QueueRules = require(script.Parent.QueueRules)

local LaunchFlow = {}

LaunchFlow.Outcome = table.freeze({
	Teleported = "Teleported",
	SkippedStudio = "SkippedStudio",
	AbortNoPlayers = QueueRules.LaunchDecision.AbortNoPlayers,
	AbortNoServer = QueueRules.LaunchDecision.AbortNoServer,
	AbortConfigNotSaved = QueueRules.LaunchDecision.AbortConfigNotSaved,
	TeleportFailed = "TeleportFailed",
	Error = "Error",
})

LaunchFlow.Message = table.freeze({
	SkippedStudio = "Teleport hanya berjalan di game yang sudah dipublish. Hitung mundur berhasil.",
	AbortNoPlayers = "Rombongan kosong; keberangkatan dibatalkan. Silakan masuk antrean lagi.",
	AbortNoServer = "Gagal menyiapkan server. Coba masuk antrean lagi.",
	AbortConfigNotSaved = "Gagal menyimpan level permainan. Coba masuk antrean lagi.",
	TeleportFailed = "Teleport gagal. Coba masuk antrean lagi.",
	Error = "Terjadi masalah saat berangkat. Coba masuk antrean lagi.",
	InitFailed = "Teleport gagal. Coba masuk antrean lagi.",
	Stuck = "Teleport tidak selesai. Silakan masuk antrean lagi.",
})

export type Deps = {
	teleportEnabled: boolean, -- false di Studio / GamePlaceId belum diisi
	isPresent: (userId: number) -> boolean, -- pemain masih di server Lobby?
	reserve: () -> (boolean, string?, string?), -- ok, accessCode, privateServerId
	save: (privateServerId: string, config: { [string]: any }) -> boolean,
	teleport: (accessCode: string, userIds: { number }, data: { [string]: any }) -> boolean,
	returnToLobby: (userId: number, message: string) -> (),
	now: () -> number,
	pipelineGrace: number,
}

export type Result = {
	outcome: string,
	mode: string?,
	members: { number }, -- pemain yang benar-benar diproses pada langkah terakhir
}

-- Berapa kali konfigurasi boleh disimpan ulang karena pemain disconnect selama save.
LaunchFlow.MaxSaveAttempts = 3

function LaunchFlow.sameMembers(a: { number }, b: { number }): boolean
	if #a ~= #b then return false end
	for index, userId in ipairs(a) do
		if b[index] ~= userId then return false end
	end
	return true
end

-- Pemain aktif + mode terbaru dari rencana awal.
function LaunchFlow.refresh(plan: QueueRules.Launch, isPresent: (number) -> boolean): QueueRules.Launch
	local active = {}
	for _, userId in ipairs(plan.members) do
		if isPresent(userId) then
			table.insert(active, userId)
		end
	end
	return { difficulty = plan.difficulty, mode = QueueRules.modeFor(#active), members = active }
end

-- Pesan untuk pemain per keputusan batal (setiap keputusan punya pesannya sendiri).
function LaunchFlow.messageFor(decision: string): string
	if decision == QueueRules.LaunchDecision.AbortNoPlayers then return LaunchFlow.Message.AbortNoPlayers end
	if decision == QueueRules.LaunchDecision.AbortNoServer then return LaunchFlow.Message.AbortNoServer end
	if decision == QueueRules.LaunchDecision.AbortConfigNotSaved then return LaunchFlow.Message.AbortConfigNotSaved end
	return LaunchFlow.Message.Error
end

local function returnAll(deps: Deps, tracker: QueueRules.LaunchTracker, userIds: { number }, message: string)
	for _, userId in ipairs(userIds) do
		QueueRules.clearLaunching(tracker, userId)
		if deps.isPresent(userId) then
			deps.returnToLobby(userId, message)
		end
	end
end

local function runSteps(deps: Deps, plan: QueueRules.Launch, tracker: QueueRules.LaunchTracker): Result
	if not deps.teleportEnabled then
		returnAll(deps, tracker, plan.members, LaunchFlow.Message.SkippedStudio)
		return { outcome = LaunchFlow.Outcome.SkippedStudio, mode = plan.mode, members = plan.members }
	end

	local reserved, accessCode, privateServerId = deps.reserve()
	reserved = reserved and accessCode ~= nil and privateServerId ~= nil

	-- Hitung ulang SETELAH reserve (yang bisa lama karena retry) dan SEBELUM menyimpan.
	-- save() juga bisa yield; kalau daftar berubah selama save, simpan ulang dengan daftar terbaru
	-- supaya konfigurasi tersimpan, TeleportData, dan pemain yang dikirim selalu sama.
	local current = LaunchFlow.refresh(plan, deps.isPresent)
	local saved = false
	if reserved then
		for _ = 1, LaunchFlow.MaxSaveAttempts do
			if #current.members == 0 then
				saved = false
				break
			end
			saved = deps.save(privateServerId :: string, {
				difficulty = current.difficulty,
				mode = current.mode,
				members = current.members,
			})
			if not saved then break end
			local after = LaunchFlow.refresh(plan, deps.isPresent)
			if LaunchFlow.sameMembers(after.members, current.members) then break end
			-- Daftar berubah selama save: konfigurasi yang tersimpan sudah basi.
			current = after
			saved = false
		end
	end

	local decision = QueueRules.decideLaunch(#current.members, reserved, saved)
	if decision ~= QueueRules.LaunchDecision.Teleport then
		returnAll(deps, tracker, plan.members, LaunchFlow.messageFor(decision))
		return { outcome = decision, mode = current.mode, members = current.members }
	end

	-- Teleport tepat daftar yang tersimpan (data cadangan memakai mode yang sama).
	local ok = deps.teleport(accessCode :: string, current.members, { difficulty = current.difficulty, mode = current.mode })
	if not ok then
		returnAll(deps, tracker, plan.members, LaunchFlow.Message.TeleportFailed)
		return { outcome = LaunchFlow.Outcome.TeleportFailed, mode = current.mode, members = current.members }
	end

	-- Pemain dari rencana awal yang sudah tidak ada: bersihkan status.
	for _, userId in ipairs(plan.members) do
		if not table.find(current.members, userId) then
			QueueRules.clearLaunching(tracker, userId)
		end
	end
	-- Mulai jam watchdog hanya untuk yang masih berstatus launching
	-- (yang sudah kena TeleportInitFailed selama TeleportAsync tidak ditandai lagi).
	local started = {}
	for _, userId in ipairs(current.members) do
		if QueueRules.isLaunching(tracker, userId) then
			table.insert(started, userId)
		end
	end
	QueueRules.markLaunching(tracker, started, deps.now())
	return { outcome = LaunchFlow.Outcome.Teleported, mode = current.mode, members = current.members }
end

-- Jalankan alur lengkap untuk satu zona. Tidak pernah melempar error.
function LaunchFlow.run(deps: Deps, zone: QueueRules.Zone, plan: QueueRules.Launch, tracker: QueueRules.LaunchTracker): Result
	-- Grace: watchdog belum boleh bekerja selama reserve/simpan/teleport (termasuk retry).
	QueueRules.markLaunching(tracker, plan.members, deps.now() + deps.pipelineGrace)
	local ok, result = pcall(runSteps, deps, plan, tracker)
	if not ok then
		returnAll(deps, tracker, plan.members, LaunchFlow.Message.Error)
		result = { outcome = LaunchFlow.Outcome.Error, mode = nil, members = {} }
	end
	QueueRules.finishLaunch(zone)
	return result :: Result
end

-- TeleportInitFailed: pulihkan HANYA pemain itu. Mengembalikan true kalau dia dipulihkan.
function LaunchFlow.onTeleportFailed(deps: Deps, tracker: QueueRules.LaunchTracker, userId: number): boolean
	if not QueueRules.clearLaunching(tracker, userId) then return false end
	if deps.isPresent(userId) then
		deps.returnToLobby(userId, LaunchFlow.Message.InitFailed)
	end
	return true
end

-- Watchdog: kembalikan pemain yang tidak pernah keluar server setelah teleport.
function LaunchFlow.sweepStuck(deps: Deps, tracker: QueueRules.LaunchTracker, timeout: number): { number }
	local stuck = QueueRules.staleLaunches(tracker, deps.now(), timeout)
	for _, userId in ipairs(stuck) do
		QueueRules.clearLaunching(tracker, userId)
		if deps.isPresent(userId) then
			deps.returnToLobby(userId, LaunchFlow.Message.Stuck)
		end
	end
	return stuck
end

return LaunchFlow
