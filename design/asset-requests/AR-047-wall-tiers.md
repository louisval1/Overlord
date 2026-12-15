# AR-047: Wall tiers (built and foundation)

- **Status:** on hold 2026-12-15 (Louis: game designer defines every wall and door variation first, including per-door control states; this list will be revised). Do not start.
- **Priority:** P1, high. Louis's wall tiers; the game thread is building them as data now with placeholders.
- **Intended use:** Four wall tiers by material, each as a built wall and a foundation (the unbuilt ghost). They are separate from the zone walls in AR-025: these are the player-built walls and barriers between areas. They must be told apart at a glance at far zoom by colour and texture, and must read as stronger tier by tier.
- **Dimensions:** One 1 m segment, 0.12 m thick (timber 0.1 m), 2.6 m tall. Corners 1.12 m per leg like AR-025. Foundation: a footing 1 m x 0.12 m x 0.15 m tall with 3 short stubs or stones up to 0.5 m
- **Grid footprint:** 1 x 0 edge, origin on the wall plane, bottom-centre of the segment, facing -Z
- **Perspective:** 3D model, orthographic camera at isometric angle (about 35 degrees down, 45 degrees around); must read at all 4 rotations
- **Color palette:** AR-019 Undercroft palette: wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (close, not orange), verdigris `#4F8A7B`, candle gold `#E0A84A` for emissive only; timber browns desaturated from brick red; iron near soot black. No Watch light
- **Transparency:** none
- **File format:** .glb, one file per piece, metres, Y-up, under 1.8k triangles per piece, flat or simple gradient materials, built by a Blender 5.3 script in tools/asset-pipeline/blender/; add model-preview.png of all four tiers side by side. Single Codex job, models only.
- **Deliver to:** `assets/models/walls/<tier>/`; script `tools/asset-pipeline/blender/wall_tiers.py`
- **Variants / states:** tiers `timber` (vertical plank palisade, rope ties, small gaps), `stone_rough` (dry-stacked rough fieldstone, uneven top, no mortar), `stone_mortared` (squared blocks, mortar lines, flat capstone; close to the AR-025 slate brick look but plain), `stone_vault` (heavy dressed slate blocks, iron banding, a thick cap, the strongest tier). Per tier: `wall_straight`, `wall_corner_outer`, `wall_corner_inner`, plus `foundation_straight`, `foundation_corner`. A straight segment must also have a `wall_end` cap piece for a wall that stops in open floor
- **References (original only):** palisades, dry-stone walls, cellar masonry, vault walls. No other games' assets
- **Notes:** No text. Segments must join seamlessly (courses and planks continue across joints) and fit AR-046 door frames on the same edge. Damaged and breached states are NOT part of this request. Branch `codex/wall-tiers`. Set Status to `delivered` with the file list and triangle counts.
