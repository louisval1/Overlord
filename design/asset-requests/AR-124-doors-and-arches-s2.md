# AR-124: Doors and arches in S2

- **Status:** delivered
- **Delivery note:** Rebuilt all 30 GLBs and both preview sheets with `s2_doors.py`. Verified original names and bounds, one material per mesh, shared 1024 sRGB `s2_doors.png` and 1,872 triangles maximum. No black vault top in CPU Cycles. Swung leaves can obscure openings from the hinge side. Godot lighting and AR-123 wall matching remain unchecked.
- **Intended use:** Redo all door tiers, the Merrow Door and the hidden-door frame in assets/models/doors: tall stone arches with chunky voussoirs, painted iron-banded doors with big rings, open and closed states.
- **Dimensions:** as existing
- **Grid footprint:** unchanged
- **Perspective:** 3D model, orthographic isometric camera (35 degrees down, 45 around); textures flat
- **Color palette:** S2 saturated, warm and soft (design/art-direction-s2.md). Door tier readable by colour and material; matches the walls of AR-123.
- **Transparency:** as existing
- **File format:** .glb (metres, Y-up, origin bottom-centre) with one material and a painted albedo atlas (1024, shading baked in, brush texture visible), optional normal, constant roughness, metallic 0; textures .png sRGB
- **Deliver to:** assets/models/doors/ (overwrite same names)
- **Variants / states:** as existing
- **References (original only):** design/art-s2/s2-stylised-painted-scene.png (rock edges, stone walls, arched doors, glossy floors) and s2-stylised-painted-characters.png
- **Notes:** Fix the black top patch seen on the Style D open vault door. Replaces the Style D version (wave 1, PRs 192-205); keep file names, footprints and node names so it drops in. Lessons from wave 1 in-game shots: check at game zoom, 6x6 mixed patch must read as one mass, floors must read lighter than the rock beside them without a colour cast, and one-tile-wide hallways must stay visible.
