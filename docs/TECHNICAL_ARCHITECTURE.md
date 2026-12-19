# Technical Architecture

## Prinsip
- Server authoritative untuk state match, fuse, panel, enemy AI, dan hasil akhir.
- Client menangani input, kamera, UI, audio lokal, dan feedback visual.
- Validasi semua RemoteEvent/RemoteFunction di server.
- Modular, mudah diuji, dan hindari satu script monolitik.

## Struktur folder yang dituju
```
ReplicatedStorage/
  Remotes/
  Shared/
    Config/
    Types/
ServerScriptService/
  Services/
    MatchService
    FuseService
    PowerPanelService
    EnemyService
    HidingService
    PlayerStateService
StarterPlayer/
  StarterPlayerScripts/
    Controllers/
StarterGui/
  HUD/
Workspace/
  Map/
  FuseSpawns/
  Enemy/
  HidingSpots/
  Objectives/
```

## Tanggung jawab
- **MatchService:** lifecycle match dan kondisi win/lose.
- **FuseService:** spawn/collection state; server validates.
- **PowerPanelService:** cek syarat dan aktivasi panel.
- **EnemyService:** state machine Pak Darto dan pathfinding.
- **HidingService:** validasi spot, masuk/keluar, state hiding.
- **PlayerStateService:** status pemain dan sinkronisasi yang diperlukan.
- **Client controllers:** input, HUD, prompt, audio, camera effects.

## Remote security
- Validasi tipe data, jarak interaksi, cooldown, status pemain, dan kepemilikan objek.
- Jangan percaya jumlah fuse atau status panel yang dikirim client.
- Batasi frekuensi remote untuk mengurangi spam.
- Jangan kirim referensi objek arbitrer dari client tanpa validasi.

## Performance
- Repath AI pada interval, bukan setiap frame.
- Gunakan streaming/optimasi map bila ukuran dunia membutuhkannya.
- Batasi lampu shadow, partikel, dan suara simultan.
- Uji pada perangkat mobile kelas menengah.

## Testing
Gunakan ModuleScript untuk logika yang bisa dipisahkan, test harness untuk state/validasi, dan playtest Studio untuk perilaku fisik, pathfinding, serta multiplayer.
