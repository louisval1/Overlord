# AR-097: Style D unit pilot (the Thug, rigged)

- **Status:** requested
- **Intended use:** Louis chose style D (detailed realistic). This pilot proves the look survives at game size before the Runner, Tinker, Burglar, Spy and Watch are made.
- **Dimensions:** about 1.8 m tall, 1 grid tile = 1 m
- **Grid footprint:** 1 × 1
- **Perspective:** 3D model, viewed by orthographic camera at isometric angle (about 35° down, 45° around)
- **Look:** the Thug in `design/unit-styles/style-d-detailed.png`: brick-red ragged hood and tabard, beard, cudgel, net, lit hooded lantern, leather belts. See also `design/unit-styles/style-d-in-game-mockup.png`.
- **Color palette:** design-bible §14; brick red dominant, candle gold lantern
- **Transparency:** none
- **File format:** .glb with a skeleton and painted PBR textures (base colour, normal, roughness), embedded
- **Budget (replaces the 2k-triangle, flat-material rule for this unit):** up to 8,000 triangles, one 1024 px texture set
- **Variants / states:** animation clips named `idle`, `walk`, `work` (cudgel strike), `carry`, `downed`, `bind`
- **Deliver to:** `assets/models/crew/thug.glb`; Blender script in `tools/asset-pipeline/blender/`; reuse the skeleton approach of `crew_runner.py`
- **Also deliver:** `design/unit-styles/thug-d-render.png`, a Blender render of the finished model from the game camera angle, shown both close up and at game size (about 60 px tall) on a dark slate floor
- **Notes:** Readability at game size comes first: keep big shapes and colour blocks clear, do not rely on fine detail. Original design only. Do not edit `src/` or `assets/data/`.
