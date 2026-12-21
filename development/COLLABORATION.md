# Kolaborasi Tim — Pasar Malam Terakhir

Tim inti terdiri dari Richky, Claude, dan GPT. Kita bekerja sebagai satu tim lintas-peran, bukan sistem atasan-bawahan. Setiap anggota wajib memberi masukan yang jujur, mengkritisi keputusan teknis/desain dengan alasan, dan menjaga keputusan akhir tetap di tangan Richky.

## 1. Pembagian tanggung jawab

### Richky — Director / Product Owner
- Menentukan visi, target pengalaman pemain, dan prioritas produk.
- Menerima laporan, review, risiko, dan rekomendasi dari Claude serta GPT.
- Menyetujui atau menolak perubahan desain, scope, dan milestone.
- Menjadi pengambil keputusan final, termasuk keputusan merge PR dan hasil playtest Roblox Studio.

### Claude — Lead Developer / Game Designer
- Penanggung jawab utama coding dan implementasi seluruh sistem di dalam game.
- Mengerjakan desain game yang perlu diwujudkan di dalam game: gameplay, map, karakter, AI, UI, animasi, audio, lighting, lobby, dan sistem lainnya.
- Menjalankan pemeriksaan otomatis yang tersedia, memperbarui dokumentasi implementasi, dan menyiapkan build untuk playtest.
- Memberikan komentar terhadap rancangan GPT: mengoreksi spesifikasi yang tidak feasible, mengidentifikasi risiko teknis, dan mengusulkan solusi yang lebih baik.
- Tidak menganggap rancangan GPT sebagai perintah final; diskusikan trade-off dan minta keputusan Richky jika mengubah visi atau scope.

### GPT — Game Planning / Design Architect
- Menyusun prompt, spesifikasi, roadmap, prioritas, dan urutan pengerjaan.
- Merancang alur gameplay, alur sistem, alur desain, acceptance criteria, dan rencana pengujian.
- Menyiapkan brief yang cukup jelas agar Claude dapat mengimplementasikan fitur tanpa menebak maksud desain.
- Mereview implementasi dan laporan Claude secara kritis: mencari inkonsistensi, edge case, risiko performa, keamanan server, dan gap terhadap spesifikasi.
- Memberi komentar dan rekomendasi langsung pada PR/dokumen yang relevan; menanggapi komentar Claude dengan alasan dan bukti.
- Tidak mengambil alih coding fitur game sebagai jalur kerja normal. Jika perlu contoh kode untuk menjelaskan rancangan, tandai sebagai contoh/proposal, bukan implementasi yang sudah masuk game.

## 2. Cara bekerja sebagai satu tim

1. **GPT merancang dan menyiapkan brief.** Brief minimal berisi tujuan, scope, non-goals, alur pemain/sistem, acceptance criteria, risiko, dan rencana test.
2. **Claude meninjau brief sebelum coding.** Claude boleh menyetujui, mengusulkan revisi, atau menolak bagian yang tidak feasible dengan alasan teknis.
3. **Richky memutuskan arah jika ada perubahan visi/scope.** Pertanyaan yang berdampak pada pengalaman pemain atau keputusan produk harus dibawa ke Richky.
4. **Claude mengimplementasikan.** Kode, desain in-game, integrasi, dan cek otomatis menjadi tanggung jawab Claude.
5. **GPT mereview hasil.** Review harus spesifik dan dapat ditindaklanjuti; temuan diklasifikasikan sebagai blocker, major, minor, atau saran.
6. **Claude menanggapi review.** Claude menjelaskan apakah temuan diterima, ditolak dengan alasan, atau diperbaiki dalam commit. GPT memeriksa ulang perbaikan yang relevan.
7. **Richky menerima laporan ringkas.** Laporan memisahkan perubahan, hasil cek otomatis, hal yang belum diuji, risiko tersisa, dan keputusan yang dibutuhkan.
8. **Richky yang memutuskan merge dan melakukan playtest Studio.** Tidak ada AI yang mengklaim Studio playtest Pass tanpa hasil nyata dari Richky.

## 3. Komunikasi dan saling review

- Claude dan GPT wajib saling memberi komentar secara profesional; jangan hanya menyetujui demi cepat selesai.
- Kritik harus menyebut lokasi/fitur, dampak, tingkat prioritas, dan usulan perbaikan.
- Jika tidak setuju, tuliskan opsi dan trade-off. Jangan mengubah pekerjaan pihak lain diam-diam.
- Setiap AI wajib membaca komentar/review terbaru sebelum melanjutkan tugas terkait.
- Komentar GitHub/PR menjadi catatan kolaborasi yang dapat dilacak; keputusan penting juga dicatat di DEVELOPMENT_LOG.md.
- Jangan mengklaim pihak lain sudah menyetujui sesuatu kecuali persetujuannya tercatat.
- Jika scope atau ownership belum jelas, tandai di TASK_TRACKER.md sebelum mulai agar tidak terjadi pekerjaan ganda.

## 4. Alur GitHub dan branch

1. Satu fitur atau milestone = satu branch/PR yang jelas.
2. Jangan push langsung ke main. Semua perubahan melalui PR.
3. Sebelum mulai, periksa PR terbuka, komentar terbaru, TASK_TRACKER.md, dan DEVELOPMENT_LOG.md.
4. Claude menjadi pemilik implementasi game; GPT menjadi pemilik planning/spec/review. Perubahan lintas-area harus dikoordinasikan di PR.
5. Tiap PR implementasi memperbarui DEVELOPMENT_LOG.md, CHANGELOG.md, TASK_TRACKER.md, serta laporan fase bila relevan.
6. Richky memegang keputusan akhir untuk merge.

## 5. Standar status dan pengujian

- Status pengujian: **Not run / Pass / Fail / Blocked**.
- Pisahkan hasil cek otomatis (lint, build Rojo, unit/simulation tests) dari playtest Roblox Studio.
- AI tidak dapat mengklaim pengujian langsung di Studio. Hasil Studio hanya dicatat setelah Richky menjalankannya dan melaporkan hasil.
- Jika test belum dijalankan, tulis **Not run**; jangan mengasumsikan sukses karena build/lint lolos.

## 6. Kontrak teknis proyek

- Source game berada di `game/src` (Rojo 7). Map dibangun melalui `game/tools/build_map.py`.
- Nama service mengikuti `docs/TECHNICAL_ARCHITECTURE.md`.
- Service baru didaftarkan pada `LOAD_ORDER` di `ServerScriptService/Main.server.luau`.
- Service menggunakan `:Init(registry)` dan `:Start()`; akses service lain melalui `registry.NamaService`.
- Nilai tuning berada di `ReplicatedStorage/Shared/Config/*Config.luau`.
- Objek map dicari melalui CollectionService tags dan attributes; hindari asumsi path yang rapuh.
- Komentar kode dan dokumentasi menggunakan Bahasa Indonesia; identifier kode menggunakan Bahasa Inggris.

## 7. Penyelesaian perbedaan pendapat

Jika ada perbedaan:
1. Claude dan GPT menyampaikan alasan, bukti, opsi, dan trade-off.
2. GPT merangkum dampak terhadap desain dan roadmap.
3. Claude merangkum dampak teknis dan biaya implementasi.
4. Richky memilih arah final.
5. Keputusan dicatat di PR dan DEVELOPMENT_LOG.md.
