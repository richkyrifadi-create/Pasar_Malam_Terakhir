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

## AI tests — Phase C
- Pak Darto muncul sebagai rig dan memiliki Humanoid + HumanoidRootPart.
- Patrol melewati waypoint.
- Pemain dalam FOV/range dan LOS memicu CHASE.
- Dinding menghalangi LOS.
- Kehilangan LOS memicu INVESTIGATE lalu SEARCH.
- SEARCH berakhir ke RETURN; target terlihat lagi memicu CHASE.
- Path gagal dicoba ulang dan AI tidak macet permanen.
- Capture membekukan pemain selama 6 detik.
- Pemain dipindahkan ke PlayerSpawn setelah knockout.
- Perlindungan 3 detik mencegah deteksi/tangkapan ulang.
- Stok sekring tim tidak berkurang saat capture.
- AI tetap responsif dengan beberapa pemain.
- Catat kasus rig jatuh, tersangkut, atau menembus geometri.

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
| Phase A | Checklist 1–11 di `phase-reports/PHASE_A_REPORT.md` | Not run | Cek otomatis historis: parse Luau, build Rojo, navigasi 2D 43/43. |
| Phase B | Checklist B1–B18 + tes exploit di `phase-reports/PHASE_B_REPORT.md` | Not run | Cek otomatis historis: selene 0/0, build Rojo, unit test 34/34, navigasi 2D. |
| Phase C | Checklist C1–C15 di `phase-reports/PHASE_C_REPORT.md` | Not run | Implementasi AI ada di branch `feat/phase-c-pak-darto`; belum dijalankan di Roblox Studio. |
