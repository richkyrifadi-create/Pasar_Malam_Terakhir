# Development Log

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