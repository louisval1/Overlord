# AR-063: Specialist crew: Tinker, Cutpurse, Fixer

- **Status:** delivered
- **Priority:** P2 (M5 research, M7 supply runs, M6 vetting)
- **Intended use:** Three more crew roles (GDD section 6). Each needs to read at a glance next to the Runner and Thug.
- **Dimensions:** 1.7 m tall like all crew; low and rounded, hooded.
- **Grid footprint:** n/a
- **Perspective:** 3D model, orthographic isometric camera
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things. Tinker leans verdigris accents (goggles, vials), Cutpurse candle-gold accents (a belt of purses), Fixer brick-red accents (a ledger and a neat collar).
- **Transparency:** n/a
- **File format:** .glb as AR-062
- **Deliver to:** `assets/models/units/crew/`
- **Variants / states:** for each of `tinker`, `cutpurse`, `fixer`: `_idle`, `_walk_a`, `_walk_b`, `_work` (Tinker at a bench, Cutpurse picking a lock, Fixer writing in a ledger), `_carry`, `_downed`, `_bind`. Plus a lineup preview.
- **References (original only):** crew-voices.md for Hilde Garrow, Cassian Roe, Izzy Fenn.
- **Notes:** Gaspar Linn is also a Fixer, so the Fixer base must work for both a calm woman and a warm man (no gendered costume details).
- **Delivery:** 2026-12-16. All 21 rigged static poses and specialist-lineup.png delivered. Verified 1.7 m idle height and 1,178–1,638 triangles per GLB. Rebuild with Blender 5.3 specialists.py -- 1 then -- 2.
