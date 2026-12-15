# AR-021: Cellar Kitchen room set

- **Status:** approved by Claude 2026-12-15 (Louis to confirm). Style notes: brick reads more orange than #8A3B2E in renders; tune in-engine or in a later pass.
- **Delivery:** Concept sheet, Blender script, seven GLBs and isometric preview delivered. Hide Flames for a cold hearth or Bowls for an empty table.
- **Intended use:** Furniture auto-placed in Cellar Kitchen (crew eat, uses Supplies; feeds 8 at tier 1). Reads as a smoky vaulted cookroom.
- **Dimensions:** Hearth with iron cauldron 1.6 × 0.8 × 1.8 m; long trestle table 2.0 × 0.8 × 0.85 m; benches 1.8 × 0.35 × 0.45 m; hanging pot rack / hooks with sausages and herbs 1.2 × 0.4 m; barrel and sack stack 0.8 × 0.8 × 1.0 m; floor section 3 × 3 m; vaulted wall corner 3 m (reuse AR-019)
- **Grid footprint:** Room 3 × 3 (minimum size; the sims doc lists none, taken from the mess hall entry in `assets/data/rooms.json`, confirm). Hearth 2 × 1; table 2 × 1; barrels 1 × 1
- **Perspective:** 3D model, orthographic camera at isometric angle
- **Color palette:** AR-019 palette. Fire and embers candle gold `#E0A84A` (emissive), brick red hearth stones, verdigris on the cauldron patina. No Watch light
- **Transparency:** none (smoke is a separate VFX, not part of this request)
- **File format:** Stage 1 .png concept sheet; Stage 2 .glb per piece, origin bottom-centre, facing -Z, metres, under 2k triangles each
- **Deliver to:** `assets/concept/rooms/cellar_kitchen/concept-sheet.png`; `assets/models/rooms/cellar_kitchen/`
- **Variants / states:** hearth lit / cold; table empty / set with bowls
- **References (original only):** medieval cellar kitchens, tavern hearths
- **Notes:** Two-stage pilot format and layout exactly as AR-019. No text. Must read at 4 camera rotations. Branch `codex/room-cellar-kitchen`.
