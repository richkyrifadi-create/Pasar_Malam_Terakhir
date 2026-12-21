# Ghost AI Design

## Pak Darto — prototipe Fase C

### State machine yang diimplementasikan
- **IDLE:** jeda awal singkat.
- **PATROL:** mengikuti marker `PatrolPoint` secara berurutan.
- **INVESTIGATE:** mendatangi posisi terakhir pemain terlihat setelah line-of-sight terputus.
- **CHASE:** mengejar pemain yang lolos validasi jarak, field-of-view, dan raycast line-of-sight.
- **SEARCH:** memeriksa posisi terakhir yang diketahui selama `SearchDuration`.
- **RETURN:** kembali ke waypoint patrol setelah pencarian berakhir atau target tertangkap.
- **CAPTURE:** setelah menangkap, Pak Darto berhenti, menghadap pemain, dan diam sampai pemain dipindah ke spawn (maks. `CaptureHoldMaxDuration`). Tidak mencari target lain selama state ini.

### Transisi
- IDLE → PATROL: jeda awal selesai.
- PATROL → CHASE: pemain terlihat dan lolos validasi deteksi.
- CHASE → INVESTIGATE: line-of-sight hilang; posisi terakhir disimpan.
- INVESTIGATE → SEARCH: Pak Darto mencapai posisi terakhir atau timeout.
- INVESTIGATE/SEARCH → CHASE: pemain terlihat kembali.
- SEARCH → RETURN: timer pencarian habis.
- RETURN → PATROL: mencapai waypoint patrol.
- (state bergerak apa pun) → CAPTURE: pemain dalam `CaptureRange` + LOS, tanpa syarat FOV.
- CAPTURE → RETURN: pemain sudah dipindah ke spawn, keluar server, atau batas waktu pengaman habis.

### Sensing dan fairness
- Server memilih target terdekat yang terlihat.
- Deteksi memakai jarak, FOV, dan raycast; dinding yang terdeteksi raycast menghalangi deteksi.
- Pemain mati, sudah kabur, sedang knockout, atau masih mendapat perlindungan respawn tidak dipilih.
- Zona aman spawn bersifat **sementara**: pemain hanya aman selama `SpawnSafeDuration` (8 dtk) setelah spawn/capture dan selama masih dalam `SpawnSafeRadius` (28 stud). Keputusan Richky 2026-12-21.
- **Stimulus suara belum diimplementasikan.** INVESTIGATE pada prototipe ini dipicu oleh hilangnya line-of-sight, bukan sistem hearing/noise.
- Belum ada animasi, telegraph visual/audio, atau sistem hiding; integrasi hiding masuk Fase D.

### Pathfinding
- Path dihitung ulang berdasarkan `RepathInterval`, bukan setiap frame.
- Waypoint dijalankan berurutan; waypoint jump memicu Humanoid.Jump.
- Jika kalkulasi path gagal, Humanoid:MoveTo mencoba tujuan terakhir dan pathfinding dicoba ulang pada interval berikutnya. Ini fallback dasar, belum jaminan anti-stuck untuk semua geometri.
- Rig blocky placeholder dibuat runtime jika `Workspace.Enemy.PakDarto` belum tersedia. Model final dapat menggantinya, tetapi wajib memiliki `Humanoid` dan `HumanoidRootPart`.

### Konsekuensi tertangkap — keputusan Richky 2026-12-21
1. Pemain dibekukan/knockout selama 6 detik.
2. Setelah itu karakter dipindahkan ke `Workspace.PlayerSpawn`.
3. Perlindungan dari deteksi dan tangkapan selama 3 detik.
4. Stok sekring tim tidak diubah atau dikurangi.

Semua keputusan capture dijalankan server. Durasi dan speed AI dapat dituning setelah playtest.

### Parameter tuning
Lihat `EnemyConfig.luau`: DetectionRange, FieldOfView, CaptureRange, PatrolSpeed, ChaseSpeed, SearchDuration, InvestigateTimeout, RepathInterval, CaptureDuration, dan CaptureProtectionDuration.

## Laras
Konsep lanjutan: pengintai/observer. Detail sensing, counterplay, dan state machine belum diputuskan.

## Penumpang Kabin 7
Konsep lanjutan: ancaman terhadap pemain yang terpisah dari kelompok. Definisikan jarak separation, grace period, counterplay, dan dampak co-op sebelum implementasi.

## QA AI
- Dinding menghalangi line-of-sight.
- Tidak memilih pemain yang knockout atau sedang protected.
- Tidak macet permanen pada path gagal.
- SEARCH memeriksa area terakhir yang masuk akal.
- Capture memulihkan karakter setelah 6 detik dan memberi immunity 3 detik.
- Stok sekring tim tidak hilang saat capture.
- Performa stabil dengan beberapa pemain.
