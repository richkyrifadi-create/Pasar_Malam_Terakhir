# Phase 02 — Fuse, Power Panel & Escape

Baca MASTER_PROMPT.md dan docs/GAMEPLAY_MECHANICS.md.

## Tujuan
Implementasikan lima fuse collectible, progres UI, panel listrik, dan escape trigger.

## Persyaratan
- Server menyimpan status lima fuse.
- Interaksi divalidasi berdasarkan jarak dan status match.
- Collection tidak dapat diduplikasi oleh spam remote.
- Panel hanya aktif ketika lima fuse terkumpul.
- Escape hanya tersedia setelah panel aktif.
- UI menampilkan progres dengan jelas di PC dan mobile.

## Pengujian
Uji fuse diambil sekali, dua pemain mencoba fuse yang sama, pemain terlalu jauh, panel sebelum 5/5, panel setelah 5/5, dan escape sebelum/sesudah power restored.

Berikan path script, hierarchy, setup, dan hasil test aktual. Jangan klaim test Studio yang belum dilakukan.