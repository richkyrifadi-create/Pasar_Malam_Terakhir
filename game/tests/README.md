# Tes otomatis (logika murni)

Tes ini menguji modul yang **tidak** memakai API Roblox: `ObjectiveRules`, `FuseSelection`, `EnemyRules`, `QueueRules`, dan `LaunchFlow`. `LaunchFlow` diuji sebagai alur lengkap (integrasi) dengan dependensi palsu untuk reserve, MemoryStore, dan teleport. `QueueServiceCapacity` memuat `QueueService` Lobby asli dengan API Roblox palsu dari `LobbyHarness.luau` (kapasitas zona, pesan penuh, ExitPoint hilang, pindah ke zona penuh).
Isinya aturan validasi sekring dan panel, alur objektif, kondisi menang, anti-teleport, dan pemilihan titik sekring.
Tes ini **bukan** pengganti playtest Roblox Studio.

## Menjalankan
```bash
cd game/tools/luaurun && cargo build --release      # sekali saja; butuh Rust
cd ../..                                            # kembali ke folder game/
for f in tests/*.spec.luau; do tools/luaurun/target/release/luaurun "$f" . || exit 1; done
```
`luaurun` adalah runner Luau kecil (crate `mlua` dengan Luau bawaan). Runner ini menyediakan fungsi global `load_module(path)`.
