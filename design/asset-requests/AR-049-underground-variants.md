# AR-049: Underground floor and rock variants (texture variety)

- **Status:** delivered
- **Priority:** P1. Louis: the underground outside zones reads as flat grey squares. Existing art is one uniform flagstone (`assets/models/zones/dug/floor_tile.glb`, AR-025) and two soft-rock variants (AR-026), which the game has not wired in yet; this adds variety so large dug areas and rock masses do not look tiled.
- **Intended use:** Corridor floor outside zones (dug cells) and the undug rock mass. The game picks variants per cell (random or by data), so every floor variant must sit seamlessly next to every other floor variant and to the AR-025 zone floor tiles, in any rotation. Mood: damp catacomb earth, wet stone, old bones and rubble, dark and low contrast so zones and furniture still pop.
- **Dimensions:** Floor 1 x 1 m, 0.1 m thick, top surface flat enough for crew and furniture (surface relief under 0.03 m). Rock blocks 1 x 1 m footprint, 1.5 m tall, exactly like AR-026
- **Grid footprint:** 1 x 1; origin bottom-centre, facing -Z
- **Perspective:** 3D model, orthographic camera at isometric angle (about 35 degrees down, 45 degrees around); read at all 4 rotations and from far zoom
- **Color palette:** AR-019 palette, dark: soot black `#1A1A1F` and wet slate `#2A2F36` base, a little desaturated brown (earth) mixed in, verdigris `#4F8A7B` only for damp sheen or moss streaks, bone white sparingly, candle gold only in ore. No brick red here. Keep value contrast between neighbouring variants low (they must blend) but surface detail clearly visible at the game's normal zoom
- **Transparency:** none
- **File format:** .glb, one file per piece, metres, Y-up, under 1.8k triangles (floors under 800), flat or simple gradient materials (small vertex-colour or baked-colour variation is fine), built by a Blender 5.3 script in tools/asset-pipeline/blender/; add model-preview.png showing a 6 x 6 mixed patch of the floors beside a mass of the rock blocks. Single Codex job, models only
- **Deliver to:** `assets/models/tiles/underground/`; script `tools/asset-pipeline/blender/underground_variants.py`
- **Variants / states:** Floors (6): `dug_floor_a` packed earth with pebbles, `dug_floor_b` cracked flagstone fragments in earth, `dug_floor_c` gravel and sand, `dug_floor_wet` shallow puddle with a faint verdigris sheen (puddle stays below 0.03 m deep), `dug_floor_rubble` loose stones (kept below 0.05 m so units can still walk over), `dug_floor_bones` a few scattered bones and a skull fragment, subtle. Rock (4): `soft_rock_c`, `soft_rock_d` (more varied surface than AR-026's a and b; same height and colour family), `soft_rock_dripping` (damp streaks and small stalactite nubs on the top and sides), `hard_rock_b` (second hard-rock variant with verdigris veins in a different pattern). Every rock block must butt against AR-026 blocks with no gaps and the same tint family
- **References (original only):** catacomb floors, cellar earth, wet limestone, cave ceilings; AR-026 rock blocks and AR-025 dug floor as the style baseline. No other games' assets
- **Notes:** No text. Do not change existing files. Branch `codex/underground-variants`. Set Status to `delivered` with the file list and triangle counts. Floors must not have a raised border or visible seam so a field of mixed cells reads as one continuous cave floor.

## Delivery

Built with `tools/asset-pipeline/blender/underground_variants.py` in Blender 5.3.1.
`assets/models/tiles/underground/` contains `model-preview.png` (6 × 6 mixed floor beside 12 rock blocks) and these verified exports.

| File | Triangles |
| --- | ---: |
| dug_floor_a.glb | 412 |
| dug_floor_b.glb | 284 |
| dug_floor_c.glb | 682 |
| dug_floor_wet.glb | 275 |
| dug_floor_rubble.glb | 355 |
| dug_floor_bones.glb | 350 |
| soft_rock_c.glb | 1032 |
| soft_rock_d.glb | 1337 |
| soft_rock_dripping.glb | 1293 |
| hard_rock_b.glb | 1148 |
