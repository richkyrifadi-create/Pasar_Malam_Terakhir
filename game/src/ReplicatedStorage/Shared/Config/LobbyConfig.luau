--!strict
--[[
	LobbyConfig — pengaturan lobby antrean per level kesulitan (place Lobby)
	dan cara place Game membaca konfigurasi match.

	Keputusan Richky (2026-12-21): lobby punya zona antrean terpisah untuk
	Easy / Normal / Hard. Hitung mundur mulai saat pemain pertama masuk zona,
	15–30 detik tergantung jumlah pemain.
]]
local deepFreeze = require(script.Parent.Parent.Util.DeepFreeze)

return deepFreeze({
	MaxPlayersPerZone = 4,
	-- Durasi hitung mundur menurut jumlah pemain di zona (indeks = jumlah pemain).
	-- Sisa waktu hanya bisa berkurang, tidak pernah bertambah.
	CountdownByPlayers = { 30, 25, 20, 15 },
	ZonePollInterval = 0.25, -- detik antar cek siapa yang berdiri di zona
	RejectNoticeCooldown = 3, -- detik; pesan "penuh"/"berangkat" tidak diulang lebih cepat dari ini
	FallbackExitMargin = 6, -- stud di depan zona bila ExitPoint tidak ditemukan

	-- Place ID diisi setelah experience dipublish (Studio: 0 = teleport dilewati).
	LobbyPlaceId = 0,
	GamePlaceId = 0,
	TeleportRetries = 3,
	TeleportRetryDelay = 2,
	-- Pemain yang sudah diteleport tapi masih di server setelah ini dianggap macet dan dikembalikan.
	LaunchStuckTimeout = 30,
	-- Batas waktu proses reserve + simpan + teleport (termasuk retry) sebelum watchdog boleh bekerja.
	LaunchPipelineGrace = 60,
	FirstPlayerWait = 30, -- place Game: tunggu pemain pertama untuk membaca TeleportData cadangan

	-- Konfigurasi match dikirim lewat MemoryStore (aman dari client) dengan key PrivateServerId.
	MatchConfigMapName = "MatchConfig",
	MatchConfigTtl = 900, -- detik
	MatchConfigReadRetries = 5,
	MatchConfigReadDelay = 1,

	DefaultDifficulty = "Normal",
})
