# PrismCitadel 3D 057 — Architectural Gemstone Brick Breaker

**Quiz 4 — Mobile Application Development (Flutter)**  
**Student:** Samiya (`FA24-BCS-057`)  
**Package:** `prism_citadel_breaker_057` (`pk.edu.comsats.fa24bcs057.prism_citadel_breaker_057`)  
**Theme:** Light Luxury Architectural Gemstone 3D Tabletop

---

## Overview

**PrismCitadel 3D 057** is a commercial-grade 2D brick-breaker ball shooting game crafted in Flutter with a bespoke **3D-style architectural gemstone tabletop aesthetic** rendered at 60 FPS using custom `CustomPainter` shaders, ambient occlusion shadows, extruded bevel masonry, directional top-left sunlight highlights, and tactile particle physics.

Instead of a dark arcade look, PrismCitadel 3D embraces warm **Alabaster Marble (`#F7F3EB`)**, **Crisp Ivory (`#FFFFFF`)**, **Deep Royal Teal (`#0E4D4E`)**, **Sculpted Coral-Ruby (`#E05263`)**, **Sunlit Topaz Gold (`#E5A93B`)**, **Royal Amethyst (`#7C5CBF`)**, and **Botanical Jade (`#2E8B6E`)**.

---

## Visual Showcase

<table>
  <tr>
    <td align="center"><b>01. Citadel Home</b></td>
    <td align="center"><b>02. 12-Chapter Map</b></td>
    <td align="center"><b>03. Wall-Bounce Aiming</b></td>
  </tr>
  <tr>
    <td align="center"><img src="Screenshots/01_citadel_home_screen.png" width="240" alt="Citadel Home Screen" /></td>
    <td align="center"><img src="Screenshots/02_stage_selection_map.png" width="240" alt="12-Chapter Stage Selection Map" /></td>
    <td align="center"><img src="Screenshots/03_aiming_prism_sightline.png" width="240" alt="Aiming Brass Wall-Bounce Sightline" /></td>
  </tr>
  <tr>
    <td align="center"><b>04. Multi-Ball & Power-Ups</b></td>
    <td align="center"><b>05. Endless Citadel Mode</b></td>
    <td align="center"><b>06. Stage Victory Rewards</b></td>
  </tr>
  <tr>
    <td align="center"><img src="Screenshots/04_multiball_destruction_powerups.png" width="240" alt="Multi-Ball Destruction and Prism Beams" /></td>
    <td align="center"><img src="Screenshots/05_endless_citadel_mode.png" width="240" alt="Endless Citadel Wave 6 with Solar 2x" /></td>
    <td align="center"><img src="Screenshots/06_stage_victory_rewards.png" width="240" alt="Stage Victory 3 Gold Stars Overlay" /></td>
  </tr>
</table>

<p align="center">
  <b>07. Trophy Room & Career Honors</b><br/>
  <img src="Screenshots/07_settings_and_trophies.png" width="240" alt="Trophy Room and Achievements" />
</p>

---

## Implemented Features

1. **Sculpted 3D-Style Visuals & Effects (`CitadelBoardPainter`)**
   - Every brick renders as an elevated 3D gemstone tile with soft marble ambient occlusion shadow, 7px extruded bevel base, directional top-left gloss sheen, inner chamfered facet frame, fracture crack lines on damage, and hit impact flash.
   - Metallic **Pearl & Rose-Gold 3D Spheres** with radial specular lighting, ground drop shadows, and translucent prism trails.
   - Real-time **Dotted Brass Precision Sightline** with accurate wall-ricochet reflection preview.
   - Tactile visual FX: faceted diamond gemstone shards with gravity, expanding radial gold/ruby burst rings, horizontal emerald & vertical amethyst prism beams, and floating combo/score callouts.
2. **60 FPS Physics & Core Gameplay Engine (`CitadelPhysicsController`)**
   - Sub-stepped circle-vs-AABB collision detection and axis-normal reflection (eliminating fast-ball tunneling even at 2× speed).
   - Safe aim angle clamping, anti-stall vertical velocity correction, staggered multi-ball stream launching, and dynamic next-turn pedestal repositioning at the first returned sphere.
3. **12 Handcrafted Campaign Chapters + Endless Citadel Mode (`CitadelStages`)**
   - 12 architectural formations: *Alabaster Gate*, *Sunburst Pyramid*, *Emerald Courtyard*, *Crown Diamond*, *Twin Bastions*, *Mosaic Lattice*, *Amethyst Spire*, *Jade Colonnade*, *Ruby Sanctum*, *Gilded Rotunda*, *Obsidian Vault*, and *Royal Citadel*.
   - **Endless Citadel** mode with infinitely escalating gemstone waves, high-HP armored pillars, and guaranteed `+1` sphere pickups.
4. **Multi-Ball System, On-Board Power-Ups & Tactical HUD Relics**
   - **+1 Jade Sphere Pickups:** Permanently grow your sphere volley size mid-run.
   - **Horizontal & Vertical Prism Beams:** Sweep full rows/columns on impact.
   - **Ruby 3×3 Detonator:** Explosive coral-ruby blast wave chaining into adjacent tiles.
   - **HUD Relics:** **Solar 2× Strike** (double damage), **+5 Volley Surge**, **Earth Tremor** (seismic lowest-row shatter), plus **Recall Spheres** and **2× Turbo Speed**.
5. **Native Android SoundPool + MediaPlayer Audio Engine**
   - 7 custom bundled WAV assets in `assets/audio/` (`bgm.wav`, `shoot.wav`, `bounce.wav`, `break.wav`, `powerup.wav`, `victory.wav`, `gameover.wav`) driven via `MethodChannel('prism_citadel_057/audio')` in `MainActivity.kt` with graceful `SystemSound` + `HapticFeedback` fallback.
6. **Persistent Local Storage & Trophy Room (`CitadelPersistence`)**
   - Powered by `SharedPreferences` and `flutter_riverpod`, persisting unlocked chapters, 1–3 star stage ratings, per-stage & global high scores, Endless records, audio/aim settings, career stats, and 8 unlockable Trophies.
7. **Complete Multi-Screen Navigation**
   - `CitadelHomeView` • `CitadelLevelsView` • `CitadelArenaView` • `CitadelTrophiesView` • `CitadelGuideView` • `CitadelSettingsView`.

---

## Project Architecture

```text
Quiz 4/
├── android/app/src/main/kotlin/.../MainActivity.kt   # Native SoundPool + MediaPlayer audio bridge
├── assets/audio/                                     # 7 bundled WAV SFX & ambient BGM tracks
├── lib/
│   ├── core/
│   │   ├── citadel_audio_engine.dart                 # MethodChannel audio controller & fallbacks
│   │   └── citadel_palette.dart                      # Light Luxury Marble & Gemstone design system
│   ├── data/
│   │   ├── citadel_models.dart                       # Brick, Sphere, Particle, Stage, Trophy & Save models
│   │   ├── citadel_persistence.dart                  # SharedPreferences & Riverpod profile notifier
│   │   └── citadel_stages.dart                       # 12 Campaign Chapters + Endless wave generator
│   ├── engine/
│   │   └── citadel_physics_controller.dart           # 60fps physics, raycast aiming, relics & scoring
│   ├── screens/
│   │   ├── citadel_home_view.dart                    # Home screen with 3D prism crest & live stats
│   │   ├── citadel_levels_view.dart                  # 12-chapter architectural grid with star ratings
│   │   ├── citadel_arena_view.dart                   # Live 3D tabletop gameplay, HUD & overlays
│   │   ├── citadel_trophies_view.dart                # 8 unlockable achievements & career honors
│   │   ├── citadel_guide_view.dart                   # Illustrated How-to-Play with 3D gem previews
│   │   └── citadel_settings_view.dart                # Audio, haptics, reflection toggle & reset save
│   ├── widgets/
│   │   ├── citadel_board_painter.dart                # 3D-style CustomPainter board, gems, spheres & FX
│   │   └── citadel_ui_components.dart                # 3D Prism Crest, Marble Cards & Bevel Buttons
│   └── main.dart
├── Screenshots/                                      # 7 crisp 860×1800 verification screenshots
└── test/
    └── prism_citadel_057_test.dart                   # Comprehensive physics, storage & widget test suite
```

---

## Running & Testing

```bash
flutter pub get --offline
flutter test --no-pub -r expanded
flutter run
```
