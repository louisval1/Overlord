# AR-123: Walls, posts and rubble in S2

- **Status:** delivered
- **Delivery note:** Rebuilt all 24 GLBs with one shared painted 1024 atlas. Verified names and bounds against Git. Blender previews include a 6×6 layout on proxy tiles. At 35°, the 1.4 m foreground wall obscures most of the one-tile passage floor. Godot review pending.
- **Intended use:** Redo the four wall tiers (timber, brick, reinforced, vault), posts, rubble in assets/models/walls: chunky bevelled stone blocks with golden mortar for the stone tiers, warm painted timber, a clear tier ladder at a glance.
- **Dimensions:** as existing
- **Grid footprint:** unchanged
- **Perspective:** 3D model, orthographic isometric camera (35 degrees down, 45 around); textures flat
- **Color palette:** S2 saturated, warm and soft (design/art-direction-s2.md). Tier readable by colour and material: timber warm brown, brick warm red, reinforced grey-lavender with iron, vault dark with gold trim.
- **Transparency:** as existing
- **File format:** .glb (metres, Y-up, origin bottom-centre) with one material and a painted albedo atlas (1024, shading baked in, brush texture visible), optional normal, constant roughness, metallic 0; textures .png sRGB
- **Deliver to:** assets/models/walls/ (overwrite same names)
- **Variants / states:** as existing
- **References (original only):** design/art-s2/s2-stylised-painted-scene.png (rock edges, stone walls, arched doors, glossy floors) and s2-stylised-painted-characters.png
- **Notes:** Keep damage states loaded by the game (intact and rubble). Replaces the Style D version (wave 1, PRs 192-205); keep file names, footprints and node names so it drops in. Lessons from wave 1 in-game shots: check at game zoom, 6x6 mixed patch must read as one mass, floors must read lighter than the rock beside them without a colour cast, and one-tile-wide hallways must stay visible.
