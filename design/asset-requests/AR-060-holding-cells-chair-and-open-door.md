# AR-060: Holding Cells: interrogation chair model and wiring pieces

- **Status:** delivered
- **Priority:** P2
- **Intended use:** The Interrogation Chair piece currently reuses the shackles model as a placeholder. Also wanted: the already delivered cell_bars, cell_door_open and wall pieces from AR-027 are not wired yet (Claude will wire them; no new art needed for those).
- **Pieces:** `interrogation_chair` (1x1, rough timber chair with straps, candle gold accent), plus a 128 px icon for each Holding Cells piece if the Slop Bucket and Cell Door renders look weak.
- **Format / deliver to:** glb, same rules as AR-027, `assets/models/rooms/holding_cells/interrogation_chair.glb`.
- **Notes:** Original designs only, Undercroft palette (AR-019).

Delivery (2026-12-15) - Blender script `tools/asset-pipeline/blender/interrogation_chair.py` produced `interrogation_chair.glb` (1,312 triangles) and `interrogation_chair-preview.png` in the Holding Cells folder. ImageGen concept saved alongside as `interrogation_chair_concept.png`. Godot wiring remains with Claude.
