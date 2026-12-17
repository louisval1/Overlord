# AR-105: Rock re-tone, darker and more uniform (Style D wave 1 fix)

- **Status:** superseded by S2 (see AR-120 to AR-124); delivered files stay in the game until replaced
- **Delivery:** Rebuilt eight GLBs with the shared AR-102 textures and refreshed the rock_variants sheet. Reviewed [mixed rock](../art-style-d/ar-105-mixed.png) and [both sides of the diagonal vein](../art-style-d/ar-105-ore.png) in Blender with simulated game shading. Each ore face has distinct pockets. The single mesh still repeats when the map reuses a rotation.
- **Intended use:** In-game, undug rock fills most of the screen and reads as a loud brown/grey checkerboard. The Style D mockup has near-black wet rock with only a faint stone texture and moss at the base, so the dug floor, walls and candle light are the focus.
- **Dimensions:** unchanged from assets/models/tiles
- **Grid footprint:** 1 x 1 x 1.5 m, unchanged
- **Perspective:** 3D model, orthographic isometric camera
- **Color palette:** wet slate `#2A2F36` and soot black `#1A1A1F` only; all variants within a narrow brightness range so neighbouring tiles blend (no light/dark alternation). Moss and damp only at the base. Ore keeps its gold flecks but sparser and not repeated identically on every face.
- **Transparency:** none
- **File format:** .glb, same names and structure
- **Deliver to:** `assets/models/tiles/` (overwrite same names: soft_rock_a-d, hard_rock, hard_rock_b, ore_vein, bedrock, rock_variants)
- **Variants / states:** as existing
- **References (original only):** design/art-style-d/style-d-in-game-mockup.png (rock at the edges); evidence shots in production/qa/evidence/style-d-wave1/
- **Notes:** Check at game zoom: a 6x6 patch of mixed variants must look like one continuous rock mass.
