--!strict
--[[
	ObjectiveRules — aturan objektif yang MURNI (tanpa API Roblox).

	Dipakai server untuk memvalidasi interaksi dan oleh client untuk
	menampilkan teks objektif. Karena tidak menyentuh Instance apa pun,
	modul ini bisa diuji otomatis di luar Roblox (lihat game/tests).

	Keputusan yang disetujui Richky (2026-12-20):
	  menang = panel menyala -> gerbang terbuka -> pemain benar-benar keluar
	  lewat gerbang (masuk escape trigger). Menyalakan panel BELUM menang.
]]

local ObjectiveRules = {}

-- Fase match. GameConfig.Phases memakai tabel yang sama.
ObjectiveRules.Phase = table.freeze({
	Loading = "Loading",
	Exploring = "Exploring", -- cari & pasang sekring
	PowerRestored = "PowerRestored", -- panel menyala, gerbang terbuka, kabur!
	Completed = "Completed", -- semua pemain berhasil kabur
})

ObjectiveRules.PanelAction = table.freeze({
	None = "None",
	Install = "Install",
	Activate = "Activate",
})

local Phase = ObjectiveRules.Phase
local PanelAction = ObjectiveRules.PanelAction

-- Alasan penolakan (dipakai untuk log debug & tes)
ObjectiveRules.Reason = table.freeze({
	WrongPhase = "WrongPhase",
	NotAlive = "NotAlive",
	TooFar = "TooFar",
	AlreadyCollected = "AlreadyCollected",
	Cooldown = "Cooldown",
	NothingToInstall = "NothingToInstall",
	NotEnoughFuses = "NotEnoughFuses",
	AlreadyPowered = "AlreadyPowered",
	Escaped = "Escaped",
})
local Reason = ObjectiveRules.Reason

export type InteractionContext = {
	phase: string,
	alive: boolean,
	escaped: boolean?,
	distance: number,
	maxDistance: number,
	onCooldown: boolean,
}

-- Validasi umum untuk semua interaksi objektif.
local function checkCommon(ctx: InteractionContext): (boolean, string?)
	if ctx.phase ~= Phase.Exploring then
		return false, Reason.WrongPhase
	end
	if not ctx.alive then
		return false, Reason.NotAlive
	end
	if ctx.escaped then
		return false, Reason.Escaped
	end
	if ctx.onCooldown then
		return false, Reason.Cooldown
	end
	-- distance bisa NaN/inf kalau karakter hilang; perbandingan `not (<=)` menolak keduanya
	if not (ctx.distance <= ctx.maxDistance) then
		return false, Reason.TooFar
	end
	return true, nil
end

export type FuseContext = InteractionContext & { alreadyCollected: boolean }

function ObjectiveRules.canCollectFuse(ctx: FuseContext): (boolean, string?)
	if ctx.alreadyCollected then
		return false, Reason.AlreadyCollected
	end
	return checkCommon(ctx)
end

export type PanelState = {
	collected: number,
	installed: number,
	required: number,
	powered: boolean,
}

-- Aksi apa yang tersedia di panel saat ini.
function ObjectiveRules.panelAction(state: PanelState): string
	if state.powered then
		return PanelAction.None
	end
	if state.installed >= state.required then
		return PanelAction.Activate
	end
	if state.collected > state.installed then
		return PanelAction.Install
	end
	return PanelAction.None
end

export type PanelContext = InteractionContext & PanelState

function ObjectiveRules.canInstallFuses(ctx: PanelContext): (boolean, string?)
	if ctx.powered then
		return false, Reason.AlreadyPowered
	end
	if ctx.collected <= ctx.installed then
		return false, Reason.NothingToInstall
	end
	return checkCommon(ctx)
end

function ObjectiveRules.canActivatePanel(ctx: PanelContext): (boolean, string?)
	if ctx.powered then
		return false, Reason.AlreadyPowered
	end
	if ctx.installed < ctx.required then
		return false, Reason.NotEnoughFuses
	end
	return checkCommon(ctx)
end

-- Titik (dalam ruang lokal zona) berada di dalam kotak berukuran `size`?
function ObjectiveRules.isInsideBox(localX: number, localY: number, localZ: number, sizeX: number, sizeY: number, sizeZ: number): boolean
	return math.abs(localX) <= sizeX / 2 and math.abs(localY) <= sizeY / 2 and math.abs(localZ) <= sizeZ / 2
end

-- Anti-teleport sederhana: perpindahan antar sampel harus masuk akal.
function ObjectiveRules.isPlausibleMove(distance: number, elapsed: number, maxSpeed: number, margin: number): boolean
	return distance <= maxSpeed * math.max(elapsed, 0) + margin
end

--[[
	Pelacak pelarian (anti-teleport + wajib lewat gerbang).

	Server mengambil sampel posisi tiap pemain secara berkala. Pemain baru
	dianggap kabur jika server melihat urutan ini, dengan setiap langkah
	berkecepatan wajar:
	    di dalam pasar  ->  di jalur gerbang  ->  di EscapeZone

	Aturan penting (perbaikan dari review GPT, PR #2):
	  - Sampel yang DITOLAK (perpindahan mustahil) TIDAK menjadi baseline.
	    Teleport ke EscapeZone lalu diam di sana tetap tidak dihitung kabur.
	  - Selang waktu dibatasi (maxElapsed) supaya menunggu lama tidak
	    membuat lompatan jauh menjadi "wajar".
	  - Kalau ditolak terus-menerus (mis. lag parah / rubber-band), baseline
	    diatur ulang ke posisi sekarang TAPI progres jalur direset, jadi
	    pemain harus kembali melewati pasar -> gerbang -> zona.
]]
export type EscapeTracker = {
	hasBaseline: boolean,
	x: number,
	y: number,
	z: number,
	t: number,
	seenInside: boolean,
	passedGate: boolean,
	rejectStreak: number,
}

export type EscapeSample = {
	x: number,
	y: number,
	z: number,
	t: number,
	inMarket: boolean,
	inGate: boolean,
	inZone: boolean,
}

export type EscapeLimits = {
	maxSpeed: number,
	margin: number,
	maxElapsed: number,
	maxRejectStreak: number,
}

ObjectiveRules.EscapeStep = table.freeze({
	Tracking = "Tracking",
	Rejected = "Rejected",
	Rebaselined = "Rebaselined",
	Escaped = "Escaped",
})
local EscapeStep = ObjectiveRules.EscapeStep

function ObjectiveRules.newEscapeTracker(): EscapeTracker
	return {
		hasBaseline = false,
		x = 0,
		y = 0,
		z = 0,
		t = 0,
		seenInside = false,
		passedGate = false,
		rejectStreak = 0,
	}
end

local function setBaseline(tracker: EscapeTracker, sample: EscapeSample)
	tracker.hasBaseline = true
	tracker.x, tracker.y, tracker.z, tracker.t = sample.x, sample.y, sample.z, sample.t
end

-- Memproses satu sampel. Mengubah `tracker` dan mengembalikan hasil langkahnya.
function ObjectiveRules.stepEscapeTracker(tracker: EscapeTracker, sample: EscapeSample, limits: EscapeLimits): string
	if not tracker.hasBaseline then
		setBaseline(tracker, sample)
		tracker.seenInside = sample.inMarket
		tracker.passedGate = false
		tracker.rejectStreak = 0
		return EscapeStep.Tracking
	end

	local dx, dy, dz = sample.x - tracker.x, sample.y - tracker.y, sample.z - tracker.z
	local distance = math.sqrt(dx * dx + dy * dy + dz * dz)
	local elapsed = math.min(sample.t - tracker.t, limits.maxElapsed)
	if not ObjectiveRules.isPlausibleMove(distance, elapsed, limits.maxSpeed, limits.margin) then
		tracker.rejectStreak += 1
		if tracker.rejectStreak >= limits.maxRejectStreak then
			setBaseline(tracker, sample)
			tracker.seenInside = false
			tracker.passedGate = false
			tracker.rejectStreak = 0
			return EscapeStep.Rebaselined
		end
		-- baseline TIDAK diperbarui
		return EscapeStep.Rejected
	end

	tracker.rejectStreak = 0
	setBaseline(tracker, sample)
	if sample.inMarket then
		tracker.seenInside = true
	end
	if tracker.seenInside and sample.inGate then
		tracker.passedGate = true
	end
	if tracker.passedGate and sample.inZone then
		return EscapeStep.Escaped
	end
	return EscapeStep.Tracking
end

export type EscapeSummary = { complete: boolean, escaped: number, total: number }

-- Match selesai jika ada pemain dan SEMUA pemain yang masih di server sudah kabur.
function ObjectiveRules.evaluateEscape(escapedFlags: { boolean }): EscapeSummary
	local escaped = 0
	for _, flag in ipairs(escapedFlags) do
		if flag then
			escaped += 1
		end
	end
	local total = #escapedFlags
	return { complete = total > 0 and escaped == total, escaped = escaped, total = total }
end

export type ObjectiveState = {
	phase: string,
	collected: number,
	installed: number,
	required: number,
	powered: boolean,
	gateOpen: boolean,
	localEscaped: boolean,
	escapedCount: number,
	playerCount: number,
}

-- Teks objektif saat ini untuk HUD. Mengembalikan (kunci, teks).
function ObjectiveRules.objectiveFor(s: ObjectiveState): (string, string)
	if s.phase == Phase.Completed then
		return "Completed", "Kalian berhasil kabur dari pasar malam."
	end
	if s.localEscaped then
		return "WaitingForTeam", ("Kamu selamat. Menunggu tim (%d/%d keluar)."):format(s.escapedCount, s.playerCount)
	end
	if s.phase == Phase.PowerRestored or s.powered then
		if s.gateOpen then
			return "Escape", "Gerbang terbuka! Kabur lewat gerbang selatan."
		end
		return "GateOpening", "Listrik menyala... gerbang sedang terbuka."
	end
	if s.phase ~= Phase.Exploring then
		return "Loading", "Menyiapkan pasar malam..."
	end
	if s.installed >= s.required then
		return "Activate", "Nyalakan panel listrik di gedung teknisi."
	end
	if s.collected >= s.required then
		return "Install", "Semua sekring terkumpul. Pasang di panel listrik gedung teknisi."
	end
	if s.collected > s.installed then
		return "Collect", ("Cari sekring (%d/%d). Sekring bisa dipasang di panel kapan saja."):format(s.collected, s.required)
	end
	return "Collect", ("Cari sekring yang tersebar di pasar malam (%d/%d)."):format(s.collected, s.required)
end

export type Feedback = {
	kind: string,
	by: string?,
	count: number?,
	required: number?,
}

-- Teks notifikasi singkat untuk event dari server. nil = tidak ditampilkan.
function ObjectiveRules.feedbackText(f: Feedback, localName: string): string?
	local who = if f.by == localName then "Kamu" else (f.by or "Seseorang")
	if f.kind == "FuseCollected" then
		return ("%s menemukan sekring (%d/%d)"):format(who, f.count or 0, f.required or 0)
	elseif f.kind == "FuseInstalled" then
		return ("%s memasang sekring ke panel (%d/%d)"):format(who, f.count or 0, f.required or 0)
	elseif f.kind == "PanelPowered" then
		return ("%s menyalakan panel. Gerbang terbuka!"):format(who)
	elseif f.kind == "PlayerEscaped" then
		return ("%s berhasil kabur!"):format(who)
	elseif f.kind == "MatchCompleted" then
		return "Semua pemain berhasil kabur!"
	end
	return nil
end

return ObjectiveRules
