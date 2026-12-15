# AR-034: Watchers' Nook set

- **Status:** delivered
- **Priority:** P2 (queued). Needed by M5. Forecast art: made ahead of the code, so only stable designs; wiring into Godot is Claude's job.
- **Intended use:** P2. Lookout post: see intruders, add warning time, rally flag.
- **Dimensions:** Lookout stool 1 x 1; spyglass stand 1 x 1; signal bell post 1 x 1; rally flag pole 1 x 1
- **Grid footprint:** 1 m grid
- **Perspective:** 3D model, orthographic camera at isometric angle (about 35 degrees down, 45 degrees around); must read at all 4 rotations
- **Color palette:** AR-019 Undercroft palette (design-bible §14): wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (keep close, not orange), verdigris `#4F8A7B`, candle gold `#E0A84A` emissive only, Watch light `#CFE3F0` only on the Watch
- **Transparency:** none
- **File format:** glTF binary (.glb), one file per piece, metres, Y-up, origin bottom-centre of the footprint, facing -Z, under 1.8k triangles per piece, flat or simple gradient materials, built by a Blender 5.3 script in tools/asset-pipeline/blender/ (see AGENTS.md). Single Codex job, models only (no concept stage; style is approved by AR-019 to AR-023). Add model-preview.png.
- **Deliver to:** assets/models/rooms/watchers_nook/ ; script tools/asset-pipeline/blender/watchers_nook.py
- **Variants / states:** see Pieces
- **References (original only):** AR-019 to AR-023 style; damp brick catacombs, tallow candles, rope and rough timber. No other games' assets.
- **Notes:** No text or lettering. Original designs only. Branch `codex/ar-034-watchers-nook`. Set Status to `delivered` when done and note the file list.

## Pieces
Pieces: `lookout_stool`, `spyglass_stand`, `bell_post`, `rally_flag`, `floor_tile`, `wall_straight`, `wall_corner_outer`, `wall_corner_inner`.

## Delivery
Built with `tools/asset-pipeline/blender/watchers_nook.py` in Blender 5.3.
`assets/models/rooms/watchers_nook/` contains `model-preview.png` and these GLBs
(triangle counts verified from exported indices).

- `lookout_stool.glb` — 724
- `spyglass_stand.glb` — 896
- `bell_post.glb` — 984
- `rally_flag.glb` — 700
- `floor_tile.glb` — 180
- `wall_straight.glb` — 548
- `wall_corner_outer.glb` — 1,108
- `wall_corner_inner.glb` — 1,108
