# AR-092: Fix Guildmaster's Table zone floor tile (remove yellow squiggles)

- **Status:** delivered
- **Delivery note:** Removed the contrasting floor chips and verified the furnished room and 6x6 grid in model-preview.png. Pivot, dimensions and 126 triangles unchanged.
- **Priority:** P1 (playtest bug, reported by Louis)
- **Intended use:** Replaces `assets/models/zones/table/floor_tile.glb`. In playtest the tiled floor shows small yellow/brass squiggle marks on every tile, which repeat visibly across a zone and read as noise or UI.
- **Dimensions:** 1 x 1 m, same as the existing tile
- **Grid footprint:** 1 x 1
- **Perspective:** 3D model, orthographic isometric camera
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E`, verdigris `#4F8A7B`, candle gold `#E0A84A` (interactive only). Watch light `#CFE3F0` only on Watch things.
- **Transparency:** n/a
- **File format:** .glb, same pivot, footprint, height and triangle budget as the current file
- **Deliver to:** `assets/models/zones/table/floor_tile.glb` (overwrite), plus updated `model-preview.png`
- **Variants / states:** One tile. Remove the baked brass details entirely, or reduce them to a single very subtle, low-contrast seam/joint line in soot black or wet slate that tiles seamlessly. No gold or yellow on the floor; gold is reserved for interactive things. Check a 6x6 tiled preview (add it to the preview sheet) so no pattern repeats noticeably.
- **References (original only):** AR-019, AR-025, the other zone floors in `assets/models/zones/*/floor_tile.glb` (kitchen, bunks) for the calm look wanted.
- **Notes:** Edit the generating script in `tools/asset-pipeline/blender/` and re-export; do not change anything else (walls stay as they are). Keep the file name so the game picks it up with no code change.
