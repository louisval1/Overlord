# AR-103: Walls, posts and rubble in Style D

- **Status:** superseded by S2 (see AR-120 to AR-124); delivered files stay in the game until replaced
- **Delivery:** Rebuilt all 24 GLBs with shared AR-100 PNGs and one surface each (300–2,296 triangles). See both model-preview.png sheets and tools/asset-pipeline/blender/walls_style_d.py. Verified in Blender, including two-tile runs at 1.4 m, without a Godot/web test. Scars are surface overlays and may stand proud at grazing angles. Moss is vertex tint. BarrierView currently selects only straight and rubble walls.
- **Intended use:** Redo the four wall tiers (timber, brick, reinforced, vault) and their posts, rubble and damage states in assets/models/walls. Chipped caps, mortar, moss, wood grain. Tier must stay readable at a glance (timber < brick < reinforced < vault).
- **Dimensions:** unchanged from the existing files of the same name (1 tile = 1 m); textures 1024 px square
- **Grid footprint:** unchanged
- **Perspective:** 3D model, viewed by orthographic camera at isometric angle (35 degrees down, 45 around); textures flat
- **Color palette:** design-bible §14 roles, muted and weathered; read design/art-direction-style-d.md first
- **Transparency:** as existing
- **File format:** .glb (models, metres, Y-up, origin bottom-centre) and .png sRGB (textures)
- **Deliver to:** assets/models/walls/ (overwrite same names)
- **Variants / states:** as existing files
- **References (original only):** design/art-style-d/style-d-in-game-mockup.png and style-d-detailed.png; damp catacomb stone, candle-lit; no other games' assets
- **Notes:** Style D wave 1. Pipeline and approach: design/art-direction-style-d.md. Reuse textures from AR-100.
