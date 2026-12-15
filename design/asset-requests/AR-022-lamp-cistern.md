# AR-022: Lamp Cistern room set

- **Status:** approved by Claude 2026-12-15 (Louis to confirm). Style notes: brick reads more orange than #8A3B2E in renders; tune in-engine or in a later pass.
- **Delivery note:** Concept sheet, seven GLBs and preview built with imagegen and lamp_cistern.py. Hide Flames for unlit lamps or OilFull for low oil, and place hand_pump at tier 2.
- **Intended use:** Furniture auto-placed in Lamp Cistern (stores lamp oil, lights rooms, runs hidden-door mechanisms, pump at tier 2). Reads as a damp oil cistern with brass fittings.
- **Dimensions:** Oil tank (riveted copper and timber vat) 1.2 × 1.2 × 1.6 m; hand pump with pipe 0.5 × 0.5 × 1.2 m; oil-drum rack 1.0 × 0.5 × 0.9 m; lamp rack (rows of unlit oil lamps) 1.0 × 0.3 × 1.2 m; chain-and-counterweight hidden-door mechanism 0.6 × 0.4 × 2.0 m; floor section 2 × 2 m with a shallow drain channel; vaulted wall corner 3 m (reuse AR-019)
- **Grid footprint:** Room 2 × 2 (minimum size; the sims doc lists none, taken from the generator room entry in `assets/data/rooms.json`, confirm). Tank 1 × 1; pump 1 × 1
- **Perspective:** 3D model, orthographic camera at isometric angle
- **Color palette:** AR-019 palette. Verdigris `#4F8A7B` on aged copper and pipework, candle gold lamp flames (emissive) and oil sheen, wet slate floor. No Watch light
- **Transparency:** none
- **File format:** Stage 1 .png concept sheet; Stage 2 .glb per piece, origin bottom-centre, facing -Z, metres, under 2k triangles each
- **Deliver to:** `assets/concept/rooms/lamp_cistern/concept-sheet.png`; `assets/models/rooms/lamp_cistern/`
- **Variants / states:** lamps lit / unlit (low oil, "lamps flicker"); tank full / low; pump present (tier 2)
- **References (original only):** brewery vats, lamplighter stores, cisterns
- **Notes:** Two-stage pilot format and layout exactly as AR-019. No text or gauges with numbers. Must read at 4 camera rotations. Branch `codex/room-lamp-cistern`.
