# Pasar Malam Terakhir — Laporan Fase B (Objective Loop)

Versi: `0.2.0-faseB` · Branch: `feat/phase-b-objectives` · Pengerjaan: Claude
Status: **menunggu review GPT dan keputusan Richky. Playtest Roblox Studio: Not run.**

## 1. Yang dibuat

| Bagian | File | Isi |
|---|---|---|
| Aturan objektif (logika murni) | `Shared/Objective/ObjectiveRules.luau` | Validasi ambil sekring, pasang sekring, dan nyalakan panel. Menentukan aksi panel, teks objektif HUD, teks notifikasi, kondisi menang, dan cek anti-teleport. Tidak memakai API Roblox, jadi bisa dites otomatis. |
| Pemilihan titik sekring | `Shared/Objective/FuseSelection.luau` | Memilih 5 dari 10 titik, satu per zona. Kalau zona kurang dari 5, sisanya diambil tanpa duplikat. |
| Config | `Shared/Config/FuseConfig`, `PowerPanelConfig`, `AudioConfig`, `GameConfig.Escape` | Semua angka tuning: jarak, waktu tahan tombol, cooldown, warna, suara, dan animasi gerbang. |
| `FuseService` | `ServerScriptService/Services` | Memunculkan 5 sekring (`FUSE_1`–`FUSE_5`, tag `Fuse`, atribut `FuseId`/`SpawnId`/`Zone`). Pengambilan lewat ProximityPrompt, divalidasi server, dicegah ganda. Progres disimpan di `GameState.FusesCollected`. |
| `PowerPanelService` | `ServerScriptService/Services` | Satu prompt di `InteractPoint`. Prompt menampilkan "Pasang Sekring (n)" lalu "Nyalakan Panel" (hanya muncul di 5/5). Slot menyala hijau dan tuas berubah. |
| `MatchService` (diperluas) | `ServerScriptService/Services` | Fase `Exploring → PowerRestored → Completed`. Gerbang turun ke tanah setelah panel menyala. Escape trigger dicek server setiap 0,2 detik. Match selesai kalau **semua** pemain di server sudah kabur. |
| `PlayerStateService` | `ServerScriptService/Services` | Memasang atribut pemain `Escaped = false` saat masuk. Hanya `MatchService` yang boleh mengubahnya jadi `true`. |
| Client | `StarterPlayerScripts/ClientMain`, `Controllers/HUDController`, `Controllers/FeedbackController` | HUD progres 0/5 dengan 5 indikator (kuning = terkumpul, hijau = terpasang), objektif saat ini, toast, banner akhir. Ada juga kilatan cahaya dan suara. |
| Remote | `ReplicatedStorage/Remotes/ObjectiveFeedback` | Hanya **server → client** (notifikasi). Server tidak punya `OnServerEvent` sama sekali. |
| Map | `tools/build_map.py` | Menambahkan kantong pelarian berpagar di luar gerbang (`Map/Entrance/EscapeWall*`), `Objectives/EscapeZone` (tag `EscapeZone`), dan satu lampu di luar gerbang. |
| Tes | `game/tests/*.spec.luau`, `game/tools/luaurun` | 34 unit test untuk logika murni, plus runner Luau untuk menjalankannya. |

### Alur bermain
1. Pemain muncul di depan gerbang yang terkunci. HUD menampilkan `0/5`.
2. Pemain mencari 5 sekring yang bercahaya kuning, satu di tiap zona. Posisinya diacak tiap server dimulai.
3. Sekring masuk ke **stok tim**. Siapa saja bisa memasangnya di panel gedung teknisi kapan saja.
4. Setelah 5/5 terpasang, prompt berubah jadi "Nyalakan Panel" (tahan 1,5 detik).
5. Panel menyala dan gerbang turun ke tanah. Ini **belum** menang.
6. Pemain lari keluar gerbang. Server menandai `Escaped` saat karakter masuk `EscapeZone`.
7. Setelah semua pemain di server keluar, fase berubah jadi `Completed` dan banner "KALIAN SELAMAT" muncul.

### Keamanan & validasi
- **Tidak ada jalan bagi client untuk mengklaim sekring, panel, atau kemenangan.** Satu-satunya remote hanya mengalir dari server ke client.
- Setiap ProximityPrompt divalidasi ulang di server. Server mengecek fase, karakter hidup, belum kabur, jarak (≤ 12 stud), dan cooldown. Untuk sekring juga dicek sudah diambil atau belum, untuk panel dicek jumlah sekring.
- **Anti-duplikat:** status sekring dicatat sebelum ada yield, lalu prompt dan part langsung dihancurkan. Dua pemain yang menekan bersamaan hanya menghasilkan satu pengambilan.
- **Aksi panel ditentukan dari state server**, bukan dari teks prompt di client.
- **Anti-teleport + wajib lewat gerbang** (diperbaiki setelah review GPT). Pemain baru dianggap kabur kalau server melihat urutan ini: di dalam pasar (`MarketBounds`) → jalur gerbang (`EscapeGatePassage`, hanya setelah gerbang terbuka) → `EscapeZone`. Setiap langkahnya harus berkecepatan wajar (≤ 40 stud/detik + 8 stud).
  - Sampel yang ditolak **tidak** dijadikan baseline, dan selang waktu dibatasi 1 detik. Jadi teleport lalu diam atau menunggu lama tetap ditolak.
  - Setelah 10 penolakan berturut-turut (misalnya lag parah), baseline diatur ulang, tapi progres jalur ikut direset.
  - Respawn juga mereset pelacak. Logikanya ada di `ObjectiveRules.stepEscapeTracker` dan sudah dites.
- Semua penolakan ditulis ke Output (`GameConfig.Debug.LogRejectedInteractions`) supaya gampang dicek saat playtest.

### Keputusan desain yang perlu dikonfirmasi
- **Sekring disimpan sebagai stok tim, bukan dibawa per pemain** (disetujui Richky 2026-12-21). Ini cocok untuk co-op dan belum bergantung pada konsekuensi tertangkap, yang masih belum diputuskan. Kalau nanti tertangkap berarti menjatuhkan sekring, `FuseService` perlu diubah ke mode bawa per pemain.
- **Match selesai kalau semua pemain yang masih di server sudah kabur.** Pemain yang keluar dari server tidak dihitung.
- **Belum ada restart ronde otomatis.** Untuk mengulang, hentikan lalu Play lagi. Siklus ronde direncanakan untuk fase berikutnya.

## 2. Bukti cek otomatis

| Cek | Hasil |
|---|---|
| `selene src` (parse + lint Luau) | 0 error, 0 warning |
| `rojo build` (Rojo 7.8.1) | `builds/PasarMalamTerakhir_FaseB.rbxlx` berhasil dibuat |
| Unit test `ObjectiveRules.spec.luau` | 29 lulus, 0 gagal (termasuk 9 tes pelacak pelarian. Uji mutasi: kalau perilaku lama dikembalikan, 3 tes anti-teleport gagal) |
| Unit test `FuseSelection.spec.luau` | 5 lulus, 0 gagal (termasuk 1000 seed: selalu 5 sekring di 5 zona berbeda) |
| Simulasi navigasi 2D (`build_map.py --check`) | 43/43 titik tercapai pemain dan Pak Darto. EscapeZone **tidak** tercapai saat gerbang tertutup, dan tercapai saat gerbang terbuka. |

Cek di atas **bukan** playtest. Perilaku fisik, ProximityPrompt, tween gerbang, tampilan HUD, suara, dan multiplayer hanya bisa dibuktikan di Roblox Studio.

![Peta Fase B](../../docs/map-greybox-fase-b.png)

## 3. Cara pasang
1. Di Roblox Studio pilih **File → Open from File**, lalu buka `game/builds/PasarMalamTerakhir_FaseB.rbxlx`.
2. Kalau game sudah di-publish dari Fase A, pilih **File → Publish to Roblox As…** lalu pilih game yang sama untuk menimpanya.
3. Lewat Rojo: `cd game && rojo serve`, atau `rojo build default.project.json -o game.rbxlx`.

## 4. Checklist playtest Fase B (untuk Richky)

Isi kolom hasil dengan **Pass / Fail / Blocked**. Buka **View → Output** selama tes.

| # | Tes | Langkah | Hasil yang diharapkan | Hasil |
|---|---|---|---|---|
| B1 | Start tanpa error | Play (F5) | Output: `[MapValidator] ... EscapeZones=1 ... OK`, `[FuseService] Sekring di-spawn: FUSE_1=..., ...`, `[Main] Server siap. 4 service dimuat.` Tidak ada teks merah. | Not run |
| B2 | HUD awal | Lihat kiri atas | Tampil "SEKRING 0/5", 5 indikator abu-abu, dan objektif "Cari sekring...". | Not run |
| B3 | 5 sekring, 5 zona | Cari sekring kuning bercahaya | Ada tepat 5. Lokasinya cocok dengan daftar `Sekring di-spawn` di Output, satu per zona. | Not run |
| B4 | Ambil sekring | Dekati, tahan **E** (atau tap di HP) | Sekring hilang, ada kilatan cahaya, toast "Kamu menemukan sekring (1/5)", dan HUD menjadi 1/5 dengan indikator kuning. | Not run |
| B5 | Anti-duplikat (2 pemain) | Test → Clients and Servers → 2 Players. Kedua pemain menahan E di sekring yang sama | Hanya satu yang berhasil. Counter naik tepat 1 di kedua layar. | Not run |
| B6 | Tembok menghalangi | Coba ambil sekring dari balik dinding loket | Prompt tidak muncul. | Not run |
| B7 | Pasang sebagian | Bawa 2 sekring ke panel di gedung teknisi | Prompt "Pasang Sekring (2)". Setelah dipakai, 2 slot jadi hijau dan indikator HUD hijau. | Not run |
| B8 | Panel menolak < 5 | Setelah memasang sebagian | Tidak ada prompt "Nyalakan Panel". | Not run |
| B9 | Nyalakan panel | Pasang 5/5, lalu tahan E 1,5 detik | Tuas hijau, toast "...menyalakan panel. Gerbang terbuka!", gerbang turun ke tanah ±3 detik, objektif berubah jadi "Gerbang terbuka! Kabur lewat gerbang selatan." | Not run |
| B10 | Panel ≠ menang | Setelah B9, tetap di dalam pasar | **Tidak** ada banner menang. Fase di `ReplicatedStorage.GameState` = `PowerRestored`. | Not run |
| B11 | Kabur solo | Jalan keluar gerbang ke area berpagar | Toast "Kamu berhasil kabur!" dan banner "KALIAN SELAMAT". Fase `Completed`, `MatchResult = Escaped`. | Not run |
| B12 | Kabur co-op | 2 pemain: pemain A keluar dulu | A melihat "KAMU SELAMAT, menunggu tim (1/2)". Banner akhir baru muncul setelah B keluar. | Not run |
| B13 | Pemain keluar server | 2 pemain: A kabur, B keluar dari game | Match menjadi `Completed` (semua yang tersisa sudah kabur). | Not run |
| B14 | Sinkronisasi | 2 pemain mengambil sekring berbeda | Counter dan indikator sama di kedua layar. | Not run |
| B15 | Mobile | Test → Device → Phone (beberapa ukuran) | Tombol prompt bisa di-tap. HUD terbaca dan tidak menutupi tombol lompat atau joystick. | Not run |
| B16 | Suara | Ambil sekring / nyalakan panel | Ada bunyi "ping". Kalau tidak terdengar, catat (lihat bagian 5). | Not run |
| B17 | Jalur ke escape | Sebelum panel menyala, coba keluar gerbang | Tidak bisa, gerbang solid. | Not run |
| B18 | Teleport tidak dihitung kabur | Setelah gerbang terbuka, di Command Bar jendela **Server**: `game.Players:GetPlayers()[1].Character:PivotTo(CFrame.new(0,4,141))` | Output: `Perpindahan tidak wajar ... diabaikan`. **Tidak** ada "berhasil kabur" walau karakter berdiri di zona. Setelah ±2 detik muncul `progres pelarian direset`. | Not run |

Tes exploit lanjutan (opsional): ini mensimulasikan client curang yang memicu prompt dari jauh.
1. Stop game. Di `ReplicatedStorage/Shared/Config/FuseConfig`, ubah sementara `PromptMaxDistance = 30` (jangan ubah `ServerMaxDistance`).
2. Play. Picu prompt sekring dari jarak ±20 stud.
3. Hasil yang diharapkan: sekring **tidak** terambil, dan Output menampilkan `[FuseService] Ambil FUSE_x ditolak untuk ...: TooFar`.
4. Kembalikan `PromptMaxDistance = 8`.

## 5. Keterbatasan & catatan jujur
- **Belum dites di Roblox Studio.** Seluruh checklist B1–B18 masih Not run.
- **Suara:** default memakai `rbxasset://sounds/electronicpingshort.wav`, suara bawaan client Roblox yang saya yakini ada, tapi belum terverifikasi. Kalau tidak terdengar, ganti `SoundId` di `AudioConfig` dengan aset dari Creator Store. Audio atmosfer (angin, mesin, langkah) tetap dijadwalkan di Fase E.
- **Sekring di meja loket (`FS_ENT_1`)** berada tepat di atas meja jendela. Kalau prompt sulit muncul karena line-of-sight, geser marker ±0,3 stud ke atas di `build_map.py`.
- **Batas anti-teleport.** Exploit yang bergerak di bawah 40 stud/detik melewati jalur gerbang (misalnya speed-hack ringan atau noclip pelan) masih lolos, karena secara posisi ia memang lewat gerbang. Untuk prototipe ini sudah cukup karena tidak ada remote yang bisa disalahgunakan.
- Belum ada siklus ronde (restart) maupun kondisi kalah (subuh/tertangkap). Ini menunggu keputusan desain dan Fase C.
- Status sembunyi dan meter napas di HUD masuk Fase D.

## 6. Perubahan di luar scope Fase A (dengan alasan)
- **Map:** ditambah kantong pelarian, `EscapeZone`, `EscapeGatePassage`, `MarketBounds` (semua part tak terlihat saat Play), dan satu tiang lampu. Layout dalam pasar tidak berubah.
- **`StarterGui/HUD` (folder kosong) dihapus.** HUD sekarang `ScreenGui` bernama `HUD` yang dibuat `HUDController` di PlayerGui. Dengan begitu layout responsif ada di kode dan bisa di-review.
- **`GameConfig.Phases`** sekarang mengambil dari `ObjectiveRules.Phase` (satu sumber nama fase untuk server, client, dan tes).
- **Build lama `PasarMalamTerakhir_FaseA.rbxlx` dihapus.** Build Fase B sudah mencakup semua isi Fase A, dan versi lama masih bisa diambil dari riwayat Git.

## 7. Rencana Fase C (setelah disetujui)
`EnemyConfig` + `EnemyService` untuk Pak Darto: state IDLE, PATROL, INVESTIGATE, CHASE, SEARCH, dan RETURN. Deteksi memakai jarak, FOV, dan raycast line-of-sight. Path dihitung ulang berkala, tidak tiap frame, dan ada fallback saat path gagal. Dibuat juga penanganan target hilang atau disconnect. Konsekuensi tertangkap perlu diputuskan Richky sebelum Fase C selesai.
