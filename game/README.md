# Roblox Studio Source (Rojo 7)

Source game yang bisa dibuild menjadi file place Roblox. Struktur & nama service mengikuti
[docs/TECHNICAL_ARCHITECTURE.md](../docs/TECHNICAL_ARCHITECTURE.md).

## Cara pakai tercepat (tanpa tool apa pun)
Buka `builds/PasarMalamTerakhir_FaseA.rbxlx` di Roblox Studio (**File → Open from File**).
Map, marker, dan script sudah berada di posisi yang benar.

## Hierarchy (Fase A)
```
ReplicatedStorage/
  Remotes/                      (kosong — diisi Fase B)
  Shared/
    Config/GameConfig           semua nilai tuning umum
    Util/DeepFreeze             mengunci tabel config
  GameState                     (dibuat server saat runtime; atribut Phase, MapValid, Version)
ServerScriptService/
  Main                          (Script) loader: require → Init → Start, urutan di LOAD_ORDER
  Services/
    MatchService                lighting, validasi map, state match
    PlayerStateService          kecepatan, lompat, kamera pemain
  Modules/
    LightingSetup
    MapValidator
StarterPlayer/StarterPlayerScripts/Controllers/   (kosong — diisi fase berikut)
StarterGui/HUD/                                     (kosong — diisi fase berikut)
Workspace/
  Map/            Boundary, Entrance, FoodStreet, Carnival, FerrisWheelArea,
                  MaintenanceBuilding, CartYard, Lamps
  FuseSpawns/     10 marker (tag FuseSpawn; atribut SpawnId, Zone)
  Enemy/PatrolPoints/  18 marker (tag PatrolPoint; atribut PointId, Zone)
  HidingSpots/    14 model (tag HidingSpot; atribut SpotId, SpotType, Capacity; child HidePoint/ExitPoint)
  Objectives/ElectricalPanel  (tag ElectricalPanel; FuseSlot1..5, InteractPoint)
  PlayerSpawn     SpawnLocation
```

## Alur kerja developer
| Perintah | Fungsi |
|---|---|
| `python3 tools/build_map.py --check peta.png` | Menulis ulang `src/Workspace/*.model.json` dari data layout, render peta atas, cek jangkauan navigasi |
| `rojo build default.project.json -o builds/PasarMalamTerakhir_FaseA.rbxlx` | Build file place |
| `rojo serve` + plugin Rojo di Studio | Sinkron live saat coding |
| `selene src` | Lint/parse Luau (pakai `roblox_min.yml`; std Roblox penuh bisa dibuat dengan `selene generate-roblox-std`) |

**Sumber kebenaran map = `tools/build_map.py`.** Kalau map diedit manual di Studio, ekspor ulang
atau catat perubahan di log, karena menjalankan generator akan menimpa `src/Workspace`.

Catatan format Rojo `.model.json`: CFrame harus eksplisit `{"CFrame": {"position", "orientation"}}`,
enum ditulis sebagai string, atribut memakai kunci huruf kecil `"attributes"` di level objek.
