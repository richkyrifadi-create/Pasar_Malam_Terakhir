# Spesifikasi Gameplay — Polish, Lighting, dan Difficulty

Status: **Disetujui untuk perencanaan oleh Richky (2026-12-21)**. Ini adalah spesifikasi desain; belum berarti fitur sudah diimplementasikan atau diuji.

## Prioritas pengembangan

1. Stabilkan AI dan capture Pak Darto berdasarkan temuan playtest Studio.
2. Tambahkan identitas visual dan animasi Pak Darto.
3. Map Polish Abandoned melalui generator, dengan validasi 43/43 navigasi.
4. Implementasikan pencahayaan gelap dan senter pemain.
5. Buat lobby pra-ronde untuk pilihan Solo/Multiplayer dan difficulty.
6. Implementasikan dan uji Difficulty System.
7. Implementasikan Phase D (hiding, breath-hold dan recovery) sebelum final atmosphere/polish.
8. Lakukan pengujian multiplayer dan perangkat.

## 1. Perbaikan AI dan capture Pak Darto

Temuan playtest Richky:
- Gerakan Pak Darto masih patah-patah.
- Pak Darto belum memiliki wajah.
- Belum ada animasi ketika menangkap.
- Dalam percobaan capture, Pak Darto sempat melewati karakter sebelum karakter respawn.

Kriteria penerimaan:
- Gerakan patroli dan pengejaran terlihat berkesinambungan dan tidak sering berhenti tanpa alasan.
- Interaksi capture terpicu secara konsisten ketika NPC mencapai jarak tangkap yang ditentukan; NPC tidak sekadar melewati pemain.
- Urutan capture memberi feedback yang jelas: Pak Darto berhenti di depan pemain, menghadap pemain, dan menahan posisi dalam state `CAPTURE`/`HOLD` selama animasi/urutan capture. Durasi hold dikonfigurasi di `EnemyConfig`. Setelah urutan selesai, pemain menyelesaikan knockout 6 detik, dipindahkan ke area awal, dan mendapat perlindungan 3 detik. Perlindungan spawn hanya berlaku sementara setelah respawn/capture; setelah safe window habis, pemain di area spawn dapat dideteksi dan dikejar kembali.
- Stok sekring tim tidak berkurang saat pemain tertangkap.
- Model final Pak Darto memiliki wajah/identitas visual dan animasi idle, berjalan, berlari, serta menangkap.
- Semua kriteria fisik dan animasi wajib diuji langsung di Roblox Studio.

## 2. Lighting dan flashlight

Visi yang disetujui:
- Saat ronde dimulai, lampu utama pasar malam dalam keadaan mati.
- Saat mencari lima sekring, pemain mengandalkan senter.
- Sekring tetap dikumpulkan sebagai stok tim dan dipasang sekaligus di panel sesuai objective loop Phase B.
- **Tidak ada aktivasi lampu per sekring atau per zona.**
- Setelah panel utama berhasil diaktifkan, pencahayaan utama pasar malam menyala dan gerbang keluar terbuka sesuai objective loop yang sudah ada.

Catatan desain yang belum diputuskan:
- Apakah senter memakai baterai atau memiliki batas penggunaan.
- Intensitas, warna, jangkauan, dan performa efek cahaya pada perangkat mobile.

Prinsip teknis:
- Status listrik dan aktivasi rangkaian divalidasi server.
- Efek senter yang bersifat lokal dapat ditangani client, tetapi tidak boleh menjadi sumber kebenaran untuk objective.
- Batasi jumlah lampu dengan shadow dan efek berat agar tetap ramah perangkat mobile.

## 3. Map Polish — arah visual Abandoned

Status: **Gaya visual Abandoned disetujui Richky (2026-12-21).**

### Arah artistik
Pasar malam terlihat sudah lama ditinggalkan setelah tragedi, tetapi bentuk dan identitas tempatnya masih mudah dikenali. Suasana dibangun melalui kerusakan karena waktu dan kurang perawatan, bukan kehancuran ekstrem akibat bencana.

### Panduan visual
- Pertahankan layout zona, batas map, objective, spawn, jalur utama, jalur alternatif, dan marker gameplay yang sudah ada kecuali Richky menyetujui perubahan.
- Tambahkan kepadatan secara terarah: kelompok kios/gerobak, meja-kursi plastik, loket, papan menu dan spanduk pudar, peti/kardus, sampah, kabel, perkakas, serta properti kecil yang masuk akal.
- Variasikan siluet dan detail tiap zona agar Entrance, Food Street, Carnival/Ferris Wheel, Cart Yard, dan Maintenance dapat dikenali.
- Gunakan material kusam, cat mengelupas, karat, debu, noda, kain robek, dan kerusakan ringan-sedang. Hindari menjadikan seluruh area reruntuhan.
- Buat area tengah dan kiri terasa lebih terisi melalui cluster dekorasi dan landmark kecil; Food Street dan area bianglala juga perlu detail tambahan.
- Sisakan ruang navigasi yang cukup untuk pemain, kejaran Pak Darto, akses objective, serta hiding spot Phase D. Jangan menutup jalur atau membuat prop dekorasi menjadi penghalang pathfinding yang tidak disengaja.
- Detail harus mendukung cerita bahwa tempat ini pernah ramai dan kini terbengkalai; hindari dekorasi acak yang tidak punya konteks.

### Batasan teknis
- Map dibangun otomatis oleh `game/tools/build_map.py`. Semua dekorasi baru wajib ditambahkan melalui generator (misalnya fungsi `build_decor()` per zona yang menulis ke `src/Workspace/Map/Decor`) atau model dekorasi terpisah di lokasi yang secara eksplisit tidak ditimpa generator. Jangan menambahkan dekorasi manual di Studio atau mengedit output JSON generator secara ad hoc.
- Prop dekoratif yang tidak perlu diinjak harus `CanCollide = false` dan `CanQuery = false` agar tidak mengganggu pathfinding dan raycast LOS Pak Darto.
- Prop dengan `CanCollide = true` wajib masuk pemeriksaan `build_map.py --check`; kriteria navigasi minimum tetap 43/43 titik tercapai (radius hantu 2.0). `EscapeZone` harus tidak tercapai saat gerbang tertutup dan tercapai saat gerbang terbuka.
- Anggaran awal sementara: target sekitar 2.500 part untuk seluruh map (map saat ini sekitar 520 part menurut review). Ini batas perencanaan, bukan hasil benchmark; sesuaikan setelah uji perangkat.
- Prioritaskan aset modular/reusable dan pengelompokan dekorasi.
- Jaga collision sederhana pada prop dekoratif yang tidak perlu diinjak.
- Batasi lampu realtime, shadow, part transparan, dan efek berat untuk menjaga performa PC/mobile.
- Jangan mengubah posisi lima FuseSpawn, ElectricalPanel, PlayerSpawn, EscapeZone, EscapeGatePassage, PatrolPoint, dan HidingSpot tanpa pemeriksaan dampak dan persetujuan.
- Map Polish harus di-review lewat screenshot top-down dan sudut pandang pemain, lalu diuji navigasi/pathfinding di Roblox Studio.

### Kriteria penerimaan
- Tidak ada area utama yang terasa kosong tanpa alasan desain.
- Setiap zona memiliki identitas visual yang jelas.
- Jalur objective dan rute pengejaran tetap terbaca dan dapat dilalui.
- Dekorasi tidak menutupi fuse, panel, exit, atau marker gameplay.
- Visual tetap terbaca dalam kondisi gelap dengan senter sebagai sumber cahaya utama.

## 4. Lobby dan Difficulty System v1

### Lobby / tahap pra-ronde
- Tambahkan tahap lobby sebelum match dimulai.
- Pemain memilih mode **Solo** atau **Multiplayer/Co-op**, serta tingkat kesulitan.
- Pemilihan difficulty dilakukan sebelum fase `Exploring`; match baru dimulai setelah konfigurasi ronde dikunci.
- Definisi host untuk server publik/private, aturan siapa yang berhak mengubah pilihan, dan handoff ketika host keluar perlu dirancang dalam implementasi lobby. Jangan menganggap Roblox menyediakan host bawaan.



Pemilihan kesulitan dilakukan sebelum ronde dimulai. Host memilih satu kesulitan dan pilihan berlaku untuk seluruh pemain dalam ronde.

| Parameter | Easy — Penjelajah | Normal — Penyintas | Hard — Malam Terakhir |
|---|---|---|---|
| Kecepatan Pak Darto | Lambat | Standar | Cepat |
| Jarak deteksi | Pendek | Standar | Jauh |
| Agresivitas pencarian | Rendah | Standar | Tinggi |
| Jumlah sekring | 5 | 5 | 5 |
| Durasi tertangkap | 6 detik | 6 detik | 6 detik |

Aturan:
- **Normal** adalah default.
- Jumlah sekring tetap lima pada semua kesulitan.
- Durasi capture tetap enam detik pada v1; perlindungan respawn tetap tiga detik.
- Parameter AI ditaruh di konfigurasi dan tidak di-hardcode di state machine.
- Nilai numerik final untuk speed, detection range, dan search aggression harus dituning melalui playtest; tabel ini menetapkan arah relatif, bukan angka final.
- Mode Solo dan Co-op menggunakan pilihan difficulty yang sama; host menjadi penentu konfigurasi ronde.

### Definisi generator Map Polish
Semua dekorasi dibuat melalui `game/tools/build_map.py` (fungsi `build_decor()` per zona) atau aset/model di lokasi terpisah yang tidak ditimpa generator. Jangan edit dekorasi manual di Studio atau output JSON secara ad hoc.

### Kriteria navigasi dan performa
- Wajib lulus 43/43 titik tercapai dengan ghost radius 2.0.
- EscapeZone tidak boleh tercapai saat gate tertutup dan harus tercapai saat gate terbuka.
- Prop dekoratif yang tidak perlu diinjak wajib `CanCollide=false` dan `CanQuery=false`.
- Prop dengan `CanCollide=true` harus ikut pemeriksaan navigasi.
- Target anggaran awal sekitar 2.500 part untuk seluruh map; angka ini target perencanaan yang harus divalidasi dengan uji perangkat, bukan benchmark final.

## 5. Urutan pengembangan dan batasan

- Jangan menandai fitur sebagai selesai hanya karena dokumen desain disetujui.
- Jangan mengubah perilaku objective lima sekring atau syarat escape tanpa persetujuan Richky.
- Stabilitas AI/capture menjadi prioritas sebelum Map Polish lanjutan, lighting, lobby, dan difficulty.
- Pertahankan Phase D (hiding, breath-hold, recovery, input keyboard/touch) sebagai milestone wajib; jangan menghilangkannya dari roadmap.
- Lakukan cek otomatis terpisah dari playtest Studio. Hanya hasil playtest Richky yang dapat dicatat sebagai Pass untuk perilaku runtime di Studio.
