# Phase C Report — Pak Darto AI

**Implementasi awal:** `feat/phase-c-pak-darto`  
**Perbaikan review 1–5:** `fix/phase-c-review-1-5` (PR terpisah, belum digabung ke PR #3).  
**Status:** Perbaikan kode diajukan; menunggu cek otomatis dan review ulang.  
**Roblox Studio:** **Not run**.

## Implementasi
- `EnemyService`: AI server-side dengan state IDLE, PATROL, INVESTIGATE, CHASE, SEARCH, RETURN.
- Rig blocky placeholder dibuat runtime di `Workspace.Enemy` jika model `PakDarto` belum tersedia. Rig final boleh mengganti placeholder, wajib memiliki `Humanoid` dan `HumanoidRootPart`.
- Patrol memakai seluruh marker bertag `PatrolPoint`, diurutkan berdasarkan nama.
- Sensing: detection range, FOV, raycast line-of-sight, target terdekat yang terlihat.
- Pathfinding: PathfindingService, waypoint traversal, repath interval, dan fallback MoveTo saat path gagal.
- Capture server-side: knockout 6 detik → teleport ke `Workspace.PlayerSpawn` → protection 3 detik. Stok sekring tim tidak disentuh.
- `EnemyConfig` menyimpan angka tuning.
- `Main.server.luau` mendaftarkan EnemyService setelah MatchService dan service objektif.
- PlayerStateService menginisialisasi atribut Captured dan CaptureProtected.

## Keputusan desain yang diterapkan
- Konsekuensi tertangkap sesuai persetujuan Richky 2026-12-21.
- Pemain yang sedang knockout, protected, atau sudah escaped tidak dipilih sebagai target.
- Fase ini belum mengimplementasikan hearing/noise; INVESTIGATE dipicu saat LOS hilang.
- Animasi dan audio telegraph belum termasuk prototipe ini.

## Checklist playtest Richky
Semua status awal **Not run**:
- [ ] C1 — Server memunculkan Pak Darto dengan rig yang berdiri di area patrol.
- [ ] C2 — Pak Darto berpatroli melewati waypoint tanpa jatuh/terjebak.
- [ ] C3 — Pemain di depan dalam jarak deteksi memicu CHASE.
- [ ] C4 — Pemain di belakang di luar FOV tidak langsung terdeteksi.
- [ ] C5 — Dinding menghalangi line-of-sight.
- [ ] C6 — Setelah LOS hilang, Pak Darto menuju posisi terakhir (INVESTIGATE).
- [ ] C7 — SEARCH berakhir ke RETURN.
- [ ] C8 — Pemain terlihat lagi saat SEARCH memicu CHASE.
- [ ] C9 — Pak Darto dapat mengejar mengitari penghalang.
- [ ] C10 — Path gagal tidak membuat AI berhenti permanen.
- [ ] C11 — Jarak dekat memicu knockout dan pemain tidak bisa bergerak selama 6 detik.
- [ ] C12 — Setelah 6 detik, pemain kembali ke SpawnLocation awal.
- [ ] C13 — Perlindungan 3 detik mencegah deteksi/tangkapan ulang.
- [ ] C14 — Stok sekring tim tetap sama setelah tertangkap.
- [ ] C15 — Tes multiplayer 2–4 pemain: AI memilih target terdekat yang terlihat dan tidak mengunci pemain protected.

## Perbaikan review 1–5 pada branch terpisah
- CHASE melanjutkan waypoint setiap tick, tidak hanya ketika repath.
- Placeholder memakai `HipHeight = 1.9`; konfigurasi rig masih harus dibuktikan di Studio (C1/C2).
- Patrol point di radius 28 stud dari spawn dikeluarkan bila tersedia titik lain; pemain dalam radius spawn tidak dideteksi; placeholder mulai dari patrol point terjauh; deteksi ditunda 8 detik setelah AI mulai.
- Capture teleport mereset baseline escape tracker melalui MatchService.
- Patrol point yang tidak makin dekat ke tujuan selama 6 detik dilewati.
- Build `.rbxlx` belum dibuat ulang dari source terbaru. Jangan playtest file build lama; jalankan Rojo build terlebih dahulu.

## Batasan / risiko yang perlu diperhatikan
- Rig runtime adalah placeholder blocky, belum rig animasi R6/R15 final.
- Fallback MoveTo adalah fallback sederhana; pathfinding dan geometri map perlu diuji langsung.
- Sistem hearing/noise, hiding, animasi, dan telegraph audio/visual belum dibuat.
- Belum ada hasil parse/lint/build/test baru yang dijalankan untuk branch perbaikan ini. Jangan menganggap cek Phase B atau review statis sebagai bukti tes branch terbaru.
