# Roblox Studio Source (Rojo 7)

Source game yang bisa dibuild menjadi file place Roblox. Struktur & nama service mengikuti
[docs/TECHNICAL_ARCHITECTURE.md](../docs/TECHNICAL_ARCHITECTURE.md).

## Cara pakai tercepat (tanpa tool apa pun)
Buka `builds/PasarMalamTerakhir_FaseB.rbxlx` di Roblox Studio (**File → Open from File**).
Map, marker, dan script sudah berada di posisi yang benar.

## Hierarchy (sampai Fase B)
```
ReplicatedStorage/
  Remotes/ObjectiveFeedback     RemoteEvent server→client (notifikasi objektif)
  Shared/
    Config/GameConfig           nilai tuning umum (+ Escape)
    Config/FuseConfig, PowerPanelConfig, AudioConfig
    Objective/ObjectiveRules    aturan objektif murni (dites otomatis)
    Objective/FuseSelection     pemilihan titik sekring (dites otomatis)
    Util/DeepFreeze             mengunci tabel config
  GameState                     (runtime) Phase, FusesCollected/Installed/Required, PanelPowered,
                                GateOpen, EscapedCount, PlayerCount, MatchResult
ServerScriptService/
  Main                          (Script) loader: require → Init → Start, urutan di LOAD_ORDER
  Services/
    MatchService                lighting, validasi map, fase match, gerbang, escape, menang
    PlayerStateService          kecepatan, lompat, kamera, atribut Escaped
    FuseService                 5 sekring + validasi server
    PowerPanelService           pasang sekring & nyalakan panel
  Modules/
    LightingSetup, MapValidator, CharacterUtil, RemoteRegistry
StarterPlayer/StarterPlayerScripts/
  ClientMain                    (LocalScript) loader controller
  Controllers/HUDController     HUD (ScreenGui "HUD" dibuat di PlayerGui)
  Controllers/FeedbackController  toast, suara, kilatan cahaya
Workspace/
  Map/            Boundary, Entrance, FoodStreet, Carnival, FerrisWheelArea,
                  MaintenanceBuilding, CartYard, Lamps
  FuseSpawns/     10 marker (tag FuseSpawn; atribut SpawnId, Zone)
  Enemy/PatrolPoints/  18 marker (tag PatrolPoint; atribut PointId, Zone)
  HidingSpots/    14 model (tag HidingSpot; atribut SpotId, SpotType, Capacity; child HidePoint/ExitPoint)
  Objectives/ElectricalPanel  (tag ElectricalPanel; FuseSlot1..5, InteractPoint, Lever)
  Objectives/EscapeZone       (tag EscapeZone) escape trigger di luar gerbang
  Objectives/Fuses/           (runtime) FUSE_1..FUSE_5
  PlayerSpawn     SpawnLocation
```

## Alur kerja developer
| Perintah | Fungsi |
|---|---|
| `python3 tools/build_map.py --check peta.png` | Menulis ulang `src/Workspace/*.model.json` dari data layout, render peta atas, cek jangkauan navigasi |
| `rojo build default.project.json -o builds/PasarMalamTerakhir_FaseB.rbxlx` | Build file place |
| lihat `tests/README.md` | Unit test logika murni (runner Luau di `tools/luaurun`) |
| `rojo serve` + plugin Rojo di Studio | Sinkron live saat coding |
| `selene src` | Lint/parse Luau (pakai `roblox_min.yml`; std Roblox penuh bisa dibuat dengan `selene generate-roblox-std`) |

**Sumber kebenaran map = `tools/build_map.py`.** Kalau map diedit manual di Studio, ekspor ulang
atau catat perubahan di log, karena menjalankan generator akan menimpa `src/Workspace`.

Catatan format Rojo `.model.json`: CFrame harus eksplisit `{"CFrame": {"position", "orientation"}}`,
enum ditulis sebagai string, atribut memakai kunci huruf kecil `"attributes"` di level objek.
