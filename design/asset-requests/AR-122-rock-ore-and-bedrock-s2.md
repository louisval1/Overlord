# AR-122: Rock, ore and bedrock in S2

- **Status:** delivered
- **Ore revision:** `ore_vein.glb` now has branching gold seams painted into an embedded 1024² atlas and two small crystal clusters. Verified 632 triangles, one material, unchanged node and bounds. CPU preview `design/art-s2/ar-122-ore.png` shows visible repetition without rotation. Combined sheets still show the earlier ore. Rebuild with `s2_rock.py -- --ore-only`.
- **Delivery:** Rebuilt all 36 tile GLBs with `tools/asset-pipeline/blender/s2_rock.py` and AR-120 textures. Verified original nodes and bounds, one material, 60–1,460 triangles. Blender previews in `design/art-s2/ar-122-*.png`. Tall foreground rock partly hides narrow hall floors. Godot and web rendering untested.
- **Intended use:** Redo every block in assets/models/tiles: chunky purple-slate rock with lighter purple tops, moss at the base, ore veins with warm glinting gold, bedrock darker. Undug rock should read as one connected mass.
- **Dimensions:** as existing (1 x 1 x 1.5 m)
- **Grid footprint:** unchanged
- **Perspective:** 3D model, orthographic isometric camera (35 degrees down, 45 around); textures flat
- **Color palette:** S2 saturated, warm and soft (design/art-direction-s2.md). Variants within a narrow value range so neighbours blend; no brown/grey checkerboard.
- **Transparency:** as existing
- **File format:** .glb (metres, Y-up, origin bottom-centre) with one material and a painted albedo atlas (1024, shading baked in, brush texture visible), optional normal, constant roughness, metallic 0; textures .png sRGB
- **Deliver to:** assets/models/tiles/ (overwrite same names)
- **Variants / states:** as existing
- **References (original only):** design/art-s2/s2-stylised-painted-scene.png (rock edges, stone walls, arched doors, glossy floors) and s2-stylised-painted-characters.png
- **Notes:** One-wide ore vein must still read as ore, not a striped pillar. Replaces the Style D version (wave 1, PRs 192-205); keep file names, footprints and node names so it drops in. Lessons from wave 1 in-game shots: check at game zoom, 6x6 mixed patch must read as one mass, floors must read lighter than the rock beside them without a colour cast, and one-tile-wide hallways must stay visible.
