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
- [ ] Setup NPC rig.
- [ ] Implementasikan state machine.
- [ ] Implementasikan sensing dan line-of-sight.
- [ ] Implementasikan pathfinding fallback.
- [ ] Uji semua transisi state.

## M4 — Survival
- [ ] Hiding spot system.
- [ ] Breath-hold dan recovery.
- [ ] Input keyboard/touch.
- [ ] Uji edge cases.

## M5/M6 — Polish & QA
- [ ] Audio dan ambience.
- [ ] Lighting dan UI.
- [ ] Device/performance pass.
- [ ] Multiplayer 2–4 pemain.
- [ ] Playtest dan release candidate.

## Aturan update
Pindahkan task ke Done hanya setelah implementasi dan bukti test tersedia. Catat blocker dan commit terkait di DEVELOPMENT_LOG.md.