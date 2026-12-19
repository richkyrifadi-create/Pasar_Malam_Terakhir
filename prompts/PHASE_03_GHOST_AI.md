# Phase 03 — Pak Darto AI

Baca MASTER_PROMPT.md dan docs/GHOST_AI_DESIGN.md.

## Tujuan
Implementasikan AI Pak Darto menggunakan state IDLE, PATROL, INVESTIGATE, CHASE, SEARCH, RETURN.

## Persyaratan
- PathfindingService dengan waypoint patrol.
- Deteksi memakai jarak dan line-of-sight yang tervalidasi.
- AI tidak dapat melihat menembus dinding atau mengetahui posisi pemain secara ajaib.
- Kehilangan target memicu SEARCH pada posisi terakhir yang diketahui.
- Path gagal memiliki retry/fallback dan tidak membuat AI macet permanen.
- Perhitungan path dibatasi interval.
- Server mengendalikan state AI.

## Output
State transition diagram, konfigurasi parameter, script modular, setup NPC, dan test matrix. Jangan implementasikan Laras atau Penumpang Kabin 7.