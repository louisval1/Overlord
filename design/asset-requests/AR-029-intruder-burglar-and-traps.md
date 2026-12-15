# AR-029: Rival burglar and the first two traps

- **Status:** delivered
- **Priority:** P1 (after AR-028). Needed by M4.5. Forecast art: made ahead of the code, so only stable designs; wiring into Godot is Claude's job.
- **Intended use:** P1. The first intruder and the only two M4.5 traps (bell and net). Hostile figures must read as clearly different from the guild at a glance.
- **Dimensions:** Burglar uses the AR-028 skeleton; bell tripwire 1 m wide; net trap 1 x 1
- **Grid footprint:** 1 x 1 each
- **Perspective:** 3D model, orthographic camera at isometric angle (about 35 degrees down, 45 degrees around); must read at all 4 rotations
- **Color palette:** AR-019 Undercroft palette (design-bible §14): wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (keep close, not orange), verdigris `#4F8A7B`, candle gold `#E0A84A` emissive only, Watch light `#CFE3F0` only on the Watch
- **Transparency:** none
- **File format:** glTF binary (.glb), one file per piece, metres, Y-up, origin bottom-centre of the footprint, facing -Z, under 1.8k triangles per piece, flat or simple gradient materials, built by a Blender 5.3 script in tools/asset-pipeline/blender/ (see AGENTS.md). Single Codex job, models only (no concept stage; style is approved by AR-019 to AR-023). Add model-preview.png.
- **Deliver to:** assets/models/intruders/ and assets/models/traps/ ; scripts tools/asset-pipeline/blender/intruder_burglar.py and traps_m45.py
- **Variants / states:** see Pieces
- **References (original only):** AR-019 to AR-023 style; damp brick catacombs, tallow candles, rope and rough timber. No other games' assets.
- **Notes:** No text or lettering. Original designs only. Branch `codex/ar-029-intruder-burglar-and-traps`. Set Status to `delivered` when done and note the file list.

## Pieces
Pieces: `rival_burglar.glb` (rig and clips from AR-028 plus `sneak` and `captured`: bound, kneeling; colours: dark cloak, muted red scarf, no guild verdigris), `trap_bell_armed`, `trap_bell_sprung`, `trap_net_armed` (net coiled, hidden under straw), `trap_net_sprung` (net dropped, filling the tile). Needs AR-028 approved first (reuses its rig).

## Delivery

- `assets/models/intruders/` — `rival_burglar.glb` (1,714 triangles), `model-preview.png`.
- `assets/models/traps/` — `trap_bell_armed.glb` (616), `trap_bell_sprung.glb` (700), `trap_net_armed.glb` (1,312), `trap_net_sprung.glb` (1,312), `model-preview.png`.
- `tools/asset-pipeline/blender/` — `intruder_burglar.py`, `traps_m45.py`.
- Runner's 17 joints match. Exported clips include `build`, `captured`, `carry`, `dig`, `downed`, `idle`, `sleep`, `sneak`, `walk`.
