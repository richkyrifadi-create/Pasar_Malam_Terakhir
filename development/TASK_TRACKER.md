# Task Tracker

Status: [ ] Todo · [~] In progress · [x] Done

## Pre-production
- [x] Konsep high-level dan core loop didokumentasikan.
- [x] Master prompt dan prompt fase awal disiapkan.
- [ ] Tetapkan durasi target satu run.
- [x] Konsekuensi tertangkap — disetujui Richky (2026-12-21): knockout 6 detik → kembali ke area awal → perlindungan 3 detik; stok sekring tim tetap aman. Angka bisa dituning setelah playtest.
- [x] Sekring sebagai stok tim — disetujui Richky (2026-12-21).
- [ ] Setujui layout greybox dan lokasi lima fuse.

## M1 — Greybox
- [~] (Claude) Buat struktur place dan folder Roblox Studio — dibuat, menunggu playtest Studio.
- [~] (Claude) Bangun zona gerbang, wahana, kios, permainan, gudang, panel, exit — dibuat, menunggu playtest Studio.
- [~] (Claude) Tambahkan waypoint patrol dan placeholder hiding — dibuat, menunggu playtest Studio.
- [ ] Uji navigasi PC dan mobile (Richky, checklist di phase-reports/PHASE_A_REPORT.md).

## M2 — Objective loop
- [~] (Claude) Implementasikan lima fuse server-side — dibuat di PR #2, menunggu playtest Studio.
- [~] (Claude) Implementasikan UI counter — dibuat di PR #2, menunggu playtest Studio.
- [~] (Claude) Implementasikan panel dan escape — dibuat di PR #2, menunggu playtest Studio.
- [~] Uji exploit/duplikasi interaksi — unit test logika lulus (Claude); playtest Studio B5/B6 + tes exploit oleh Richky.

## M3 — Pak Darto
- [~] (GPT) Tindak lanjut playtest Richky: haluskan movement/chase, benahi capture agar Pak Darto menahan posisi dalam state CAPTURE/HOLD, dan siapkan visual wajah + animasi capture. Kriteria ada di `docs/GAMEPLAY_POLISH_SPEC.md`.
- [~] (GPT) Implementasi prototipe NPC Pak Darto, state machine, sensing LOS, pathfinding/repath fallback, dan konsekuensi tertangkap server-side; perbaikan review 1–5 ada di branch terpisah `fix/phase-c-review-1-5`, menunggu cek dan review.
- [ ] (Richky) Playtest Studio: rig, patrol, deteksi, chase, pathfinding, capture, respawn, dan immunity.
- [ ] Tuning angka AI berdasarkan hasil playtest.

## M4 — Survival
- [ ] Hiding spot system.
- [ ] Breath-hold dan recovery.
- [ ] Input keyboard/touch.
- [ ] Uji edge cases.
- Phase D tetap wajib sebelum final atmosphere/polish.
- Phase D dipertahankan sebagai milestone wajib sebelum final atmosphere/polish.

- [ ] (GPT) Map Polish generator implementation: tambahkan `build_decor()` di `game/tools/build_map.py`; jangan edit manual Studio/output JSON; jalankan `--check` dan buktikan 43/43 + gate closed/open; target sekitar 2.500 part masih perlu device profiling.
- [ ] (GPT) Implementasikan lighting: lampu utama mati saat ronde dimulai; lampu utama menyala hanya setelah 5 sekring dikumpulkan dan dipasang sekaligus di panel, tidak ada aktivasi per zona/sekring.
- [ ] (GPT) Implementasikan lobby pra-ronde (issue #6): pilihan Solo/Multiplayer + difficulty sebelum Exploring; desain otoritas leader/host dan handoff.
- [ ] (GPT) Implementasikan Difficulty System v1 setelah lobby.

## M5/M6 — Polish & QA
- [~] (GPT) Map Polish arah Abandoned melalui `game/tools/build_map.py` (bukan edit manual Studio/output JSON); pertahankan layout dan marker gameplay; cek `build_map.py --check` wajib 43/43 navigasi, escape gate closed/open, dan target awal sekitar 2.500 part untuk diuji performanya. Spesifikasi di `docs/GAMEPLAY_POLISH_SPEC.md`.
- [~] (GPT) Rancang lighting gelap: lampu utama mati saat ronde mulai, pemain menggunakan senter; lampu utama baru menyala setelah lima sekring dipasang sekaligus di panel dan panel aktif. Tidak ada lampu menyala per sekring/zona. Implementasi belum dimulai.
- [ ] (GPT/Claude) Bangun lobby pra-ronde untuk pilihan Solo/Multiplayer dan difficulty sebelum fase Exploring; tetapkan role/otoritas host dan aturan handoff.
- [~] (GPT) Rancang Difficulty System v1: Easy / Normal / Hard, Normal default; pilihan dikunci sebelum ronde dan berlaku untuk semua pemain; lima sekring dan durasi capture enam detik tetap sama. Implementasi belum dimulai.
- [ ] Audio dan ambience.
- [ ] Lighting dan UI.
- [ ] Device/performance pass.
- [ ] Multiplayer 2–4 pemain.
- [ ] Playtest dan release candidate.

## Aturan update
Pindahkan task ke Done hanya setelah implementasi dan bukti test tersedia. Catat blocker dan commit terkait di DEVELOPMENT_LOG.md.
