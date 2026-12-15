# AR-030: Doors, Merrow Door and hidden-door frame

- **Status:** delivered
- **Priority:** P1. Needed by M4.5. Forecast art: made ahead of the code, so only stable designs; wiring into Godot is Claude's job.
- **Intended use:** P1. Doors block and open paths; the Merrow Door is the fixed starting entrance; hidden doors read as seamless rock until revealed.
- **Dimensions:** Door 1 m wide, 2.2 m tall, 0.15 m thick; Merrow Door frame 2 m wide, 2.6 m tall
- **Grid footprint:** 1 x 0 (edge)
- **Perspective:** 3D model, orthographic camera at isometric angle (about 35 degrees down, 45 degrees around); must read at all 4 rotations
- **Color palette:** AR-019 Undercroft palette (design-bible §14): wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (keep close, not orange), verdigris `#4F8A7B`, candle gold `#E0A84A` emissive only, Watch light `#CFE3F0` only on the Watch
- **Transparency:** none
- **File format:** glTF binary (.glb), one file per piece, metres, Y-up, origin bottom-centre of the footprint, facing -Z, under 1.8k triangles per piece, flat or simple gradient materials, built by a Blender 5.3 script in tools/asset-pipeline/blender/ (see AGENTS.md). Single Codex job, models only (no concept stage; style is approved by AR-019 to AR-023). Add model-preview.png.
- **Deliver to:** assets/models/doors/ ; script tools/asset-pipeline/blender/doors.py
- **Variants / states:** see Pieces
- **References (original only):** AR-019 to AR-023 style; damp brick catacombs, tallow candles, rope and rough timber. No other games' assets.
- **Notes:** No text or lettering. Original designs only. Branch `codex/ar-030-doors-and-entrances`. Set Status to `delivered` when done and note the file list.

## Pieces
Pieces: `door_closed`, `door_open`, `door_sealed` (heavy bar across), `merrow_door` (arched canal-water door, damp, verdigris stains), `hidden_door_frame_closed` (looks like rock/brick) and `hidden_door_frame_open`. Doors must match the AR-025 straight wall 1 m span and 2.6 m height.

## Delivery
`tools/asset-pipeline/blender/doors.py` generated `assets/models/doors/model-preview.png` and these GLBs in the same folder (triangles per piece).

- `door_closed.glb` 744
- `door_open.glb` 744
- `door_sealed.glb` 1,120
- `merrow_door.glb` 1,704
- `hidden_door_frame_closed.glb` 864
- `hidden_door_frame_open.glb` 612

The paired leaves together span 1 m × 2.2 m × 0.15 m including studs. The lintel reaches 2.6 m. Open leaves swing in opposite directions around the same edge origin.
