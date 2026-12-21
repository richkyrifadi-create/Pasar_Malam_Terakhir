# Changelog

Semua perubahan penting dicatat secara kronologis.

- PR #5 follow-up: generator-safe Map Polish, navigasi 43/43 + escape gate closed/open, target sementara ~2.500 part; lighting utama hanya setelah 5 fuse terpasang di panel; temporary spawn safe window; Pak Darto CAPTURE/HOLD + server network ownership; lobby pra-ronde Solo/Multiplayer+difficulty issue #6; Phase D tetap wajib. Implementasi belum dimulai.

## Unreleased
- Klarifikasi PR #5: generator `game/tools/build_map.py` adalah sumber kebenaran Map Polish; dekorasi harus ditambahkan melalui generator/aset non-overwritten; collision dekoratif diuji agar navigasi 43/43 tetap lolos; target awal sekitar 2.500 part untuk divalidasi.
- Lighting utama hanya menyala setelah 5 sekring terpasang di panel. Zona aman spawn sementara. Pak Darto memerlukan state CAPTURE/HOLD. Lobby pra-ronde memilih Solo/Multiplayer + difficulty. Phase D tetap milestone wajib. Implementasi belum dimulai.
- Arah visual Map Polish disetujui Richky: **Abandoned** — pasar malam lapuk dan lama ditinggalkan tetapi masih dikenali, dengan detail terarah per zona; bukan reruntuhan ekstrem. Dicatat di `docs/GAMEPLAY_POLISH_SPEC.md`; implementasi belum dimulai.
- Spesifikasi gameplay polish disetujui Richky: stabilisasi AI/capture dan visual Pak Darto, lighting gelap dengan senter serta pemulihan rangkaian lampu saat sekring dipasang, dan Difficulty System v1 (Easy/Normal/Hard; Normal default; host memilih; lima sekring dan capture enam detik tetap). Desain dicatat di `docs/GAMEPLAY_POLISH_SPEC.md`; implementasi belum dimulai.
- Phase C review fixes (GPT, branch `fix/phase-c-review-1-5`): chase waypoint advancement, placeholder HipHeight tuning, spawn-safe patrol start, spawn detection exclusion and detection warmup, reset escape tracker after capture teleport, and progress-timeout skipping of stuck patrol points. Awaiting checks and Studio verification.
- Phase C (GPT): prototipe AI server-authoritative Pak Darto dengan patrol, investigate, chase, search, return, line-of-sight, pathfinding/repath, serta konsekuensi capture 6 detik → kembali spawn → perlindungan 3 detik. Menunggu cek otomatis dan playtest Studio.
- Phase B (Claude): objective loop — 5 sekring (1 per zona, validasi server, anti-duplikat), panel listrik, gerbang, escape server-side, HUD progres, unit test logika murni.
- Phase A (Claude): greybox map, marker objektif/patroli/hiding, fondasi service, lighting malam, MapValidator, project Rojo + build .rbxlx.
- Panduan kolaborasi tim AI: development/COLLABORATION.md.
- Dokumentasi awal proyek: GDD, lore, gameplay, AI, map, arsitektur.
