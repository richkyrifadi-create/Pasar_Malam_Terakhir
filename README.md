# Pasar Malam Terakhir

Game Roblox horror-survival berlatar pasar malam Indonesia yang terbengkalai.

> **Status:** Pre-production / persiapan prototype greybox  
> **Milestone aktif:** Prototype playable dengan lima sekring dan AI Pak Darto.

## Ringkasan
Pemain harus mencari lima sekring, memulihkan panel listrik utama, lalu melarikan diri sebelum subuh. Game mendukung solo maupun co-op 2–4 pemain. Ketegangan dibangun melalui atmosfer, audio, eksplorasi, persembunyian, dan pengejaran—bukan jumpscare.

## Pilar desain
1. Atmosfer pasar malam Indonesia yang familiar tetapi ditinggalkan.
2. Ketegangan terbaca melalui cue audio/visual yang adil.
3. Kerja sama dengan risiko ketika pemain berpencar.
4. Survival sederhana: cari sekring, sembunyi, atur napas, dan kabur.

## Mulai dari sini
- [Game Design Document](docs/GAME_DESIGN_DOCUMENT.md)
- [Story & Lore](docs/STORY_AND_LORE.md)
- [Gameplay Mechanics](docs/GAMEPLAY_MECHANICS.md)
- [Ghost AI Design](docs/GHOST_AI_DESIGN.md)
- [Map Design](docs/MAP_DESIGN.md)
- [Technical Architecture](docs/TECHNICAL_ARCHITECTURE.md)
- [Master Prompt](prompts/MASTER_PROMPT.md)
- [Roadmap](development/ROADMAP.md)
- [Task Tracker](development/TASK_TRACKER.md)
- [Testing Plan](development/TESTING.md)
- [Development Log](development/DEVELOPMENT_LOG.md)
- [Changelog](development/CHANGELOG.md)

## Tech direction
Roblox Studio, Luau, PathfindingService, server-authoritative gameplay, modular scripts, dan dukungan PC/mobile/tablet.

## Scope discipline
Bangun dan uji prototype inti terlebih dahulu. Jangan menambah dua hantu lain, polish besar, atau sistem kompleks sebelum loop utama terbukti stabil.

## Status implementasi
- **Phase A (greybox + fondasi script)** dibuat di [`game/`](game/README.md). Laporan: [PHASE_A_REPORT](development/phase-reports/PHASE_A_REPORT.md). **Playtest Studio: Not run.**
- **Phase B (objective loop: sekring, panel, gerbang, escape, HUD)**: [PHASE_B_REPORT](development/phase-reports/PHASE_B_REPORT.md). **Playtest Studio: Not run.**
- Cara kerja tim (Richky, Claude, GPT): [COLLABORATION.md](development/COLLABORATION.md).