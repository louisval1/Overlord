# AR-033: Cartographer's Crypt set

- **Status:** delivered
- **Priority:** P2 (queued; run after the P1 jobs). Needed by M5. Forecast art: made ahead of the code, so only stable designs; wiring into Godot is Claude's job.
- **Intended use:** P2. Where Tinkers make research. A cartographer's workroom in a crypt.
- **Dimensions:** Drafting desk 2 x 1; map chest 1 x 1; instrument shelf 1 x 1; globe or orrery 1 x 1
- **Grid footprint:** Pieces sized for free-form zones (AR-025 rules); 1 m grid
- **Perspective:** 3D model, orthographic camera at isometric angle (about 35 degrees down, 45 degrees around); must read at all 4 rotations
- **Color palette:** AR-019 Undercroft palette (design-bible §14): wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (keep close, not orange), verdigris `#4F8A7B`, candle gold `#E0A84A` emissive only, Watch light `#CFE3F0` only on the Watch
- **Transparency:** none
- **File format:** glTF binary (.glb), one file per piece, metres, Y-up, origin bottom-centre of the footprint, facing -Z, under 1.8k triangles per piece, flat or simple gradient materials, built by a Blender 5.3 script in tools/asset-pipeline/blender/ (see AGENTS.md). Single Codex job, models only (no concept stage; style is approved by AR-019 to AR-023). Add model-preview.png.
- **Deliver to:** assets/models/rooms/cartographers_crypt/ ; script tools/asset-pipeline/blender/cartographers_crypt.py
- **Variants / states:** see Pieces
- **References (original only):** AR-019 to AR-023 style; damp brick catacombs, tallow candles, rope and rough timber. No other games' assets.
- **Notes:** No text or lettering. Original designs only. Branch `codex/ar-033-cartographers-crypt`. Set Status to `delivered` when done and note the file list.

## Pieces
Pieces: `drafting_desk`, `map_chest`, `instrument_shelf`, `orrery`, `floor_tile`, `wall_straight`, `wall_corner_outer`, `wall_corner_inner` (match AR-025 dimensions).

## Delivery — 2026-12-15

Built with Blender 5.3 using `tools/asset-pipeline/blender/cartographers_crypt.py` on `codex/cartographers-crypt`. Git could not create the requested branch in the shared worktree. Verified exported bounds and triangle counts, including the separate candle flames.

`assets/models/rooms/cartographers_crypt/` contains `model-preview.png` and the following models.

| File | Triangles |
|---|---:|
| drafting_desk.glb | 1,248 |
| map_chest.glb | 1,484 |
| instrument_shelf.glb | 1,508 |
| orrery.glb | 1,676 |
| floor_tile.glb | 126 |
| wall_straight.glb | 676 |
| wall_corner_outer.glb | 1,364 |
| wall_corner_inner.glb | 1,364 |
