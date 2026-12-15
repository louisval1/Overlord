# AR-035: The Long Table set

- **Status:** delivered
- **Delivery:** Built with `tools/asset-pipeline/blender/long_table.py` in Blender 5.3. Files in `assets/models/rooms/long_table/` include `model-preview.png` and the following models (exported triangles).
  - `long_table.glb` (1,312), `chair_plain.glb` (336), `run_board.glb` (856), `lantern_stand.glb` (576)
  - `floor_tile.glb` (140), `wall_straight.glb` (492), `wall_corner_outer.glb` (996), `wall_corner_inner.glb` (996)
- **Priority:** P2 (queued). Needed by M7. Forecast art: made ahead of the code, so only stable designs; wiring into Godot is Claude's job.
- **Intended use:** P2. Sends supply runs: planning table with run cards.
- **Dimensions:** Long table 3 x 1; chair 1 x 1; run-board 2 x 0 (wall); lantern stand 1 x 1
- **Grid footprint:** 1 m grid
- **Perspective:** 3D model, orthographic camera at isometric angle (about 35 degrees down, 45 degrees around); must read at all 4 rotations
- **Color palette:** AR-019 Undercroft palette (design-bible §14): wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (keep close, not orange), verdigris `#4F8A7B`, candle gold `#E0A84A` emissive only, Watch light `#CFE3F0` only on the Watch
- **Transparency:** none
- **File format:** glTF binary (.glb), one file per piece, metres, Y-up, origin bottom-centre of the footprint, facing -Z, under 1.8k triangles per piece, flat or simple gradient materials, built by a Blender 5.3 script in tools/asset-pipeline/blender/ (see AGENTS.md). Single Codex job, models only (no concept stage; style is approved by AR-019 to AR-023). Add model-preview.png.
- **Deliver to:** assets/models/rooms/long_table/ ; script tools/asset-pipeline/blender/long_table.py
- **Variants / states:** see Pieces
- **References (original only):** AR-019 to AR-023 style; damp brick catacombs, tallow candles, rope and rough timber. No other games' assets.
- **Notes:** No text or lettering. Original designs only. Branch `codex/ar-035-long-table`. Set Status to `delivered` when done and note the file list.

## Pieces
Pieces: `long_table`, `chair_plain`, `run_board`, `lantern_stand`, `floor_tile`, `wall_straight`, `wall_corner_outer`, `wall_corner_inner`.
