# AR-064: Visitors and larger raid units

- **Status:** delivered
- **Priority:** P2 (M6)
- **Intended use:** Everyone who comes down through an entrance (GDD 9.1): visitors on business, and the bigger Watch response. Visitors must look like guests, not enemies (no weapons drawn, plain colours, each reads from a distance).
- **Dimensions:** 1.8 m tall
- **Grid footprint:** n/a
- **Perspective:** 3D model, orthographic isometric camera
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things. Watch units may use Watch light `#CFE3F0`; visitors must not.
- **Transparency:** n/a
- **File format:** .glb as AR-062
- **Deliver to:** `assets/models/units/visitors/` and `assets/models/units/watch/`
- **Variants / states:** Visitors, each with `_idle`, `_walk_a`, `_walk_b`: `fence` (round, ledger and scales), `recruit` (nervous, bundle), `informant` (hooded, whispering), `beggar_scout` (Beggars' Brotherhood), `smuggler` (canal oilskins), `alchemist_agent`, `temple_acolyte` (Order of Saint Merrow), `dockers_steward`. Watch (`assets/models/units/watch/`, same state set as the existing watchman): `captain`, `crossbow_watchman`, `bailiff` (Counting House clerk-enforcer, finale), `watch_hound` (four-legged, idle, walk_a, walk_b, strike, downed).
- **References (original only):** lore-bible factions, systems-and-loops 10.1.
- **Notes:** Faction colour tags should be subtle: a scarf, a badge. They will also appear on the visitor card.
- **Delivery:** 2026-12-16. 53 static rigged GLBs (660–1,402 triangles each). Standing humans 1.8 m, hound about 1.24 m to ear tips. Rebuild with Blender 5.3 arrivals.py -- 1 then -- 2. Previews in visitors/visitors-1.png and watch/arrivals-2.png.
