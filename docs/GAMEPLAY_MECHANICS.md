# Gameplay Mechanics

## Objective: lima sekring
- Lima sekring ditempatkan di titik eksplorasi berbeda.
- Interaksi harus memiliki prompt yang jelas dan bekerja pada keyboard serta touch.
- Server menjadi sumber kebenaran untuk status collected.
- UI menampilkan progres, misalnya 0/5 sampai 5/5.
- Panel hanya aktif ketika syarat lima sekring terpenuhi.

## Hiding
- Kandidat tempat: loker, tong/barrel, dan bawah gerobak makanan.
- Interaksi masuk/keluar harus jelas.
- Saat bersembunyi, karakter tidak boleh terlihat keluar dari geometri.
- Hiding bukan invulnerability; aturan deteksi harus konsisten dan diuji.

## Breath-holding
- Pemain dapat menahan napas saat bersembunyi untuk mengurangi kemungkinan terdeteksi.
- Durasi terbatas, lalu perlu recovery.
- UI memberi indikator sisa napas dan cooldown/recovery.
- Nilai durasi, recovery, dan pengaruh deteksi adalah parameter balancing, belum final.
- Input harus mendukung keyboard dan tombol mobile.

## Detection & chase
- Pak Darto mendeteksi pemain berdasarkan aturan yang dapat diuji: jarak, line-of-sight, dan/atau suara.
- Saat kehilangan target, masuk SEARCH; jangan langsung teleport atau mengetahui posisi pemain.
- Pemain diberi cue audio/visual untuk menduga ancaman mendekat.

## Win / lose
- Win: panel berhasil diaktifkan dan pemain mencapai escape trigger.
- Lose: kondisi tertangkap mengikuti aturan prototype yang perlu diputuskan dan dicatat.
- Semua state penting divalidasi server.

## Multiplayer
- Target akhir 2–4 pemain.
- MVP diuji solo dahulu.
- Setelah itu uji sinkronisasi fuse, panel, hiding, enemy target, dan kondisi akhir pada server dengan beberapa klien.
