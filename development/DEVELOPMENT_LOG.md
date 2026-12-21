# Development Log

## 2026-12-21 — Perbaikan 3 temuan kapasitas antrean (PR #9) — Claude
- Disetujui Richky: pesan penuh dari `MaxPlayersPerZone`; titik keluar cadangan + pembatas pesan (3 dtk) kalau ExitPoint hilang; pindah ke zona penuh tidak melepas slot zona lama (`canJoin`/`planMove`). Urutan masuk bersamaan didokumentasikan sebagai perilaku yang diketahui.
- Tes: harness `LobbyHarness`, QueueServiceCapacity 13, QueueRules +7. Uji mutasi menangkap keempat jenis regresi.
- Cek otomatis: selene 0 error, rojo build Game + Lobby OK, unit test 148/148. Studio: L1–L3 PASS (sebelum perubahan ini, perlu dicek ulang singkat), L4–L8 Not run.

## 2026-12-21 — Playtest L1–L3 + audit kapasitas antrean (L4) — Claude
- Richky: L1, L2, L3 PASS di Studio. L4 belum dites manual (laptop freeze dengan 5 pemain).
- Audit kapasitas tanpa mengubah implementasi: tes simulasi `QueueServiceCapacity` (5) memuat QueueService asli; tes QueueRules zona penuh diperkuat (deadline/fase tetap). Uji mutasi menangkap 4 jenis bug.
- Cek otomatis: selene 0 error, rojo build Game + Lobby OK, unit test 133/133. L4 Studio: Not run.

## 2026-12-21 — Perbaikan audit GPT PR #9 (putaran 4) — Claude
- Race disconnect selama MemoryStore save: daftar dicek ulang setelah save, simpan ulang bila berubah (maks. 3), batal kalau gagal. 6 tes integrasi baru.
- Cek otomatis: selene 0 error, rojo build Game + Lobby OK, unit test 128/128, navigasi 43/43. Studio/published playtest L1–L13: Not run.

## 2026-12-21 — Perbaikan audit GPT PR #9 (putaran 3) — Claude
- Fallback TeleportData juga dipakai saat MemoryStore berisi data tidak valid (`selectMatchConfig`). Pesan khusus `AbortNoPlayers` (`messageFor`).
- Cek otomatis: selene 0 error, rojo build Game + Lobby OK, unit test 122/122, navigasi 43/43. Studio playtest L1–L13: Not run (menunggu Richky).

## 2026-12-21 — Perbaikan review ulang GPT PR #9 (putaran 2) — Claude
- Mode dan daftar pemain dihitung ulang sebelum simpan dan teleport. Alur berangkat dipindah ke `LaunchFlow` (dependensi disuntikkan) + 12 tes integrasi. `extractTeleportData` + tes fallback.
- Cek otomatis: selene 0 error, rojo build 2 place OK, unit test 114/114, navigasi 43/43. Studio playtest Not run.

## 2026-12-21 — Perbaikan review GPT PR #9 — Claude
- Temuan 1–4 ditindaklanjuti: MemoryStore (termasuk `GetSortedMap`) di dalam pcall + retry; teleport dibatalkan kalau konfigurasi gagal disimpan; cadangan TeleportData saat MemoryStore gagal dibaca; `LaunchTracker` per pemain untuk teleport gagal sebagian + watchdog; validasi mode Solo/Coop.
- Cek otomatis: selene 0 error, rojo build 2 place OK, unit test 97/97 (QueueRules 42), navigasi 43/43. Studio playtest Not run.

## 2026-12-21 — Lobby antrean per level kesulitan — Claude
- Keputusan Richky: lobby per level kesulitan (zona Easy/Normal/Hard), tanpa leader, hitung mundur 15–30 dtk sesuai jumlah pemain.
- Place Lobby baru (`game/lobby.project.json`, `tools/build_lobby.py`, QueueService, LobbyClient) + `QueueRules` murni (23 unit test). Place Game membaca difficulty dari MemoryStore (`MatchConfigLoader`) ke `GameState.Difficulty`.
- Cek otomatis: selene 0 error, rojo build kedua place OK, unit test 78/78, navigasi 43/43.
- **Status: Studio playtest Not run (L1–L8); teleport L9–L11 butuh game dipublish.** Laporan: `phase-reports/LOBBY_REPORT.md`.

## 2026-12-21 — Stabilisasi AI & capture Pak Darto — Claude
- Mengikuti pembagian peran baru dari Richky (Claude = coding/desain/isi game). Aturan resmi ada di `COLLABORATION.md` lewat PR #7.
- Branch `feat/phase-c-capture-stability` (dari `fix/phase-c-review-1-5`): gerakan lebih mulus, tangkap lepas dari FOV, state `CAPTURE` (Pak Darto menahan posisi sampai pemain dipindah), zona aman spawn sementara 8 detik, modul murni `EnemyRules` + 21 unit test, build `PasarMalamTerakhir_FaseC.rbxlx`.
- Cek otomatis: selene 0 error, rojo build OK, unit test 55/55, navigasi 43/43.
- **Status: Studio playtest Not run (C16–C20).**

## 2026-12-21 — Phase C review fixes 1–5 — GPT
- Dibuat branch terpisah `fix/phase-c-review-1-5` dari head PR #3; branch `feat/phase-c-pak-darto` dan komentar review Richky tidak diubah.
- CHASE kini memanggil `advancePath()` agar NPC terus melewati waypoint di antara repath.
- Placeholder diberi `HipHeight = 1.9` sesuai geometri kaki; rig tetap perlu diverifikasi langsung di Studio (belum mengklaim berdiri benar).
- Titik patroli dalam radius 28 stud dari spawn dikeluarkan jika masih ada titik aman; pemain di radius spawn juga tidak terdeteksi. Placeholder mulai dari titik patroli terjauh dan AI mendapat jeda deteksi awal 8 detik.
- Teleport capture mereset escape tracker melalui `MatchService:ResetEscapeTracker(player)`, sehingga perpindahan server yang sah tidak memicu peringatan anti-teleport.
- Titik patroli yang tidak makin dekat ke tujuan selama 6 detik dilewati agar NPC tidak macet permanen.
- **Cek otomatis untuk branch perbaikan: Not run. Roblox Studio: Not run.** Build `.rbxlx` belum diperbarui; perlu Rojo build sebelum playtest.
 
## 2026-12-21 — Phase C: Pak Darto — GPT
- PR #2 (Phase B) telah di-merge Richky. Fase C dikerjakan pada branch `feat/phase-c-pak-darto`.
- Ditambahkan `EnemyService`: state IDLE/PATROL/INVESTIGATE/CHASE/SEARCH/RETURN, target selection server-side, detection range + FOV + raycast line-of-sight, PathfindingService dengan repath berkala dan fallback MoveTo.
- Jika model `Workspace.Enemy.PakDarto` belum ada, service membuat rig blocky placeholder runtime. Rig custom dapat menggantikannya jika memiliki Humanoid dan HumanoidRootPart.
- Capture server-side sesuai keputusan Richky: pemain dibekukan 6 detik, dipindahkan ke `Workspace.PlayerSpawn`, lalu mendapat perlindungan 3 detik. Sekring tim tidak diubah.
- Ditambahkan `EnemyConfig.luau`; EnemyService didaftarkan di `Main.server.luau`; atribut `Captured` dan `CaptureProtected` diinisialisasi PlayerStateService.
- Dokumen AI, QA, dan `phase-reports/PHASE_C_REPORT.md` diperbarui. Checklist C1–C15 seluruhnya **Not run**.
- **Cek otomatis Phase C: Not run. Roblox Studio: Not run.** Belum ada klaim lint, parse, build, unit test, atau playtest untuk branch ini.
- Batasan yang dicatat: rig placeholder belum beranimasi; hearing/noise belum diimplementasikan; INVESTIGATE saat ini dipicu hilangnya LOS; fallback pathfinding masih dasar.

## 2026-12-21 — Phase B: perbaikan review GPT — Claude
- Temuan GPT (PR #2): anti-teleport escape bisa dilewati karena sampel yang ditolak tetap jadi baseline.
- Perbaikan: `ObjectiveRules.stepEscapeTracker`. Sampel ditolak tidak jadi baseline, selang waktu dibatasi, dan pemain wajib terlihat di pasar → `EscapeGatePassage` → `EscapeZone`. Penolakan berulang mereset progres. Map: `Objectives/EscapeGatePassage`, `Objectives/MarketBounds`.
- Tes: 9 tes baru termasuk skenario GPT (normal → teleport ditolak → tetap di zona → belum kabur). ObjectiveRules 29/29, FuseSelection 5/5. Uji mutasi: perilaku lama membuat 3 tes gagal. selene 0/0, rojo build OK.
- Rekomendasi GPT: sekring tetap stok tim; disetujui Richky 2026-12-21. Studio playtest: Not run.

## 2026-12-20 — Phase B (Objective Loop) — Claude
- Branch `feat/phase-b-objectives` (PR #2). Build: `game/builds/PasarMalamTerakhir_FaseB.rbxlx`.
- Baru: `FuseService`, `PowerPanelService`, `ObjectiveRules` + `FuseSelection`, `FuseConfig`, `PowerPanelConfig`, `AudioConfig`, client HUD dan remote feedback server→client.
- `MatchService`: Exploring → PowerRestored → Completed; gerbang terbuka setelah panel menyala; menang hanya jika semua pemain keluar lewat gerbang.
- Map: kantong pelarian berpagar + `Objectives/EscapeZone` di luar gerbang.
- Keputusan: sekring = stok tim; disetujui Richky 2026-12-21. Konsekuensi tertangkap disetujui Richky 2026-12-21.
- Cek otomatis historis Phase B: selene 0 error/0 warning; Rojo build OK; ObjectiveRules 29/29, FuseSelection 5/5; navigasi 2D 43/43. **Studio playtest: Not run.**

## 2026-12-19 — Phase A (Foundation/Greybox) — Claude
- Branch `feat/phase-a-greybox`. Greybox 300×260 stud, 510 part; marker 10 FuseSpawns, 18 PatrolPoints, 14 HidingSpots, ElectricalPanel.
- Script: `Main` loader, `MatchService`, `PlayerStateService`, `LightingSetup`, `MapValidator`, `GameConfig`.
- Cek otomatis historis: selene 0 error; Rojo build OK; simulasi navigasi 2D 43/43 titik.
- **Studio playtest: Not run.**

## 2026-12-19 — Repository bootstrap
- Dokumentasi dasar proyek dan prompt fase awal disiapkan.
- Scope milestone pertama: greybox, lima fuse, panel, escape, dan Pak Darto sebagai AI pertama.
