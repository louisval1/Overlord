# AR-120: S2 texture library

- **Status:** delivered
- **Delivery note:** Revised both variants of hammered gold, cream wax, slate and plank timber, including slate normals. All 24 maps passed script checks. See design/art-s2/s2-texture-library-preview.png for 3×3 repeats and s2-texture-zoom.png for the mixed 6×6 floor and narrow halls. Keep wax to small patches. Godot lighting and gloss untested.
- **Intended use:** Shared painted seamless texture sets that every S2 model reuses.
- **Dimensions:** 1024 px square, tiling at 3x3, 2 variants each
- **Grid footprint:** unchanged
- **Perspective:** 3D model, orthographic isometric camera (35 degrees down, 45 around); textures flat
- **Color palette:** S2 saturated, warm and soft (design/art-direction-s2.md). Rock purple-slate, stone warm grey-lavender with golden mortar, floor blue-violet glossy slate, timber warm brown, red cloth, leather, gold metal, moss, wax drips.
- **Transparency:** as existing
- **File format:** .glb (metres, Y-up, origin bottom-centre) with one material and a painted albedo atlas (1024, shading baked in, brush texture visible), optional normal, constant roughness, metallic 0; textures .png sRGB
- **Deliver to:** assets/textures/s2/<material>_<variant>_albedo.png (+ _normal.png where it reads)
- **Variants / states:** as existing
- **References (original only):** design/art-s2/s2-stylised-painted-scene.png (rock edges, stone walls, arched doors, glossy floors) and s2-stylised-painted-characters.png
- **Notes:** Must land first: AR-121 to AR-124 and wave 2 reuse these. Wax only as small patches. Replaces the Style D version (wave 1, PRs 192-205); keep file names, footprints and node names so it drops in. Lessons from wave 1 in-game shots: check at game zoom, 6x6 mixed patch must read as one mass, floors must read lighter than the rock beside them without a colour cast, and one-tile-wide hallways must stay visible.
