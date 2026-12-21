# Spesifikasi Gameplay — Polish, Lighting, dan Difficulty

Status: **Disetujui untuk perencanaan oleh Richky (2026-12-21)**. Ini adalah spesifikasi desain; belum berarti fitur sudah diimplementasikan atau diuji.

## Prioritas pengembangan

1. Stabilkan AI dan capture Pak Darto berdasarkan temuan playtest Studio.
2. Tambahkan identitas visual dan animasi Pak Darto.
3. Implementasikan pencahayaan gelap dan senter pemain.
4. Implementasikan pilihan tingkat kesulitan.
5. Lakukan pengujian multiplayer dan perangkat.

## 1. Perbaikan AI dan capture Pak Darto

Temuan playtest Richky:
- Gerakan Pak Darto masih patah-patah.
- Pak Darto belum memiliki wajah.
- Belum ada animasi ketika menangkap.
- Dalam percobaan capture, Pak Darto sempat melewati karakter sebelum karakter respawn.

Kriteria penerimaan:
- Gerakan patroli dan pengejaran terlihat berkesinambungan dan tidak sering berhenti tanpa alasan.
- Interaksi capture terpicu secara konsisten ketika NPC mencapai jarak tangkap yang ditentukan; NPC tidak sekadar melewati pemain.
- Urutan capture memberi feedback yang jelas, lalu pemain tidak dapat bergerak selama 6 detik, dipindahkan ke area awal, dan mendapat perlindungan 3 detik.
- Stok sekring tim tidak berkurang saat pemain tertangkap.
- Model final Pak Darto memiliki wajah/identitas visual dan animasi idle, berjalan, berlari, serta menangkap.
- Semua kriteria fisik dan animasi wajib diuji langsung di Roblox Studio.

## 2. Lighting dan flashlight

Visi yang disetujui:
- Saat ronde dimulai, lampu utama pasar malam dalam keadaan mati.
- Saat mencari lima sekring, pemain mengandalkan senter.
- Pemasangan sekring mengaktifkan pencahayaan yang terhubung dengan rangkaian/area tersebut.
- Setelah panel utama berhasil diaktifkan, pencahayaan utama pasar malam menyala dan gerbang keluar terbuka sesuai objective loop yang sudah ada.

Catatan desain yang belum diputuskan:
- Pembagian rangkaian listrik dan lampu per zona.
- Apakah senter memakai baterai atau memiliki batas penggunaan.
- Intensitas, warna, jangkauan, dan performa efek cahaya pada perangkat mobile.

Prinsip teknis:
- Status listrik dan aktivasi rangkaian divalidasi server.
- Efek senter yang bersifat lokal dapat ditangani client, tetapi tidak boleh menjadi sumber kebenaran untuk objective.
- Batasi jumlah lampu dengan shadow dan efek berat agar tetap ramah perangkat mobile.

## 3. Difficulty System v1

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

## 4. Batasan dan urutan

- Jangan menandai fitur sebagai selesai hanya karena dokumen desain disetujui.
- Jangan mengubah perilaku objective lima sekring atau syarat escape tanpa persetujuan Richky.
- Stabilitas AI/capture menjadi prioritas sebelum lighting dan difficulty.
- Lakukan cek otomatis terpisah dari playtest Studio. Hanya hasil playtest Richky yang dapat dicatat sebagai Pass untuk perilaku runtime di Studio.
