--!strict
--[[
	LobbyRules — aturan lobby pra-ronde yang MURNI (tanpa API Roblox).

	Menyimpan dan mengubah state lobby: urutan masuk pemain, leader, epoch leader,
	difficulty terpilih, deadline, dan kunci start. LobbyService (server) hanya
	meneruskan event Roblox ke fungsi-fungsi ini, jadi seluruh logika rawan race
	(handoff, timeout, double-start, request basi) bisa diuji di game/tests.

	Keputusan Richky (issue #6):
	  - Private server: pemilik private server = leader.
	  - Public server: pemain pertama yang masuk = leader.
	  - Leader keluar: pindah ke pemain berikutnya sesuai urutan masuk (FIFO).
	  - Difficulty belum dikonfirmasi dalam 30 detik: Normal.
	  - Leader mengatur difficulty untuk semua pemain.
]]

local LobbyRules = {}

LobbyRules.Phase = table.freeze({
	Lobby = "Lobby", -- pemilihan terbuka
	Locked = "Locked", -- konfigurasi terkunci, match dimulai (tidak bisa kembali)
})

LobbyRules.Difficulty = table.freeze({
	Easy = "Easy",
	Normal = "Normal",
	Hard = "Hard",
})

LobbyRules.Mode = table.freeze({
	Solo = "Solo",
	Coop = "Coop",
})

LobbyRules.Request = table.freeze({
	SetDifficulty = "SetDifficulty",
	Start = "Start",
})

LobbyRules.Reason = table.freeze({
	NotInLobby = "NotInLobby",
	UnknownPlayer = "UnknownPlayer",
	NotLeader = "NotLeader",
	StaleEpoch = "StaleEpoch",
	InvalidDifficulty = "InvalidDifficulty",
	UnknownRequest = "UnknownRequest",
})

LobbyRules.LockCause = table.freeze({
	LeaderStart = "LeaderStart",
	Timeout = "Timeout",
})

export type State = {
	phase: string,
	ownerId: number, -- 0 = bukan private server milik pemain
	joinOrder: { number }, -- userId sesuai urutan masuk, hanya yang masih di server
	leaderId: number?,
	leaderEpoch: number, -- naik setiap leader berganti; request membawa epoch ini
	difficulty: string?, -- nil = belum dikonfirmasi leader
	deadline: number, -- waktu server saat timeout berlaku
}

export type LockedConfig = {
	difficulty: string,
	mode: string,
	playerCount: number,
	cause: string,
}

local function indexOf(list: { number }, value: number): number?
	for index, item in ipairs(list) do
		if item == value then return index end
	end
	return nil
end

local function setLeader(state: State, userId: number?): boolean
	if state.leaderId == userId then return false end
	state.leaderId = userId
	state.leaderEpoch += 1
	return true
end

-- Leader yang seharusnya untuk state saat ini: owner kalau ada di server, selain itu FIFO.
function LobbyRules.expectedLeader(state: State): number?
	if state.ownerId ~= 0 and indexOf(state.joinOrder, state.ownerId) then
		return state.ownerId
	end
	return state.joinOrder[1]
end

function LobbyRules.new(ownerId: number, now: number, timeoutSeconds: number): State
	return {
		phase = LobbyRules.Phase.Lobby,
		ownerId = if ownerId > 0 then ownerId else 0,
		joinOrder = {},
		leaderId = nil,
		leaderEpoch = 0,
		difficulty = nil,
		deadline = now + timeoutSeconds,
	}
end

-- Pemain masuk. Mengembalikan true jika leader berubah.
-- Setelah terkunci, urutan tetap dicatat (untuk info), tapi leader tidak lagi berpindah.
function LobbyRules.addPlayer(state: State, userId: number): boolean
	if indexOf(state.joinOrder, userId) then return false end
	table.insert(state.joinOrder, userId)
	if state.phase ~= LobbyRules.Phase.Lobby then return false end
	return setLeader(state, LobbyRules.expectedLeader(state))
end

-- Pemain keluar. Mengembalikan true jika leader berubah.
function LobbyRules.removePlayer(state: State, userId: number): boolean
	local index = indexOf(state.joinOrder, userId)
	if not index then return false end
	table.remove(state.joinOrder, index)
	if state.phase ~= LobbyRules.Phase.Lobby then return false end
	return setLeader(state, LobbyRules.expectedLeader(state))
end

function LobbyRules.isValidDifficulty(value: any): boolean
	return type(value) == "string" and LobbyRules.Difficulty[value] == value
end

-- Validasi request client. Semua parameter berasal dari jaringan, jadi bertipe any.
function LobbyRules.validateRequest(state: State, userId: number, epoch: any, kind: any, value: any): (boolean, string?)
	if state.phase ~= LobbyRules.Phase.Lobby then return false, LobbyRules.Reason.NotInLobby end
	if not indexOf(state.joinOrder, userId) then return false, LobbyRules.Reason.UnknownPlayer end
	if state.leaderId ~= userId then return false, LobbyRules.Reason.NotLeader end
	if epoch ~= state.leaderEpoch then return false, LobbyRules.Reason.StaleEpoch end
	if kind == LobbyRules.Request.SetDifficulty then
		if not LobbyRules.isValidDifficulty(value) then return false, LobbyRules.Reason.InvalidDifficulty end
		return true, nil
	elseif kind == LobbyRules.Request.Start then
		return true, nil
	end
	return false, LobbyRules.Reason.UnknownRequest
end

-- Terapkan pilihan difficulty (panggil hanya setelah validateRequest lolos).
function LobbyRules.setDifficulty(state: State, value: string)
	state.difficulty = value
end

function LobbyRules.modeFor(playerCount: number): string
	return if playerCount <= 1 then LobbyRules.Mode.Solo else LobbyRules.Mode.Coop
end

function LobbyRules.isTimedOut(state: State, now: number): boolean
	return state.phase == LobbyRules.Phase.Lobby and now >= state.deadline
end

-- Satu-satunya jalan keluar dari Lobby. Mengembalikan konfigurasi final tepat SATU kali;
-- pemanggilan berikutnya (timeout dan Start bersamaan, disconnect, dll.) mengembalikan nil.
function LobbyRules.lock(state: State, cause: string): LockedConfig?
	if state.phase ~= LobbyRules.Phase.Lobby then return nil end
	if #state.joinOrder == 0 then return nil end -- tidak memulai match tanpa pemain
	state.phase = LobbyRules.Phase.Locked
	local difficulty = state.difficulty or LobbyRules.Difficulty.Normal
	state.difficulty = difficulty
	return {
		difficulty = difficulty,
		mode = LobbyRules.modeFor(#state.joinOrder),
		playerCount = #state.joinOrder,
		cause = cause,
	}
end

return LobbyRules
