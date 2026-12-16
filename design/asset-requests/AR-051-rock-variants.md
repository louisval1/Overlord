# AR-051: Extra rock block variants (texture variety)

- **Status:** delivered
- **Priority:** P1. Louis: the underground outside zones reads as flat grey squares. Floor variety (earth, flagstone, wet, bones) is now covered by AR-050 (floor types, 3 tiles each). This request is ROCK ONLY: more block variants beside the two soft-rock blocks of AR-026, so big rock masses do not look tiled.
- **Intended use:** The undug rock mass. The game picks a variant per cell, so every rock block must butt against AR-026 blocks and each other in any rotation. Mood: damp catacomb earth, wet stone, old bones and rubble, dark and low contrast so zones and furniture still pop.
- **Dimensions:** Rock blocks 1 x 1 m footprint, 1.5 m tall, exactly like AR-026
- **Grid footprint:** 1 x 1; origin bottom-centre, facing -Z
- **Perspective:** 3D model, orthographic camera at isometric angle (about 35 degrees down, 45 degrees around); read at all 4 rotations and from far zoom
- **Color palette:** AR-019 palette, dark: soot black `#1A1A1F` and wet slate `#2A2F36` base, a little desaturated brown (earth) mixed in, verdigris `#4F8A7B` only for damp sheen or moss streaks, bone white sparingly, candle gold only in ore. No brick red here. Keep value contrast between neighbouring variants low (they must blend) but surface detail clearly visible at the game's normal zoom
- **Transparency:** none
- **File format:** .glb, one file per piece, metres, Y-up, under 1.8k triangles , flat or simple gradient materials (small vertex-colour or baked-colour variation is fine), built by a Blender 5.3 script in tools/asset-pipeline/blender/; add model-preview.png showing a mass of mixed rock blocks. Single Codex job, models only
- **Deliver to:** `assets/models/tiles/`; script `tools/asset-pipeline/blender/rock_variants.py`
- **Variants / states:** Four blocks: `soft_rock_c`, `soft_rock_d` (more varied surface than AR-026's a and b; same height and colour family), `soft_rock_dripping` (damp streaks and small stalactite nubs on top and sides), `hard_rock_b` (second hard-rock variant, verdigris veins in a different pattern). Blocks must butt against AR-026 blocks with no gaps and the same tint family
- **References (original only):** catacomb floors, cellar earth, wet limestone, cave ceilings; AR-026 rock blocks and AR-025 dug floor as the style baseline. No other games' assets
- **Notes:** No text. Do not change existing files. Branch `codex/rock-variants`. Set Status to `delivered` with the file list and triangle counts. 
- **Delivery:** `tools/asset-pipeline/blender/rock_variants.py` generated the following files under `assets/models/tiles/` with Blender 5.3.1. Exported triangle counts are `soft_rock_c.glb` (1,567), `soft_rock_d.glb` (1,517), `soft_rock_dripping.glb` (1,758) and `hard_rock_b.glb` (1,797). The mixed render is `rock_variants/model-preview.png` to preserve AR-026's preview.
