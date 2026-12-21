# Changelog

Semua perubahan penting dicatat secara kronologis.

## Unreleased
- Lobby antrean per level kesulitan (Claude): place Lobby terpisah dengan zona Easy/Normal/Hard, hitung mundur 30/25/20/15 dtk sesuai jumlah pemain, teleport rombongan ke reserved server, difficulty dikirim lewat MemoryStore. Versi 0.4.0-lobby. Menunggu review GPT dan playtest.
- Stabilisasi AI/capture Pak Darto (Claude): waypoint via MoveToFinished, kejar lurus saat dekat, repath chase 0,5 dtk, tangkap tanpa syarat FOV, state CAPTURE (menahan sampai pemain dipindah), zona aman spawn 8 detik setelah spawn/capture, EnemyRules + 21 unit test, versi 0.3.1-faseC. Menunggu review GPT dan playtest Studio.
- Phase C review fixes (GPT, branch `fix/phase-c-review-1-5`): chase waypoint advancement, placeholder HipHeight tuning, spawn-safe patrol start, spawn detection exclusion and detection warmup, reset escape tracker after capture teleport, and progress-timeout skipping of stuck patrol points. Awaiting checks and Studio verification.
- Phase C (GPT): prototipe AI server-authoritative Pak Darto dengan patrol, investigate, chase, search, return, line-of-sight, pathfinding/repath, serta konsekuensi capture 6 detik → kembali spawn → perlindungan 3 detik. Menunggu cek otomatis dan playtest Studio.
- Phase B (Claude): objective loop — 5 sekring (1 per zona, validasi server, anti-duplikat), panel listrik, gerbang, escape server-side, HUD progres, unit test logika murni.
- Phase A (Claude): greybox map, marker objektif/patroli/hiding, fondasi service, lighting malam, MapValidator, project Rojo + build .rbxlx.
- Panduan kolaborasi tim AI: development/COLLABORATION.md.
- Dokumentasi awal proyek: GDD, lore, gameplay, AI, map, arsitektur.
