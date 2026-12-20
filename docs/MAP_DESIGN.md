# Map Design — Greybox

## Tujuan greybox
Menguji navigasi, pacing, sightline, loop pencarian sekring, dan peluang menghindari Pak Darto sebelum membuat aset final.

## Zona yang disarankan
1. **Gerbang masuk / loket:** orientasi awal dan tutorial singkat.
2. **Area wahana:** bianglala sebagai landmark visual.
3. **Koridor kios makanan:** jalur sempit dengan cover.
4. **Area permainan:** ruang terbuka dengan beberapa jalur silang.
5. **Gudang operator:** ruang servis dan kandidat lokasi fuse.
6. **Area panel listrik:** tujuan yang mudah dikenali tetapi berisiko.
7. **Jalur keluar:** terkunci sampai panel aktif.

### Keputusan prototype: satu gerbang (Phase A)
- Di greybox Phase A, **jalur keluar = gerbang masuk utama** (part `MainGate`, tag `MainGate`, atribut `Locked = true`) di sisi selatan. Tidak ada exit kedua.
- Atribut `Locked` saat ini hanya penanda. Mekanisme unlock dibuat di Phase B/escape: ketika panel mendapat daya (`Powered = true`), server membuka gerbang.
- Kondisi menang tetap mensyaratkan pemain **mencapai escape trigger di luar gerbang**. Menyalakan panel saja belum cukup.
- Status: **disetujui Richky (2026-12-20).** Menang terdiri dari dua tahap: nyalakan panel, lalu kabur lewat gerbang. Kalau nanti ditambah exit terpisah, perbarui bagian ini dan `GameConfig.Tags`.
- Phase B menambahkan kantong pelarian berpagar di luar gerbang (`Map/Entrance/EscapeWall*`) dan `Objectives/EscapeZone` (tag `EscapeZone`) sebagai escape trigger.

## Penempatan sekring
- Sebar lima sekring ke zona yang berbeda.
- Hindari membuat semua sekring berada di jalur utama yang sama.
- Setiap lokasi harus punya alasan eksplorasi dan risiko.
- Lokasi final belum dikunci; catat koordinat/ruang setelah greybox diuji.

## Encounter & navigasi
- Buat loop dan shortcut agar pemain punya pilihan.
- Sediakan landmark untuk orientasi tanpa minimap wajib.
- Hiding spot ditempatkan sebagai keputusan taktis, bukan tempat aman permanen.
- Pastikan Pak Darto dapat bernavigasi tanpa terjebak di dekorasi.

## Greybox checklist
- Semua zona dapat dicapai.
- Tidak ada lompatan wajib yang tidak terbaca.
- Jalur escape jelas setelah power restored.
- Ukuran koridor mendukung avatar Roblox dan pathfinding.
- Uji PC dan perangkat mobile.
