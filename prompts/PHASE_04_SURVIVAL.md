# Phase 04 — Hiding & Breath-Hold

Baca MASTER_PROMPT.md dan docs/GAMEPLAY_MECHANICS.md.

## Tujuan
Implementasikan hiding di loker, tong, dan bawah gerobak, serta breath-hold terbatas.

## Persyaratan
- Interaksi masuk/keluar tervalidasi server.
- Karakter tersembunyi secara konsisten dan tidak clipping.
- Breath-hold mengurangi deteksi hanya selama durasi yang ditentukan.
- Setelah habis, pemain perlu recovery.
- UI dan input mendukung keyboard serta touch.
- Aturan deteksi saat hiding harus konsisten dan dapat diuji.

## Test
Masuk/keluar cepat, spot dipakai pemain lain, pemain keluar saat musuh dekat, napas habis, recovery, disconnect saat hiding, dan interaksi dari jarak tidak valid.