# Development Log

## 2026-12-21 — Phase C: Pak Darto — GPT
- PR #2 (Phase B) telah di-merge oleh Richky. Fase C dimulai pada branch `feat/phase-c-pak-darto`; tidak ada PR terbuka saat mulai.
- Klaim pekerjaan Fase C: prototipe NPC Pak Darto, state machine, sensing line-of-sight, pathfinding dengan repath/fallback, serta capture/respawn server-side sesuai keputusan Richky (knockout 6 detik, kembali ke spawn awal, perlindungan 3 detik, stok sekring tim tidak hilang).
- Implementasi dan hasil cek otomatis akan dicatat setelah selesai. Roblox Studio playtest tetap harus dilakukan Richky; AI tidak mengklaim tes Studio.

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
- Keputusan: sekring = stok tim, bukan dibawa per pemain; disetujui Richky 2026-12-21.
- Konsekuensi tertangkap: knockout 6 detik, kembali ke area awal, perlindungan 3 detik, stok sekring tim aman; disetujui Richky 2026-12-21.
- Cek otomatis Phase B: selene 0 error/0 warning; rojo build OK; ObjectiveRules 29/29, FuseSelection 5/5; navigasi 2D 43/43. **Studio playtest: Not run.**

## 2026-12-19 — Phase A (Foundation/Greybox) — Claude
- Branch `feat/phase-a-greybox`. Greybox 300×260 stud, 510 part; marker 10 FuseSpawns, 18 PatrolPoints, 14 HidingSpots, ElectricalPanel.
- Script: `Main` loader, `MatchService`, `PlayerStateService`, `LightingSetup`, `MapValidator`, `GameConfig`.
- Cek otomatis: selene 0 error; Rojo build OK; simulasi navigasi 2D 43/43 titik.
- **Studio playtest: Not run.**

## 2026-12-19 — Repository bootstrap
- Dokumentasi dasar proyek dan prompt pengembangan disiapkan.
- Scope milestone pertama: greybox, lima fuse, panel, escape, dan Pak Darto sebagai AI pertama.
