# AR-100: Style D texture library

- **Status:** approved (Claude review 2026-12-17: seamless, fits Style D. Use wax only as small patches; metal b is mustard, prefer metal a for iron; moss_damp b reads as brick, use moss_damp a for moss; flagstone is a regular grid, break it up with the floor models)
- **Delivery note:** 18 painted albedos and 6 derived normals for flagstone, rock and brick mortar. Checked all maps in 3x3 previews. No obvious edge seams, though wax drips and cloth folds repeat visibly over large areas. Normal strength and wet sheen remain untested in Godot. See `design/art-style-d/texture-library-preview.png`.
- **Intended use:** Shared seamless painted PBR texture sets that every Style D model and UI frame reuses.
- **Dimensions:** 1024 px square per map, tiling with no visible seam at 3x3
- **Grid footprint:** n/a
- **Perspective:** flat texture, lit neutrally (no baked shadows)
- **Color palette:** design-bible §14 roles, muted and weathered; read design/art-direction-style-d.md first
- **Transparency:** none
- **File format:** .png sRGB (albedo), linear (normal, optional)
- **Deliver to:** `assets/textures/style_d/<material>_<variant>_<albedo|normal>.png` (no roughness or metal maps: constant roughness in engine)
- **Variants / states:** 2 variants each of: wet slate flagstone, dark rough rock, mossy mortar and brick, weathered timber, stained canvas and cloth, scuffed leather, tarnished iron and brass, moss and damp, wax drips
- **References (original only):** design/art-style-d/style-d-in-game-mockup.png and style-d-detailed.png; damp catacomb stone, candle-lit
- **Notes:** Style D wave 1, must land first: AR-101 to AR-104 reuse these.
