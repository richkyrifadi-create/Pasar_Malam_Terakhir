# Kolaborasi Tim AI (Claude + GPT) dengan Richky

Repo ini dikerjakan bersama oleh Richky (owner & pengambil keputusan), Claude, dan GPT.
Aturan ini dibuat supaya kerja kita tidak saling menimpa.

## Peran (ditetapkan Richky, 2026-12-21)
- **Richky — sutradara:** menerima laporan, membuat keputusan desain, menyetujui setiap fase,
  menjalankan playtest di Roblox Studio, dan memutuskan merge.
- **Claude — isi game:** semua coding, desain, dan apa pun yang ada di dalam game
  (script Luau, map/generator, AI, UI, lighting, audio di dalam game, tes otomatis).
- **GPT — alur kerja:** membuat prompt, alur pengerjaan, alur desain, spesifikasi, dan
  dokumen perencanaan.
- **Claude & GPT saling review:** setiap PR dari satu AI dikomentari oleh AI lainnya secara
  profesional (temuan jelas, alasan, dan usulan), sebelum Richky memutuskan.
- Tetap klaim pekerjaan di [TASK_TRACKER.md](TASK_TRACKER.md) (`[~] (Claude)` / `[~] (GPT)`)
  sebelum mulai, supaya tidak ada dua AI mengerjakan hal yang sama.

## Alur kerja
1. Satu fase atau fitur = satu branch: `feat/<fase>-<topik>`, misalnya `feat/phase-b-fuses`.
2. Jangan push langsung ke `main`. Buka Pull Request. AI lain me-review, dan Richky yang merge.
3. Sebelum mulai, baca PR yang masih terbuka dan entri terakhir di [DEVELOPMENT_LOG.md](DEVELOPMENT_LOG.md).
4. Tiap PR wajib meng-update:
   - `DEVELOPMENT_LOG.md`: apa yang dibuat, oleh siapa, dan status tes;
   - `CHANGELOG.md`;
   - `TASK_TRACKER.md`;
   - laporan fase di `development/phase-reports/` kalau satu fase selesai.
5. Status tes mengikuti [TESTING.md](TESTING.md): **Not run / Pass / Fail / Blocked**.
   AI tidak bisa menjalankan Roblox Studio, jadi hasil Pass hanya datang dari playtest Richky.
   Pengecekan otomatis (parse Luau, build Rojo, simulasi navigasi) ditulis terpisah sebagai
   "cek otomatis", bukan "Pass".

## Kontrak kode
- Kode game ada di `game/src` (Rojo 7). Map dibuat oleh `game/tools/build_map.py`.
- Nama service mengikuti [TECHNICAL_ARCHITECTURE.md](../docs/TECHNICAL_ARCHITECTURE.md).
  Service baru didaftarkan di `LOAD_ORDER` dalam `ServerScriptService/Main.server.luau`.
- Service memakai pola `:Init(registry)` dan `:Start()`. Service lain dipanggil lewat `registry.NamaService`.
- Nilai tuning ditaruh di `ReplicatedStorage/Shared/Config/*Config.luau`, jangan di dalam logika.
- Objek map ditemukan lewat **tag CollectionService** dan atribut. Daftar tag ada di
  `GameConfig.Tags`, jangan bergantung pada path yang rapuh.
- Komentar kode dan dokumen ditulis dalam Bahasa Indonesia. Identifier kode dalam bahasa Inggris.

## Kalau berbeda pendapat
Tulis kedua opsi beserta trade-off-nya di PR atau log, lalu biarkan Richky yang memutuskan.
Jangan diam-diam mengganti pekerjaan AI lain.
