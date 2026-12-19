# Pasar Malam Terakhir — Laporan Fase A (Foundation)

Versi: `0.1.0-faseA` · Status: **menunggu persetujuan sebelum lanjut ke Fase B (sekring & panel)**

## 1. Yang dibuat

| Bagian | Isi |
|---|---|
| Struktur project | Folder & nama service mengikuti `docs/TECHNICAL_ARCHITECTURE.md`. Fase A mengaktifkan `MatchService` dan `PlayerStateService`. |
| Pengaturan game | Kecepatan jalan 12, tinggi lompat 4, zoom kamera maksimal 12 (supaya pemain tidak bisa mengintip dari atas tembok), shift-lock mati (tombol Shift nanti dipakai untuk lari). |
| Suasana dasar | Jam 00:30, kabut tipis, warna redup, ambient tidak terlalu gelap supaya tetap enak dimainkan di HP. Ada 22 tiang lampu dan 3 lampu bohlam dalam ruangan. 10 di antaranya diberi tag `FlickerLight` untuk efek kedip di Fase E. |
| Greybox map | 510 part, area 300 × 260 stud, dikelilingi pagar setinggi 12 stud. |
| Marker | 10 titik sekring (2 per zona), 18 titik patroli, 14 tempat sembunyi, 1 panel listrik, 1 gerbang. |
| Validasi | `MapValidator` mengecek isi map tiap kali server mulai, lalu menulis laporannya ke Output. |

### Isi map

![Peta tampak atas](../../docs/map-greybox-fase-a.png)

- **Gerbang utama (selatan).** Pintu masuk sekaligus pintu keluar, dengan gapura. Gerbang bertag `MainGate` dan beratribut `Locked = true`.
- **Loket tiket.** Bangunan 14×14 dengan jendela loket dan dua pintu selebar 7 stud, jadi bukan jalan buntu. Di dalamnya ada lemari untuk sembunyi.
- **Jalan Kuliner (barat).** Empat baris kios yang membentuk dua lorong utara–selatan, dengan gang silang setiap tiga kios. Sekitar 70% kios tertutup rolling door, sisanya terbuka.
- **Area karnaval (tengah).** Komidi putar, 5 booth permainan, Tong Setan, panggung dangdut, tenda, dan peti-peti sebagai penghalang pandangan.
- **Area bianglala (utara).** Roda setinggi ±72 stud dengan **Kabin 7 berwarna merah** dan atribut `CabinNumber`. Ada platform naik, pagar antrean zig-zag, 4 kabin jatuh, dan pagar rendah yang punya celah.
- **Gedung teknisi (timur laut).** Dua ruangan, tiga pintu (dua di selatan, satu di barat), dan **panel listrik** dengan 5 slot sekring, tuas, dan `InteractPoint`.
- **Gudang gerobak (timur).** Lima kontainer, tenda terpal besar, dan peti-peti.
- **Tempat sembunyi.** 4 lemari, 5 tong, dan 5 gerobak makanan. Masing-masing punya `HidePoint`, `ExitPoint`, `SpotId` unik, dan `Capacity = 1`.

### Cek navigasi (sudah dijalankan)

Script `tools/build_map.py --check` menghitung area yang bisa dilewati dari tampak atas, lalu menelusuri jalur dari spawn:

- **Pemain (radius 1.5 stud):** 43/43 titik penting bisa dicapai dari spawn. Ini mencakup semua titik sekring, titik patroli, pintu keluar tempat sembunyi, dan panel.
- **Pak Darto (radius 2.0 stud):** 43/43 titik bisa dicapai dari tengah karnaval.

Ini simulasi 2D, bukan PathfindingService Roblox yang asli. Hasil di Studio tetap perlu dicek (lihat bagian 4).

## 2. Struktur project

```
ReplicatedStorage
├─ Shared
│  ├─ Config
│  │  └─ GameConfig            (ModuleScript) semua angka yang bisa di-tuning
│  └─ Util
│     └─ DeepFreeze            (ModuleScript) mengunci config supaya tidak berubah tanpa sengaja
├─ Remotes                     (Folder) diisi di Fase B
└─ GameState                   (Folder, dibuat server saat jalan) atribut Phase, MapValid, Version

ServerScriptService
├─ Main                        (Script) titik masuk, memuat service: Init → Start
├─ Services
│  ├─ MatchService             (ModuleScript) lighting, validasi map, state match
│  └─ PlayerStateService       (ModuleScript) kecepatan, lompat, kamera pemain
└─ Modules
   ├─ LightingSetup            (ModuleScript)
   └─ MapValidator             (ModuleScript)

Workspace
├─ Map            (Boundary, Entrance, FoodStreet, Carnival, FerrisWheelArea,
│                  MaintenanceBuilding, CartYard, Lamps)
├─ FuseSpawns     10 part bertag FuseSpawn   (atribut SpawnId, Zone)
├─ Enemy/PatrolPoints   18 part bertag PatrolPoint (atribut PointId, Zone)
├─ HidingSpots    14 model bertag HidingSpot (atribut SpotId, SpotType, Capacity)
├─ Objectives/ElectricalPanel  model bertag ElectricalPanel (atribut Powered)
└─ PlayerSpawn    SpawnLocation di depan gerbang
```

Service baru di fase berikutnya (`FuseService`, `PowerPanelService`, `EnemyService`, `HidingService`) cukup ditaruh di `Services` lalu ditambahkan ke `LOAD_ORDER` di `Main`.

## 3. Cara pasang

### Cara A: buka file place (paling gampang)
1. Buka **Roblox Studio**.
2. Pilih **File → Open from File…**, lalu pilih `game/builds/PasarMalamTerakhir_FaseA.rbxlx`.
3. Pilih **File → Publish to Roblox As…** dan buat game baru bernama *Pasar Malam Terakhir*.
4. Buka **Home → Game Settings → Places** (atau Basic Info) dan set **Max Players = 4**.
5. Buka **Game Settings → Avatar** dan pastikan **R15** (bawaan).
6. Simpan dengan **File → Save to Roblox**.

### Cara B: Rojo (untuk nanti, kalau mau pakai VS Code + Git)
Folder `game/` adalah project Rojo 7. Pakai `rojo serve` lalu plugin Rojo di Studio, atau `rojo build default.project.json -o game.rbxlx`. Untuk mengubah map lewat kode, jalankan `python3 tools/build_map.py --check peta.png`. Perintah ini menulis ulang file `src/Workspace/*.model.json` sekaligus mengecek navigasi.

> Kalau map diubah manual di Studio, jangan jalankan `build_map.py` lagi, karena perubahan manual akan tertimpa.

## 4. Cara tes Fase A (checklist)

Tekan **Play** (F5), lalu buka **View → Output**.

| # | Tes | Hasil yang diharapkan |
|---|---|---|
| 1 | Output saat Play | `[MapValidator] ... FuseSpawns=10, FuseZones=5, HidingSpots=14, PatrolPoints=18 ...` lalu `[MapValidator] OK — map siap dipakai.` dan `[Main] Server siap. 2 service dimuat.` Tidak ada error merah. |
| 2 | Spawn | Karakter muncul di depan gerbang selatan, menghadap ke dalam pasar. |
| 3 | Gerbang | Gerbang merah tertutup dan tidak bisa ditembus atau dilompati. |
| 4 | Kecepatan & lompat | Jalan terasa pelan (12). Lompatan pendek dan tidak bisa melewati pagar keliling. |
| 5 | Kamera | Scroll keluar mentok di jarak dekat. Shift tidak mengaktifkan shift-lock. |
| 6 | Marker | Kotak kuning (sekring) dan ungu (patroli) **terlihat di mode edit**, tapi **hilang saat Play**. |
| 7 | Jalur | Jalan ke semua zona: Jalan Kuliner (kedua lorong & gang silang), karnaval, bianglala, gedung teknisi (lewat ketiga pintu), gudang gerobak, dan masuk-keluar loket lewat kedua pintunya. Catat tempat yang bikin nyangkut. |
| 8 | Bianglala | Bisa berjalan di bawah roda tanpa kepala menabrak cincin atau kabin. |
| 9 | Suasana | Gelap tapi jalan masih terlihat. Coba juga **Test → Device → Phone**. |
| 10 | Multiplayer | **Test → Clients and Servers → 2 Players → Start.** Kedua pemain muncul di spawn tanpa error. Di jendela Server, `ReplicatedStorage.GameState` punya `Phase = Exploring`. |
| 11 | Pathfinding (opsional) | Di jendela server, tempel di Command Bar: `local p=game:GetService("PathfindingService"):CreatePath({AgentRadius=2,AgentHeight=6,AgentCanJump=false}) local ok=0 for _,pp in workspace.Enemy.PatrolPoints:GetChildren() do p:ComputeAsync(Vector3.new(-15,1,10), pp.Position) if p.Status==Enum.PathStatus.Success then ok+=1 else warn("GAGAL", pp.Name) end end print("Patroli OK:", ok)` Hasilnya harus `Patroli OK: 18`. |

## 5. Keterbatasan & catatan jujur

- **Belum dites di Roblox Studio asli.** Saya tidak bisa menjalankan Studio dari sini. Yang sudah saya cek:
  - Semua script lolos parser Luau (selene: 0 error, 0 warning).
  - File place berhasil di-build oleh Rojo 7.8.1.
  - Navigasi lolos simulasi 2D.

  Hasil tes no. 1–11 di atas yang menentukan.
- Angka pencahayaan masih tebakan awal. Kalau terlalu gelap atau terang di layarmu, ubah `GameConfig.Lighting`, `Atmosphere`, dan `ColorCorrection`.
- Belum ada audio. Suara ambient, angin, mesin, dan langkah kaki masuk di Fase E.
- Belum ada interaksi (ProximityPrompt). Sekring dan panel masuk di Fase B, tempat sembunyi di Fase D.
- Lampu belum berkedip. Tag `FlickerLight` sudah dipasang dan akan dipakai di Fase E.
- Atap kios, kanopi, dan roda bianglala dibuat bisa dilewati di bawahnya. Kalau ada yang tetap nyangkut, laporkan nama part-nya dari Explorer.

## 6. Rencana Fase B (setelah disetujui)

- `FuseConfig`, `FuseService` dan `PowerPanelService` di server: memilih 5 dari 10 titik (1 per zona), memasang `ProximityPrompt`, memvalidasi jarak dan status di server, mencegah sekring diambil dua kali, dan menyimpan progres tim `0/5`–`5/5` di `GameState`.
- Panel listrik: tombolnya baru aktif setelah 5 sekring terkumpul. Slot berubah hijau satu per satu, lalu `Powered = true` dan muncul status "objektif selesai".
- HUD sederhana untuk progres sekring dan objektif saat ini.
- Efek visual dan suara saat mengambil sekring, pakai suara bawaan Roblox yang aman.
