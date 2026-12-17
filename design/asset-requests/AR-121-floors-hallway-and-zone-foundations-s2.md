# AR-121: Floors, hallway and zone foundations in S2

- **Status:** delivered
- **Intended use:** Redo every floor type in assets/models/floors, hallway surfaces and zone foundation tiles: glossy blue-violet slate with soft chunky tiles, painted wear, candle-reflection friendly (smooth, lighter value than the rock).
- **Dimensions:** as existing
- **Grid footprint:** unchanged
- **Perspective:** 3D model, orthographic isometric camera (35 degrees down, 45 around); textures flat
- **Color palette:** S2 saturated, warm and soft (design/art-direction-s2.md). Floors a little lighter than neighbouring rock; zone floors keep distinct hues per room type.
- **Transparency:** as existing
- **File format:** .glb (metres, Y-up, origin bottom-centre) with one material and a painted albedo atlas (1024, shading baked in, brush texture visible), optional normal, constant roughness, metallic 0; textures .png sRGB
- **Deliver to:** assets/models/floors/, hallway/, zones/ (overwrite same names)
- **Variants / states:** as existing
- **References (original only):** design/art-s2/s2-stylised-painted-scene.png (rock edges, stone walls, arched doors, glossy floors) and s2-stylised-painted-characters.png
- **Notes:** Dug floor tile is the most-seen asset; make a/b/c variants close in tone. Replaces the Style D version (wave 1, PRs 192-205); keep file names, footprints and node names so it drops in. Lessons from wave 1 in-game shots: check at game zoom, 6x6 mixed patch must read as one mass, floors must read lighter than the rock beside them without a colour cast, and one-tile-wide hallways must stay visible.
- **Delivery:** Rebuilt 70 GLBs from AR-120 paint with s2_floors.py. Verified nodes, bounds and one material per model. Rendered 21 previews and checked a mixed 6x6 patch and one-wide hall against proxy rock in Blender. Godot lighting and import untested.
