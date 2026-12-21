## 2026-12-21 — PR #5 follow-up decisions — GPT
- Koreksi spesifikasi berdasarkan klarifikasi Richky: lampu utama baru aktif setelah 5 sekring dipasang sekaligus di panel; tidak ada lampu per zona.
- Safe zone spawn hanya sementara setelah capture/respawn; deteksi kembali berlaku setelah safe window.
- Movement NPC patah-patah dikaitkan Richky dengan network ownership; implementasi perlu `SetNetworkOwner(nil)` pada assembly root server-owned.
- Capture sudah terpicu tetapi Pak Darto langsung RETURN; perlu state CAPTURE/HOLD yang menghentikan NPC, menghadap pemain, dan menahan posisi sampai urutan capture selesai; durasi di EnemyConfig.
- Lobby pra-ronde Solo/Multiplayer + difficulty dicatat sebagai issue #6. Host/leader authority dan handoff perlu desain sebelum kode.
- Map generator `game/tools/build_map.py` adalah sumber kebenaran: dekorasi wajib melalui generator / aset non-overwritten; dekorasi manual Studio atau JSON generated tidak durable.
- Prop non-walkable menggunakan CanCollide=false dan CanQuery=false; prop collidable masuk build_map.py --check. Navigasi wajib 43/43 dengan ghost radius 2.0; EscapeZone tidak reachable gate closed dan reachable gate open.
- Target awal sekitar 2.500 part dicatat sebagai budget sementara untuk divalidasi, bukan benchmark.
- Phase D (hiding, breath-hold/recovery, input keyboard/touch) tetap wajib sebelum final atmosphere/polish.
- Status: dokumentasi/issue diperbarui; generator, AI runtime, lobby, lighting, dan tests belum diimplementasikan.

# Development Log

## 2026-12-21 — PR #5 review clarifications and map generator constraints — GPT
- Menindaklanjuti review Claude dan klarifikasi Richky: lampu utama baru menyala setelah seluruh 5 sekring dipasang di panel; tidak ada aktivasi per sekring/zona. Alur objective Phase B tidak berubah.
- Zona aman spawn hanya sementara setelah respawn/capture. Setelah safe window habis, pemain yang masih di area spawn dapat dideteksi dan dikejar.
- Gerakan NPC patah-patah dikonfirmasi Richky terkait network ownership; implementasi perlu mengambil alih ownership root NPC dengan `SetNetworkOwner(nil)`.
- Capture sudah terpicu, tetapi Pak Darto langsung bergerak ke RETURN. Perbaikan perlu state `CAPTURE`/`HOLD`: NPC berhenti dan menghadap pemain selama urutan capture, lalu kembali patrol setelah hold selesai. Durasi hold berada di `EnemyConfig`.
- Lobby pra-ronde ditambahkan sebagai task: pilih Solo/Multiplayer dan difficulty sebelum `Exploring`; definisi otoritas host dan handoff perlu dirancang, karena Roblox public server tidak menyediakan host bawaan.
- Map generator adalah sumber kebenaran: dekorasi wajib diimplementasikan melalui `game/tools/build_map.py` atau aset terpisah yang tidak ditimpa generator. Prop non-walkable menggunakan `CanCollide=false` dan `CanQuery=false`; prop collidable wajib diuji.
- Validasi navigasi Map Polish wajib mempertahankan 43/43 titik (ghost radius 2.0), serta EscapeZone tidak tercapai saat gerbang tertutup dan tercapai saat terbuka. Target awal anggaran sekitar 2.500 part adalah batas perencanaan, belum benchmark final.
- Phase D (hiding, breath-hold/recovery dan input) dipertahankan sebagai milestone wajib sebelum final atmosphere/polish.
- **Status: dokumentasi diperbarui; implementasi dan cek otomatis belum dijalankan.**


## 2026-12-21 — Map Polish visual direction — GPT
- Richky memilih gaya visual **Abandoned**: pasar malam terbengkalai dan lapuk, tetapi identitas serta bentuk aslinya tetap mudah dikenali; bukan kehancuran ekstrem.
- Arah desain dicatat di `docs/GAMEPLAY_POLISH_SPEC.md`: tambah cluster kios/gerobak, properti pasar, signage pudar, kabel/perkakas, karat/debu/cat mengelupas; isi area tengah/kiri dan perkuat identitas zona.
- Layout, objective, spawn, fuse/panel/escape marker, jalur kejaran dan hiding spot harus dipertahankan. Map polish wajib menjaga navigasi dan performa PC/mobile.
- **Status: arah visual disetujui; perubahan map belum diimplementasikan atau diuji.**


## 2026-12-21 — Approved gameplay polish roadmap — GPT
- Richky menyetujui urutan kerja: stabilisasi AI/capture Pak Darto, visual dan animasi Pak Darto, lighting gelap + senter, lalu Difficulty System.
- Ditambahkan `docs/GAMEPLAY_POLISH_SPEC.md` sebagai spesifikasi desain. Difficulty v1: Easy (lambat/pendek/rendah), Normal (standar/default), Hard (cepat/jauh/tinggi); host memilih dan berlaku untuk ronde; semua kesulitan tetap 5 sekring dan capture 6 detik.
- Lighting: lampu utama mati saat ronde dimulai; pemain menggunakan senter saat mencari sekring; pemasangan sekring mengaktifkan rangkaian/area terkait; panel utama menyalakan pencahayaan utama. Detail rangkaian dan baterai senter belum diputuskan.
- Temuan Studio Richky: Pak Darto belum punya wajah, movement masih patah-patah, belum ada animasi capture, dan sempat melewati pemain sebelum respawn. Ini dicatat sebagai pekerjaan, bukan dianggap selesai.
- **Status: spesifikasi disetujui; implementasi dan tes fitur baru belum dimulai.**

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
