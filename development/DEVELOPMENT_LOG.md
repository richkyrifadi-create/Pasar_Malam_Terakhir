# Development Log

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
