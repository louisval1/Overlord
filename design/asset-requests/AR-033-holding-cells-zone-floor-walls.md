# AR-033: Holding Cells zone: tileable floor and walls

- **Status:** requested
- **Intended use:** The floor and wall set for the Holding Cells zone (a zone type: painted at any size, at least 2 × 2, furniture placed inside; see `/tmp/ref/zones-and-furniture.md` and `design/m45-intruders-and-command.md` section 8). Must read as damp ossuary cells: cold, bare, iron and bone, clearly not a bedroom. Tileable so any zone size works without stretching.
- **Dimensions:** Floor tile 1.0 × 1.0 m, 0.1 m thick (tileable on all four edges; 2 variants that mix without a visible pattern); straight wall piece 1.0 m long, 2.6 m tall, 0.2 m thick (the 0.12 m overhang rule from AR-019 applies to corners); vaulted corner 1.0 m per side, 2.6 m tall; wall piece with an iron-barred window 1.0 m
- **Grid footprint:** 1 × 1 tile per floor tile and per wall segment
- **Perspective:** 3D model, viewed by orthographic camera at isometric angle (≈35° down, 45° around)
- **Color palette:** wet slate `#2A2F36` flagstone and ribs; soot black `#1A1A1F` joints and shadow; brick red `#8A3B2E` a few brick infill courses; verdigris `#4F8A7B` iron rust and damp streaks; candle gold `#E0A84A` NOT used except one small wall-sconce candle; Watch light `#CFE3F0` NOT used
- **Transparency:** none
- **File format:** .glb (one file per piece)
- **Deliver to:** `assets/models/rooms/holding_cells/` (`floor_1x1_a.glb`, `floor_1x1_b.glb`, `wall_straight.glb`, `wall_window.glb`, `wall_corner.glb`); preview `model-preview.png`; concept sheet `assets/concept/rooms/holding_cells/concept-sheet.png`; script `tools/asset-pipeline/blender/holding_cells.py`
- **Variants / states:** floor: clean and stained (damp patches) variant of each tile; wall_corner usable on any of the four corners of a zone; wall pieces rotate in 90 degree steps with centred pivot
- **References (original only):** catacomb cells, ossuary vaults, medieval gaol undercrofts, iron-banded stone. Match the Undercroft style fixed by AR-019
- **Notes:** No text. Low-poly, under 600 triangles per tile and 1.4k per wall piece, flat or simple gradient materials. Must tile with the floor of AR-019 to AR-023 rooms without a colour jump at a shared edge (slightly colder and darker is welcome). Origin bottom-centre, facing -Z, metres. This is the same tileable-floor approach the zones request asks for every zone type; follow its conventions if they differ.
