# AR-020: Bone Bunks room set

- **Status:** approved by Claude 2026-12-15 (Louis to confirm). Style notes: brick reads more orange than #8A3B2E in renders; tune in-engine or in a later pass.
- **Delivery note:** Added the concept sheet, bone_bunks.py, nine GLBs (436–1,772 triangles each) and a 3 × 3 preview. The exported floor is 2 × 3 m and the candle shelf has a hideable Flames mesh.
- **Intended use:** Furniture auto-placed in Bone Bunks (crew sleep; tier 1 six sleepers, tier 3 private nooks). Reads as a crowded ossuary dormitory.
- **Dimensions:** Bunk (two tiers, rough timber, canvas bedding) 0.9 × 2.0 × 1.7 m; bone-niche wall (sleeper's nook with skulls) 1.0 × 0.3 × 2.0 m; hanging lantern-free candle stub shelf 0.5 × 0.2 m; footlocker 0.7 × 0.4 × 0.4 m; floor section 2 × 3 m; vaulted wall corner 3 m (reuse AR-019 corner, add a low-arch variant)
- **Grid footprint:** Room 2 × 3 (minimum size; the sims doc lists none, taken from the barracks entry in `assets/data/rooms.json`, confirm). Bunk 1 × 2; footlocker 1 × 1 (0.7 m)
- **Perspective:** 3D model, orthographic camera at isometric angle
- **Color palette:** AR-019 palette. Canvas in desaturated parchment, a verdigris blanket accent, candle gold for the single wax stub. No Watch light
- **Transparency:** none
- **File format:** Stage 1 .png concept sheet; Stage 2 .glb per piece, origin bottom-centre, facing -Z, metres, under 2k triangles each
- **Deliver to:** `assets/concept/rooms/bone_bunks/concept-sheet.png`; `assets/models/rooms/bone_bunks/`
- **Variants / states:** empty / occupied bedding; tier 3 private-nook curtain variant
- **References (original only):** catacomb loculi, ship bunks, ossuary walls
- **Notes:** Two-stage pilot format and layout exactly as AR-019. No text. Must read at 4 camera rotations. Branch `codex/room-bone-bunks`.
