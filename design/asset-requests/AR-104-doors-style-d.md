# AR-104: Doors and arches in Style D

- **Status:** superseded by S2 (see AR-120 to AR-124); delivered files stay in the game until replaced
- **Delivery note:** Rebuilt 30 GLBs with `doors_style_d.py` and rendered both labelled previews. Verified original bounds, node and mesh names, and relative AR-100 PNG paths. Shared textures use up to five material surfaces instead of one atlas. Merrow peaks at 3,072 triangles. A swung leaf can obscure the opening from the hinge side. Blender review only, pending Godot lighting and web performance checks.
- **Intended use:** Redo all door tiers, the Merrow Door and the hidden-door frame in assets/models/doors as iron-banded timber and stone arches like the mockup. Same names, open and closed states, footprints.
- **Dimensions:** unchanged from the existing files of the same name (1 tile = 1 m); textures 1024 px square
- **Grid footprint:** unchanged
- **Perspective:** 3D model, viewed by orthographic camera at isometric angle (35 degrees down, 45 around); textures flat
- **Color palette:** design-bible §14 roles, muted and weathered; read design/art-direction-style-d.md first
- **Transparency:** as existing
- **File format:** .glb (models, metres, Y-up, origin bottom-centre) and .png sRGB (textures)
- **Deliver to:** assets/models/doors/ (overwrite same names)
- **Variants / states:** as existing files
- **References (original only):** design/art-style-d/style-d-in-game-mockup.png and style-d-detailed.png; damp catacomb stone, candle-lit; no other games' assets
- **Notes:** Style D wave 1. Pipeline and approach: design/art-direction-style-d.md. Reuse textures from AR-100.
