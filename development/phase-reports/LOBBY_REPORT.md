# Laporan — Lobby antrean per level kesulitan (issue #6)

Dikerjakan: Claude · Branch: `feat/lobby-pre-round` · Status Studio playtest: **Not run**

## Keputusan Richky (2026-12-21)
- Lobby **per level kesulitan**: zona antrean terpisah untuk Easy, Normal, dan Hard. Tidak ada leader yang memilih untuk orang lain.
- Hitung mundur mulai saat pemain pertama masuk zona, 15–30 detik tergantung jumlah pemain.
- Solo / co-op otomatis dari jumlah pemain saat berangkat.

Hitung mundur **dikonfirmasi Richky (2026-12-21)**: 1 pemain 30 dtk, 2 → 25, 3 → 20, 4 (penuh) → 15. Sisa waktu hanya bisa berkurang, zona kosong = batal, zona penuh menolak pemain baru.

## Arsitektur
- **Dua place dalam satu experience:** place **Lobby** (`game/lobby.project.json`) dan place **Game** (`game/default.project.json`).
- `Shared/Lobby/QueueRules.luau` berisi aturan murni: masuk, keluar, hitung mundur, berangkat sekali, dan membaca konfigurasi. Ada 23 unit test.
- `lobby/ServerScriptService/Services/QueueService.luau` mengecek posisi karakter tiap 0,25 dtk. Berdiri di zona berarti ikut antre. Saat waktu habis: `ReserveServer` → tulis `{difficulty, mode, members}` ke **MemoryStore** dengan key `PrivateServerId` → `TeleportAsync` rombongan.
- Place Game: `MatchConfigLoader` membaca MemoryStore lewat `game.PrivateServerId`, lalu `GameState` diberi atribut `Difficulty`, `DifficultySource`, dan `Mode`. Jalur ini server-ke-server, jadi client tidak bisa memalsukan level.
- `lobby/StarterPlayerScripts/LobbyClient.client.luau` menampilkan papan melayang per zona (level, x/4 pemain, sisa detik), kartu status, tombol **Keluar antrean** (56 px, untuk HP), dan toast pesan server.
- Map lobby dibuat oleh `game/tools/build_lobby.py` (jangan edit JSON manual).
- **Di luar scope:** angka balancing per difficulty (Difficulty System), hiding, perubahan objective.

## Perbaikan setelah review GPT (temuan 1–4)
1. **Kegagalan MemoryStore:** `GetSortedMap()` sekarang dipanggil di dalam `pcall` + retry, baik di `QueueService` maupun `MatchConfigLoader`. Seluruh proses berangkat dibungkus `pcall`. Apa pun hasilnya, zona selalu kembali ke `Waiting`, dan pemain yang gagal dikembalikan (status launching dan `QueuedDifficulty` dibersihkan). `MatchService` memakai `pcall` saat memuat konfigurasi, jadi `DifficultySource` tidak tertinggal `Pending`.
2. **Level salah saat penyimpanan gagal:** teleport **dibatalkan** kalau konfigurasi gagal disimpan (`QueueRules.decideLaunch` → `AbortConfigNotSaved`). Pemain kembali ke depan zona dengan pesan. Sebagai cadangan, kalau MemoryStore gagal **dibaca** di server Game, level diambil dari TeleportData rombongan (sumber `TeleportData`), bukan diam-diam jadi Normal. Normal hanya dipakai di luar reserved server.
3. **Teleport gagal sebagian:** status "sedang teleport" disimpan per pemain (`LaunchTracker`). `TeleportInitFailed` hanya memulihkan pemain yang gagal, sedangkan anggota lain tetap berangkat. Watchdog `LaunchStuckTimeout` (30 dtk setelah TeleportAsync berhasil; ada grace 60 dtk selama proses retry) mengembalikan pemain yang tidak pernah keluar server.
4. **Validasi mode:** hanya `Solo` / `Coop` yang diterima. Nilai lain menjadi `nil`, dan level tetap dipakai.

Tes baru di `QueueRules.spec.luau` mencakup: sumber konfigurasi (MemoryStore, TeleportData, Default, data rusak), keputusan batal/berangkat, teleport gagal sebagian, watchdog dan grace, pemain keluar saat teleport, validasi mode, dan `finishLaunch` berulang. Uji mutasi: kalau syarat `configSaved` dihapus, tes "konfigurasi gagal disimpan: teleport DIBATALKAN" gagal (runner keluar dengan kode 1).

## Perbaikan review ulang GPT (putaran 2)
1. **Mode dihitung ulang:** daftar pemain aktif dan mode dihitung ulang **setelah** reserve server dan **sebelum** konfigurasi disimpan. Daftar yang sama dipakai untuk teleport dan TeleportData. Contoh: 2 pemain, 1 disconnect → disimpan dan diteleport sebagai Solo. Kalau semua disconnect, batal.
2. **Tes integrasi teleport gagal sebagian:** alur berangkat dipindah ke `Shared/Lobby/LaunchFlow.luau`, dengan efek samping Roblox disuntikkan lewat `deps`. `QueueService` memberi implementasi asli. `tests/LaunchFlow.spec.luau` (12 tes) menjalankan alur lengkap dengan reserve, MemoryStore, dan teleport palsu. Kasus yang diuji: gagal sebagian (TeleportInitFailed saat dan sesudah TeleportAsync), pemain gagal antre lagi, watchdog + grace, gagal total, konfigurasi tidak tersimpan, reserve gagal, error di tengah alur, dan mode Studio.
3. **Fallback TeleportData:** `QueueRules.extractTeleportData` menolak join data kosong, tanpa TeleportData, bukan tabel, atau dari place lain. Tes memastikan kombinasi "MemoryStore gagal + data pemain pertama salah/tidak ada" menghasilkan sumber `Default`, dan TeleportData tidak pernah diberi label `Lobby`.

Uji mutasi: kalau perhitungan ulang dihapus, 2 tes LaunchFlow gagal. Kalau guard `onTeleportFailed` dihapus, 2 tes gagal.

## Perbaikan audit GPT (putaran 3)
1. **Fallback saat MemoryStore berisi data tidak valid:** `QueueRules.selectMatchConfig` (dipanggil langsung oleh `MatchConfigLoader.load`) membaca TeleportData bila nilai MemoryStore **nil atau tidak valid** (tanpa difficulty / difficulty tidak dikenal). MemoryStore yang valid tetap prioritas, dan TeleportData tidak dibaca sama sekali. Tes: nil + TD valid, tabel tanpa difficulty + TD valid, difficulty tidak valid + TD valid, MemoryStore valid prioritas, keduanya tidak valid → Default. Uji mutasi: kalau syarat dikembalikan ke `storeValue ~= nil`, 2 tes gagal.
2. **Pesan AbortNoPlayers:** pesan sendiri ("Rombongan kosong; keberangkatan dibatalkan…"). `LaunchFlow.messageFor(decision)` memetakan setiap keputusan ke pesannya, dengan tes per keputusan + tes alur AbortNoPlayers.

## Perbaikan audit GPT (putaran 4): disconnect selama `save()`
- Setelah `save()` selesai, daftar pemain dicek ulang. Kalau berubah, konfigurasi **disimpan ulang** dengan daftar dan mode terbaru (maks. `LaunchFlow.MaxSaveAttempts` = 3). Teleport hanya dijalankan kalau daftar setelah save terakhir sama dengan yang tersimpan. Hasilnya: konfigurasi tersimpan = TeleportData = daftar yang dikirim.
- Simpan ulang gagal, atau daftar terus berubah melebihi batas → teleport **dibatalkan** dan pemain yang masih di Lobby dipulihkan. Semua disconnect → `AbortNoPlayers`.
- Tes integrasi baru (6): Coop → Solo saat save (`Coop:2,Solo:1`), semua disconnect saat save, simpan ulang gagal, daftar terus berubah, save hanya sekali kalau daftar tetap, dan `sameMembers`. Uji mutasi: tanpa simpan ulang, 4 tes gagal.
- Sisa celah yang tidak bisa ditutup dari Lobby: pemain disconnect **selama** `TeleportAsync` sendiri. Server Game tetap memakai level yang benar, dan `members` tersimpan menunjukkan siapa yang diharapkan datang.

## Cek otomatis (bukan playtest)
- selene `src` + `lobby`: 0 error.
- rojo build kedua place: OK (`builds/PasarMalamTerakhir_Lobby.rbxlx`, `builds/PasarMalamTerakhir_FaseC.rbxlx`).
- Unit test: QueueRules 53/53, LaunchFlow 20/20 (integrasi), EnemyRules 21/21, ObjectiveRules 29/29, FuseSelection 5/5 (128/128).
- Navigasi map Game: 43/43 (tidak berubah).

## Checklist playtest Richky
Semua status awal **Not run**.

**Di Studio** (buka `PasarMalamTerakhir_Lobby.rbxlx`, Test → Local Server 2–4 pemain):
- [ ] L1 — Masuk zona Hard: papan menunjukkan 1/4 dan hitung mundur 30 detik. Kartu bawah menulis "Antre: HARD · Solo".
- [ ] L2 — Pemain kedua masuk zona yang sama: sisa waktu memendek (maks. 25), dan tampilan sama di kedua layar.
- [ ] L3 — Keluar zona (jalan atau tombol "Keluar antrean"): jumlah berkurang. Zona kosong berarti hitung mundur hilang.
- [ ] L4 — Pemain ke-5 masuk zona penuh: dipindah keluar dengan pesan "penuh".
- [ ] L5 — Hitung mundur habis: muncul pesan "Teleport hanya berjalan di game yang sudah dipublish", pemain dipindah ke depan zona, dan zona kembali kosong. Tidak ada start ganda.
- [ ] L6 — Tiga zona berjalan sendiri-sendiri, tidak saling mengganggu.
- [ ] L7 — UI terbaca dan tombol bisa ditekan di emulator HP (Studio → Device).
- [ ] L8 — Place Game dibuka langsung di Studio: Output menulis `Difficulty: Normal (Default)`.

**Setelah dipublish** (lihat langkah di bawah):
- [ ] L9 — Solo: 1 pemain di zona Easy → teleport ke server Game baru, dan Output server Game menulis `Difficulty: Easy (Lobby)`.
- [ ] L10 — Co-op: 2–4 pemain di zona yang sama → semua masuk server Game yang **sama**.
- [ ] L11 — Dua rombongan berbeda tidak masuk server yang sama.
- [ ] L12 — Salah satu anggota rombongan gagal teleport (mis. keluar saat hitung mundur habis): anggota lain tetap berangkat, dan pemain yang gagal bisa antre lagi.
- [ ] L13 — Output server Game menulis sumber `Lobby` (bukan `TeleportData`/`Default`) untuk match dari lobby.

## Langkah publish (dilakukan Richky)
1. Publish `PasarMalamTerakhir_Lobby.rbxlx` sebagai **start place** experience.
2. Di Creator Dashboard / Asset Manager → Places, tambah place baru dari `PasarMalamTerakhir_FaseC.rbxlx` (place Game).
3. Salin Place ID keduanya ke `game/src/ReplicatedStorage/Shared/Config/LobbyConfig.luau` (`LobbyPlaceId`, `GamePlaceId`). Claude bisa mengisinya kalau Richky kirim ID-nya.
4. Game Settings → Security → nyalakan **Enable Studio Access to API Services** (untuk MemoryStore saat tes).
5. Build ulang dan publish ulang kedua place.

## Batasan / risiko
- Teleport dan MemoryStore hanya bisa diverifikasi di game yang sudah dipublish (L9–L11).
- Kalau MemoryStore gagal **ditulis**, keberangkatan dibatalkan (pemain diminta antre lagi). Kalau gagal **dibaca**, server Game memakai TeleportData, yang lewat client sehingga secara teori bisa diubah exploiter. Dampaknya hanya ke rombongan itu sendiri.
- Belum ada lobby di dalam place Game. Pemain yang masuk server Game langsung (tanpa lobby) bermain dengan Normal.
- Difficulty belum mengubah perilaku Pak Darto. Itu tugas Difficulty System berikutnya, yang membaca atribut `GameState.Difficulty`.
