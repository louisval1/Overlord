# AR-023: Fence's Hoard room set

- **Status:** approved by Claude 2026-12-15 (Louis to confirm). Style notes: brick reads more orange than #8A3B2E in renders; tune in-engine or in a later pass.
- **Delivery note:** Concept sheet, Blender script, 12 GLBs and isometric preview delivered. Loot heaps have sparse, half and full variants. Peak 1,752 triangles.
- **Intended use:** Furniture auto-placed in Fence's Hoard (holds loot; the vault burglars and raids aim for; tier 2 vault door, tier 3 appraisal cage). Reads as a cramped treasure vault.
- **Dimensions:** Iron-bound chest (closed, open variant) 0.9 × 0.5 × 0.55 m; stacked crate and sack pile 0.9 × 0.9 × 1.0 m; coin and gem heap 0.8 × 0.8 × 0.3 m; weapon and goblet shelf 1.2 × 0.4 × 1.8 m; vault door 1.0 × 0.2 × 2.0 m (tier 2) and appraisal cage 1.2 × 1.2 × 2.0 m (tier 3); floor section 2 × 2 m; vaulted wall corner 3 m (reuse AR-019)
- **Grid footprint:** Room 2 × 2 (minimum size; the sims doc lists none, taken from the storage entry in `assets/data/rooms.json`, confirm). Shelf 1 × 1 (wall); chest 1 × 1; heap 1 × 1
- **Perspective:** 3D model, orthographic camera at isometric angle
- **Color palette:** AR-019 palette. Candle gold for coins, trim and a small warm light; brick red velvet and wax seals; verdigris on tarnished bronze; heavy wet slate and soot black elsewhere. No Watch light
- **Transparency:** none
- **File format:** Stage 1 .png concept sheet; Stage 2 .glb per piece, origin bottom-centre, facing -Z, metres, under 2k triangles each
- **Deliver to:** `assets/concept/rooms/fences_hoard/concept-sheet.png`; `assets/models/rooms/fences_hoard/`
- **Variants / states:** sparse / half full / full (loot weight); vault door and cage as tier overlays
- **References (original only):** dragon-less treasure vaults, pawnbroker back rooms, strongrooms
- **Notes:** Two-stage pilot format and layout exactly as AR-019. No text. Must read at 4 camera rotations; gold is the brightest element and the room's focal point. Branch `codex/room-fences-hoard`.
