# AR-027: Holding Cells room set

- **Status:** delivered

Delivery (2026-12-15) — `tools/asset-pipeline/blender/holding_cells.py` generated
`assets/models/rooms/holding_cells/model-preview.png` and these files alongside it (triangles):

- `cell_bars.glb` 752, `cell_door_open.glb` 996, `cell_door_closed.glb` 996
- `cot.glb` 824, `bucket.glb` 592, `shackles.glb` 1,304
- `floor_tile.glb` 468, `wall_straight.glb` 492
- `wall_corner_outer.glb` 996, `wall_corner_inner.glb` 996

Preview uses two 2 × 3 cells. To keep the jambs aligned when swapping doors,
place the open model 0.385 m inward (local +Z) from the closed model.

- **Priority:** P1. Needed by M4.5. Forecast art: made ahead of the code, so only stable designs; wiring into Godot is Claude's job.
- **Intended use:** P1. The only new room in M4.5: one captive per cell, so the set must show an empty and an occupied-looking cell.
- **Dimensions:** Cell bars 1 m wide, 2 m tall; cot 1 x 2; bucket 0.4 m; chain and shackle set
- **Grid footprint:** Room footprint 2 x 3 (confirm; only a footprint, cheap to change)
- **Perspective:** 3D model, orthographic camera at isometric angle (about 35 degrees down, 45 degrees around); must read at all 4 rotations
- **Color palette:** AR-019 Undercroft palette (design-bible §14): wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (keep close, not orange), verdigris `#4F8A7B`, candle gold `#E0A84A` emissive only, Watch light `#CFE3F0` only on the Watch
- **Transparency:** none
- **File format:** glTF binary (.glb), one file per piece, metres, Y-up, origin bottom-centre of the footprint, facing -Z, under 1.8k triangles per piece, flat or simple gradient materials, built by a Blender 5.3 script in tools/asset-pipeline/blender/ (see AGENTS.md). Single Codex job, models only (no concept stage; style is approved by AR-019 to AR-023). Add model-preview.png.
- **Deliver to:** assets/models/rooms/holding_cells/ ; script tools/asset-pipeline/blender/holding_cells.py
- **Variants / states:** see Pieces
- **References (original only):** AR-019 to AR-023 style; damp brick catacombs, tallow candles, rope and rough timber. No other games' assets.
- **Notes:** No text or lettering. Original designs only. Branch `codex/ar-027-holding-cells`. Set Status to `delivered` when done and note the file list.

## Pieces
Pieces: `cell_bars` (1 tile wall segment, bars, with `cell_door_open` and `cell_door_closed` variants), `cot`, `bucket`, `shackles` (wall-mounted), `floor_tile` (damp straw-flecked slate), `wall_straight`, `wall_corner_outer`, `wall_corner_inner` (match AR-025 wall dimensions: 1 m long, 0.12 m thick, 2.6 m tall).
