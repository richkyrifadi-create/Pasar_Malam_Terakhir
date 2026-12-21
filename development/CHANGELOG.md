# Changelog

Semua perubahan penting dicatat secara kronologis.

## Unreleased
- Phase C review fixes (GPT, branch `fix/phase-c-review-1-5`): chase waypoint advancement, placeholder HipHeight tuning, spawn-safe patrol start, spawn detection exclusion and detection warmup, reset escape tracker after capture teleport, and progress-timeout skipping of stuck patrol points. Awaiting checks and Studio verification.
- Phase C (GPT): prototipe AI server-authoritative Pak Darto dengan patrol, investigate, chase, search, return, line-of-sight, pathfinding/repath, serta konsekuensi capture 6 detik → kembali spawn → perlindungan 3 detik. Menunggu cek otomatis dan playtest Studio.
- Phase B (Claude): objective loop — 5 sekring (1 per zona, validasi server, anti-duplikat), panel listrik, gerbang, escape server-side, HUD progres, unit test logika murni.
- Phase A (Claude): greybox map, marker objektif/patroli/hiding, fondasi service, lighting malam, MapValidator, project Rojo + build .rbxlx.
- Panduan kolaborasi tim AI: development/COLLABORATION.md.
- Dokumentasi awal proyek: GDD, lore, gameplay, AI, map, arsitektur.
