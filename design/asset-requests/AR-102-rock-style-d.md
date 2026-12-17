# AR-102: Rock, ore and bedrock in Style D

- **Status:** superseded by S2 (see AR-120 to AR-124); delivered files stay in the game until replaced
- **Delivery (2026-12-16):** Rebuilt all 36 GLBs with `tools/asset-pipeline/blender/rock_style_d.py`. One surface each, 60–1,460 triangles, relative PNG links including a shared AR-100-derived stone atlas. Reimported and inspected Blender renders in `assets/models/tiles/model-preview.png` and subfolders. Band floors remain close in tone, and ore glint uses painted highlights and low roughness. Godot's dark overlay and web rendering remain untested.
- **Intended use:** Redo every block in assets/models/tiles (soft and hard rock, variants, ore vein, bedrock, stubs, bands, finds) as rough carved rock with moss and damp near the base, ore with a metallic glint. Same names and footprints.
- **Dimensions:** unchanged from the existing files of the same name (1 tile = 1 m); textures 1024 px square
- **Grid footprint:** unchanged
- **Perspective:** 3D model, viewed by orthographic camera at isometric angle (35 degrees down, 45 around); textures flat
- **Color palette:** design-bible §14 roles, muted and weathered; read design/art-direction-style-d.md first
- **Transparency:** as existing
- **File format:** .glb (models, metres, Y-up, origin bottom-centre) and .png sRGB (textures)
- **Deliver to:** assets/models/tiles/ (overwrite same names)
- **Variants / states:** as existing files
- **References (original only):** design/art-style-d/style-d-in-game-mockup.png and style-d-detailed.png; damp catacomb stone, candle-lit; no other games' assets
- **Notes:** Style D wave 1. Pipeline and approach: design/art-direction-style-d.md. Reuse textures from AR-100.
