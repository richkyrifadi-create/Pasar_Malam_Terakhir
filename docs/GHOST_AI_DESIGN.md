# Ghost AI Design

## Pak Darto — AI prototype

### State machine
- **IDLE:** diam / jeda singkat sebelum bergerak.
- **PATROL:** mengikuti waypoint patrol.
- **INVESTIGATE:** menuju lokasi suara atau gangguan yang valid.
- **CHASE:** mengejar target yang terdeteksi.
- **SEARCH:** memeriksa area terakhir target terlihat setelah kehilangan target.
- **RETURN:** kembali ke rute patrol setelah pencarian selesai.

### Transisi utama
- PATROL → INVESTIGATE: menerima stimulus valid.
- INVESTIGATE → CHASE: target terlihat dan lolos validasi deteksi.
- CHASE → SEARCH: line-of-sight hilang atau target tidak lagi valid.
- SEARCH → CHASE: target ditemukan kembali.
- SEARCH → RETURN: timer pencarian habis.
- RETURN → PATROL: mencapai waypoint/rute patrol.

### Perilaku dan fairness
- Tidak boleh mengetahui posisi pemain melalui wall.
- Gunakan line-of-sight raycast dan jarak deteksi.
- Tambahkan jeda/telegraph sebelum chase bila sesuai desain.
- Pathfinding memiliki fallback jika path gagal atau waypoint terhalang.
- Hindari menghitung path setiap frame; gunakan interval dan event yang wajar.
- Target selection dan state otoritatif dijalankan server.

### Parameter yang perlu dituning
DetectionRange, HearingRange, PatrolSpeed, ChaseSpeed, SearchDuration, RepathInterval, FieldOfView, dan InvestigateTimeout. Nilai final ditentukan lewat playtest, bukan diasumsikan sebagai keputusan desain.

## Laras
Konsep lanjutan: pengintai/observer. Detail sensing, counterplay, dan state machine belum diputuskan.

## Penumpang Kabin 7
Konsep lanjutan: ancaman terhadap pemain yang terpisah dari kelompok. Definisikan jarak separation, grace period, counterplay, dan dampak co-op sebelum implementasi.

## QA AI
- Tidak melihat pemain melalui dinding.
- Tidak macet permanen pada path gagal.
- SEARCH memeriksa area terakhir yang masuk akal.
- Target yang bersembunyi diperlakukan sesuai aturan hiding.
- Performa stabil dengan beberapa pemain.
