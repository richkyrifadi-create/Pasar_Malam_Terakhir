# Game Design Document — Pasar Malam Terakhir

## 1. High concept
Horror-survival exploration di pasar malam Indonesia yang terbengkalai. Pemain menjelajah area, mengumpulkan lima sekring, mengaktifkan panel listrik, dan mencari jalan keluar sebelum subuh.

## 2. Target pengalaman
- Tegang dan mencekam, bukan mengandalkan jumpscare.
- Lingkungan terasa seperti pasar malam lokal: wahana, kios makanan, permainan, lampu, pengeras suara, dan area servis.
- Pemain selalu punya informasi audio/visual yang cukup untuk mengambil keputusan.
- Solo tetap dapat diselesaikan; co-op 2–4 pemain memberi peluang koordinasi sekaligus risiko saat berpencar.

## 3. Target platform dan rating
- Roblox; PC, mobile, dan tablet.
- Target konten Mild dengan horor bergaya dan darah non-realistis atau tanpa gore.
- UI dan kontrol harus terbaca di layar sentuh.

## 4. Core loop
1. Masuk dan orientasi di area pasar malam.
2. Menjelajah untuk menemukan petunjuk dan lima sekring.
3. Menghindari atau memutus line-of-sight dari ancaman.
4. Bersembunyi dan mengelola napas ketika diperlukan.
5. Membawa sekring ke panel dan memulihkan listrik.
6. Membuka jalur keluar dan mencapai escape trigger.
7. Hasil permainan / restart.

## 5. MVP / first playable
- Greybox map yang bisa dinavigasi.
- Lima collectible fuse dengan status koleksi yang konsisten.
- Satu panel listrik dengan validasi lima sekring.
- Pak Darto sebagai satu-satunya enemy aktif untuk milestone pertama.
- AI minimum: patrol, investigate, chase, search, return.
- Hiding spot dan breath-hold versi dasar.
- Kondisi menang/kalah dan UI minimal.
- Uji solo lebih dahulu; co-op setelah server/client flow stabil.

## 6. Di luar scope MVP
- Laras dan Penumpang Kabin 7 sebagai AI aktif.
- Cutscene panjang, voice acting penuh, monetisasi, inventory kompleks.
- Map final dengan aset detail.
- Sistem progression/meta-game.

## 7. Prinsip desain
- Fairness: hindari serangan tanpa telegraph.
- Readability: pemain memahami alasan musuh menemukan mereka.
- Performance: batasi partikel, lampu dinamis, dan path recalculation.
- Accessibility: subtitle/petunjuk audio visual dan tombol mobile.
- Replication: server memvalidasi collectible, panel, damage/caught, dan status match.

## 8. Pertanyaan yang belum diputuskan
- Durasi target satu run.
- Apakah sekring dapat dibawa satu per pemain atau disimpan global.
- Konsekuensi tertangkap: respawn terbatas, rescue, atau game over.
- Detail ending dan variasi kesulitan.
Semua keputusan baru harus dicatat di development log.