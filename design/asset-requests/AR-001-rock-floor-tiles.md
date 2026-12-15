# AR-001: Rock and floor tile set

- **Status:** obsolete: to be re-specified for the Undercroft
- **Intended use:** The base map's blocks (Milestone 1). Rock kinds must be told apart at a glance at max zoom-out.
- **Dimensions:** Each block 1 × 1 m footprint; rock blocks 1.5 m tall; floor tile 0.1 m thick. Also a cut-away rock stub 0.3 m tall.
- **Grid footprint:** 1 × 1
- **Perspective:** 3D model, orthographic camera at isometric angle (≈35° down, 45° around)
- **Color palette:** Soft rock charcoal `#2B2D31`; hard rock darker charcoal with navy veins; bedrock near-black; ore vein amber `#F2A541` glints; floor dark navy `#16213A` with teal `#2EC4B6` trim lines
- **Transparency:** none
- **File format:** .glb (one file with named meshes: soft_rock, hard_rock, bedrock, ore_vein, floor, rock_stub), textures ≤ 512 px if any
- **Deliver to:** assets/models/tiles/
- **Variants / states:** 2 visual variants of soft rock to avoid tiling repetition
- **References (original only):** poured concrete, riveted steel floor plates, 1970s utility tunnels
- **Notes:** Low-poly, flat or simple gradient materials. Must tile seamlessly on a 1 m grid.
