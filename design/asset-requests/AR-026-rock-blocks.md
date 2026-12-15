# AR-026: Rock, ore and bedrock blocks (replaces AR-001)

- **Status:** delivered
- **Priority:** P1 (now). Needed by M1 map. Forecast art: made ahead of the code, so only stable designs; wiring into Godot is Claude's job.
- **Intended use:** P1. The base map's diggable blocks, in the brick-catacomb look. Rock kinds must be told apart at a glance at maximum zoom-out.
- **Dimensions:** Each block 1 x 1 m footprint, 1.5 m tall; rock stub (dug remains) 0.3 m tall
- **Grid footprint:** 1 x 1
- **Perspective:** 3D model, orthographic camera at isometric angle (about 35 degrees down, 45 degrees around); must read at all 4 rotations
- **Color palette:** AR-019 Undercroft palette (design-bible §14): wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (keep close, not orange), verdigris `#4F8A7B`, candle gold `#E0A84A` emissive only, Watch light `#CFE3F0` only on the Watch
- **Transparency:** none
- **File format:** glTF binary (.glb), one file per piece, metres, Y-up, origin bottom-centre of the footprint, facing -Z, under 1.8k triangles per piece, flat or simple gradient materials, built by a Blender 5.3 script in tools/asset-pipeline/blender/ (see AGENTS.md). Single Codex job, models only (no concept stage; style is approved by AR-019 to AR-023). Add model-preview.png.
- **Deliver to:** assets/models/tiles/ ; script tools/asset-pipeline/blender/rock_blocks.py
- **Variants / states:** see Pieces
- **References (original only):** AR-019 to AR-023 style; damp brick catacombs, tallow candles, rope and rough timber. No other games' assets.
- **Notes:** No text or lettering. Original designs only. Branch `codex/ar-026-rock-blocks`. Set Status to `delivered` when done and note the file list.

## Pieces
Pieces: `soft_rock_a`, `soft_rock_b` (two variants, tile without obvious repeats), `hard_rock` (darker, verdigris veins), `bedrock` (near-black, undiggable), `ore_vein` (gold glints, a rock block), `rock_stub`. Blocks must butt together with no gaps from any rotation. The dug floor tile is in AR-025, not here.

## Delivery
Built with `tools/asset-pipeline/blender/rock_blocks.py` in Blender 5.3.1.
`assets/models/tiles/` contains `model-preview.png` and these exports (triangles per piece).

| File | Triangles |
| --- | ---: |
| soft_rock_a.glb | 1,122 |
| soft_rock_b.glb | 902 |
| hard_rock.glb | 1,422 |
| bedrock.glb | 662 |
| ore_vein.glb | 1,382 |
| rock_stub.glb | 302 |
