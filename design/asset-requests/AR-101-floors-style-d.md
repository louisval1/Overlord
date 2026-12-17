# AR-101: Floors, hallway and zone foundations in Style D

- **Status:** superseded by S2 (see AR-120 to AR-124); delivered files stay in the game until replaced
- **Delivery note (2026-12-16)** — Rebuilt all 70 GLBs with shared AR-100 PNGs and 21 labelled previews. Original geometry and node names retained. Palette slots merged into vertex colours with one surface per mesh, retaining separate emissive flames. Some repeated grout and faceted hallway silhouettes remain visible. Verified in Blender 5.3 only. Godot web lighting and import remain unchecked.
- **Intended use:** Redo the 7 floor types in assets/models/floors, the hallway surfaces and zone foundation tiles as detailed wet glossy tiles with grout, chips and grime. Keep file names, footprints and glb structure identical so they drop in.
- **Dimensions:** unchanged from the existing files of the same name (1 tile = 1 m); textures 1024 px square
- **Grid footprint:** unchanged
- **Perspective:** 3D model, viewed by orthographic camera at isometric angle (35 degrees down, 45 around); textures flat
- **Color palette:** design-bible §14 roles, muted and weathered; read design/art-direction-style-d.md first
- **Transparency:** as existing
- **File format:** .glb (models, metres, Y-up, origin bottom-centre) and .png sRGB (textures)
- **Deliver to:** assets/models/floors/ assets/models/hallway/ assets/models/zones/ (overwrite same names)
- **Variants / states:** as existing files
- **References (original only):** design/art-style-d/style-d-in-game-mockup.png and style-d-detailed.png; damp catacomb stone, candle-lit; no other games' assets
- **Notes:** Style D wave 1. Pipeline and approach: design/art-direction-style-d.md. Reuse textures from AR-100.
