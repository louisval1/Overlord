# AR-081: Crew mood and idle poses

- **Status:** delivered
- **Priority:** P3
- **Intended use:** The lair should feel alive: crew react to events (Saint's Day, a raid, a win) and idle with personality. Static pose swaps like AR-062.
- **Dimensions:** same rigs and height as AR-062 and AR-063
- **Grid footprint:** n/a
- **Perspective:** 3D model, orthographic isometric camera
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things.
- **Transparency:** n/a
- **File format:** .glb as AR-062
- **Deliver to:** `assets/models/units/crew/`
- **Variants / states:** For `runner`, `thug`, `tinker`, `cutpurse` and `fixer`: `_cheer` (arms up), `_scared` (cowering), `_sit` (seated on the floor or a bench, for rest), `_pray` (kneeling), `_argue` (pointing, mid-shout), `_sad` (slumped), `_dance` (one lively pose). 35 poses. Plus a preview sheet per role.
- **References (original only):** crew-voices.md for personality.
- **Notes:** Keep names exact (role_pose). Under 1.6k triangles each.
- **Delivery:** 2026-12-16. Saved 35 static rigged GLBs (1,078–1,534 triangles) and five role_moods.png sheets. Rebuild in Blender 5.3 with crew_moods.py -- batch1 then -- batch2.
