# Testing & QA Plan

## Aturan
Pisahkan status **Not run**, **Pass**, **Fail**, dan **Blocked**. Jangan tandai Pass tanpa menjalankan test. Catat perangkat, jumlah pemain, build/commit, langkah reproduksi, dan bukti.

## Objective tests
- Fuse dapat diambil satu kali.
- Fuse counter bertambah tepat satu.
- Dua pemain mengambil fuse sama pada waktu bersamaan.
- Pemain jauh/tidak valid tidak dapat mengambil fuse.
- Panel menolak aktivasi sebelum 5/5.
- Panel menerima aktivasi pada 5/5.
- Exit terkunci sebelum panel aktif dan terbuka sesudahnya.

## AI tests
- Patrol melewati waypoint.
- Stimulus valid memicu INVESTIGATE.
- Line-of-sight valid memicu CHASE.
- Dinding menghalangi line-of-sight.
- Kehilangan target memicu SEARCH.
- SEARCH berakhir ke RETURN.
- Path gagal tidak membuat AI macet.
- AI tetap responsif dengan beberapa pemain.

## Survival tests
- Pemain dapat masuk/keluar hiding spot.
- Jarak interaksi divalidasi.
- Breath-hold habis sesuai timer.
- Recovery bekerja.
- Deteksi saat hiding sesuai aturan.
- Disconnect saat hiding tidak meninggalkan state rusak.

## Platform & multiplayer
- Keyboard/mouse.
- Touch controls.
- Ukuran layar berbeda.
- Solo.
- 2 pemain dan kemudian 4 pemain.
- Sinkronisasi fuse, panel, enemy target, dan win/lose.

## Current test status
| Build | Test | Status | Catatan |
|---|---|---|---|
| Phase A (`feat/phase-a-greybox`) | Checklist 1–11 di `phase-reports/PHASE_A_REPORT.md` | Not run | Cek otomatis lolos: parse Luau, build Rojo, simulasi navigasi 2D 43/43. |
| Phase B (`feat/phase-b-objectives`) | Checklist B1–B18 + tes exploit di `phase-reports/PHASE_B_REPORT.md` | Not run | Cek otomatis lolos: selene 0/0, build Rojo, unit test 34/34 (`game/tests`), navigasi 2D + EscapeZone hanya tercapai saat gerbang terbuka. |