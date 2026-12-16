# AR-091: Prisoners, holding cells and interrogation props

- **Status:** delivered
- **Delivery:** 9 fittings with thumbnails, 9 static prisoner poses, 8 status icons and a room icon. Zone floor and 3 shared Bone Bunks wall modules in `assets/models/zones/holding_cells/`. Peak 1,764 triangles. See `assets/models/rooms/holding_cells/preview-sheet.png`. Run Blender 5.3 with `-b --factory-startup -P tools/asset-pipeline/blender/prisoner_kit.py -- first`, then repeat with `-- second`. Interrogated poses sit on the separate chair. Mount shackle_wall above floor level.
- **Priority:** P2
- **Intended use:** GDD capture and prisoners: holding cells, ransom, interrogate, recruit, double agents. Needs the cell furniture, prisoner states and status icons.
- **Dimensions:** Furniture 1 m grid; units 1.8 m
- **Grid footprint:** Cell room zone, 1 x 1 pieces
- **Perspective:** 3D model, orthographic isometric camera (icons 2D 64 px)
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things.
- **Transparency:** n/a
- **File format:** .glb and .png
- **Deliver to:** `assets/models/rooms/holding_cells/`, `assets/models/units/prisoners/`, `assets/ui/icons/prisoners/`
- **Variants / states:** Furniture: cell_bars_straight, cell_door, cell_door_open, straw_pallet, slop_bucket, shackle_wall, interrogation_chair, interrogation_table, ransom_ledger_desk (9). Prisoner generic units (burglar, watchman, visitor) x _held, _chained, _interrogated = 9. Icons: captured, ransom, interrogate, recruit, double_agent, escape_risk, released, executed (8). Room icon and zone floor/wall kit as AR-080 guardian rooms. Preview sheet.
- **References (original only):** existing assets in the same folders, `design/design-bible.md` §14, GDD §16. Original only.
- **Notes:** Dark but readable; no gore. Candle gold for interactive hotspots only.
