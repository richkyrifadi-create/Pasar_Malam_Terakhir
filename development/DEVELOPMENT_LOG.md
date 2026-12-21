# Development Log

## 2026-12-21 — Phase B: perbaikan review GPT — Claude
- Temuan GPT (PR #2): anti-teleport escape bisa dilewati karena sampel yang ditolak tetap jadi baseline.
- Perbaikan: `ObjectiveRules.stepEscapeTracker`. Sampel ditolak tidak jadi baseline, selang waktu dibatasi, dan pemain wajib terlihat di pasar → `EscapeGatePassage` → `EscapeZone`. Penolakan berulang mereset progres. Map: `Objectives/EscapeGatePassage`, `Objectives/MarketBounds`.
- Tes: 9 tes baru termasuk skenario GPT (normal → teleport ditolak → tetap di zona → belum kabur). ObjectiveRules 29/29, FuseSelection 5/5. Uji mutasi: perilaku lama membuat 3 tes gagal. selene 0/0, rojo build OK.
- Rekomendasi GPT: sekring tetap stok tim (menunggu konfirmasi Richky). Studio playtest: Not run.

## 2026-12-20 — Phase B (Objective Loop) — Claude
- Branch `feat/phase-b-objectives` (PR #2). Build: `game/builds/PasarMalamTerakhir_FaseB.rbxlx`.
- Baru: `FuseService`, `PowerPanelService`, `ObjectiveRules` + `FuseSelection` (logika murni), `FuseConfig`, `PowerPanelConfig`, `AudioConfig`, client `ClientMain` + `HUDController` + `FeedbackController`, remote `ObjectiveFeedback` (server→client saja).
- `MatchService`: fase Exploring → PowerRestored → Completed, gerbang turun setelah panel menyala, escape trigger dicek server, menang hanya jika semua pemain keluar lewat gerbang (keputusan Richky 2026-12-20).
- Map: kantong pelarian berpagar + `Objectives/EscapeZone` di luar gerbang.
- Keputusan sementara (perlu konfirmasi): sekring = stok tim, bukan dibawa per pemain.
- Cek otomatis: selene `src` 0 error/0 warning; rojo build OK; unit test 25/25 lulus; navigasi 2D 43/43 + EscapeZone hanya tercapai saat gerbang terbuka.
- **Studio playtest: Not run** (Fase A juga masih Not run). Checklist B1–B17 di `development/phase-reports/PHASE_B_REPORT.md`.
- Next: review GPT → keputusan Richky → Fase C (Pak Darto). Perlu keputusan: konsekuensi tertangkap.

## 2026-12-19 — Phase A (Foundation/Greybox) — Claude
- Branch `feat/phase-a-greybox`. Source Rojo di `game/`; build place: `game/builds/PasarMalamTerakhir_FaseA.rbxlx`.
- Greybox 300×260 stud, 510 part: gerbang+loket, Jalan Kuliner, area karnaval (komidi putar, Tong Setan, panggung), bianglala (Kabin 7), gedung teknisi + panel, gudang gerobak, 22 tiang lampu.
- Marker: 10 FuseSpawns (2 per zona × 5 zona), 18 PatrolPoints, 14 HidingSpots (4 loker, 5 tong, 5 gerobak), ElectricalPanel (5 slot).
- Script: `Main` loader, `MatchService`, `PlayerStateService`, `LightingSetup`, `MapValidator`, `GameConfig`.
- Cek otomatis: selene 0 error; Rojo 7.8.1 build OK; simulasi navigasi 2D 43/43 titik tercapai (pemain r=1.5, Pak Darto r=2.0).
- **Studio playtest: Not run.** Menunggu Richky menjalankan checklist di `development/phase-reports/PHASE_A_REPORT.md`.
- Keputusan: gerbang masuk = jalur keluar (terkunci, tag `MainGate`); konsekuensi tertangkap masih belum diputuskan.
- Next: approval Fase A → Fase B (FuseService, PowerPanelService, HUD progres).

## 2026-12-19 — Repository bootstrap
- Repository GitHub dibuat dan akses integrasi berhasil dikonfigurasi untuk repository terpilih.
- Dokumentasi dasar proyek dan prompt pengembangan disiapkan.
- Scope milestone pertama ditegaskan: greybox, lima fuse, panel, escape, dan Pak Darto sebagai AI pertama.
- Belum ada script/map Roblox Studio yang diverifikasi berjalan.
- Next: mulai Phase 01 greybox, dokumentasikan hierarchy Explorer dan hasil playtest.