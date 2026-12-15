# AR-025: Zone furniture footprints, tileable floors and variants

- **Status:** requested (waiting on Louis approving the zones design: `design/zones-and-furniture.md`)
- **Intended use:** Rooms become painted zones of any size; furniture is placed piece by piece inside. Pieces must snap to the 1 m grid and rotate in 90 degree steps; floors must tile at any size (today floors are stretched, which breaks).
- **Dimensions:** metres, 1 tile = 1 m
- **Grid footprint:** bunk 1x2, map_table 2x1, hearth 2x1, trestle_table 2x1, bench 2x1, oil_tank 2x2, appraisal_cage 2x1, and 1x1 for chair, footlocker, candle_shelf, wall_map, portrait, hand_pump, oil_drum_rack, chest_closed, crate_sacks
- **Perspective:** 3D model, viewed by orthographic camera at isometric angle
- **Color palette:** Undercroft palette (design-bible)
- **Transparency:** none
- **File format:** .glb, Y-up, origin at the footprint's bottom centre so rotation by 90 degrees stays on the grid; one file per piece
- **Deliver to:** `assets/models/rooms/<zone>/`
- **Variants / states:** (1) confirm or fix footprints and pivots of the existing pieces above; (2) a tileable 1x1 floor per zone type (five) with matching straight-wall and corner 1 m pieces; (3) second bunk skin (bunk_b), kitchen stool 1x1, small oil tank 1x1 (cheap early option); (4) bench and trestle_table that line up edge to edge
- **References (original only):** thieves'-guild cellar, tallow-lit barracks
- **Notes:** Keep the existing models' look; this is mostly footprint and pivot cleanup plus tileable floors.
