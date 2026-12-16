# AR-085: Loot piles, carried loot and supply-run props

- **Status:** delivered
- **Priority:** P2 (M7 supply runs, Hoard visuals)
- **Intended use:** The Fence's Hoard should visibly fill as loot arrives, and crew need things to carry. Also props for supply-run departures and returns.
- **Dimensions:** loot piles 1 x 1 m footprints, carried props under 0.5 m, under 1.5k triangles
- **Grid footprint:** 1 x 1
- **Perspective:** 3D model, orthographic isometric camera
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things.
- **Transparency:** n/a
- **File format:** .glb as AR-062, plus a 64 px icon each in `assets/ui/icons/loot/` only where AR-066 has none
- **Deliver to:** `assets/models/loot/`
- **Variants / states:** Hoard piles in 4 fill levels (`pile_small`, `pile_medium`, `pile_large`, `pile_vault`) for each of three types: coin and plate, goods and cloth, relics and books. Carried props: `carry_sack`, `carry_chest_small`, `carry_painting`, `carry_candlesticks`, `carry_crate`, `carry_bundle_of_rolled_maps`, `carry_rope_coil`, `carry_lantern`. Run props: `run_rope_ladder`, `run_cart_handcart`, `run_boat_skiff` (small canal skiff, 2 x 1). Preview sheet.
- **References (original only):** AR-023 Fence's Hoard, AR-066 loot icons.
- **Notes:** Matching crew carry poses already exist for sack and crate (runner_carry).
- **Delivery:** 2026-12-16. Blender 5.3 loot.py exports 23 GLBs (128-1,384 triangles), with pile states grouped by type. See piles.png and model-preview.png. Nine new 64 px icons supplement AR-066 silver_plate, bolt_of_cloth and relic_fragment for all pile levels, plus candlesticks and crate_of_goods for carry props.
