# AR-038: Alert pings and event-feed icons

- **Status:** requested
- **Intended use:** The live replacement for an after-action report: map pings that pulse where something happened, and one small icon per line of the event feed. Amber means "look here", red means "act now". Must read at the widest zoom-out (pings) and at 24 px (feed lines).
- **Dimensions:** Ping ring 256 × 256 px (3 animation frames, separate files) and the same as a flat ground ring mesh 2.0 m diameter; feed icons 48 × 48 px each, one atlas of 12 icons (576 × 48) plus separate files
- **Grid footprint:** ping covers 2 × 2 tiles; icons n/a
- **Perspective:** ping flat on the floor in the 3D view; icons 2D UI flat
- **Color palette:** candle gold `#E0A84A` amber ping; brick red `#8A3B2E` red ping (brightened for glow); bone white `#E8E0CC` icon glyphs; wet slate `#2A2F36` icon backplate; verdigris `#4F8A7B` positive events (captured, ransom); dark outline on every icon, silhouettes differ in greyscale
- **Transparency:** alpha blend, transparent background; glow as soft alpha, no bloom
- **File format:** .png (sRGB); `ping_ring.glb` for the ground mesh
- **Deliver to:** `assets/ui/alerts/` (`ping_amber_0..2.png`, `ping_red_0..2.png`, `ping_ring.glb`) and `assets/ui/event_feed/` (`atlas.png`, `<kind>.png`)
- **Variants / states:** feed kinds (12): `intruder_spotted` (eye), `trap_fired` (bell), `trap_sprung_net` (net), `unit_downed` (slumped figure), `intruder_downed` (slumped hood), `captive_taken` (shackle), `no_cell_free` (empty cot, red edge), `captive_escaping` (broken chain, red edge), `door_sealed` (bar), `intruder_fled` (running boot), `order_done` (check chalk), `table_threatened` (table with warning, red edge)
- **References (original only):** chalk marks, bell tower silhouettes, guild signage. No other games' assets
- **Notes:** No text or numerals. Red-edged icons also differ in shape from amber ones so the information survives colour-blind viewing (an accessibility rule: never colour alone). Consistent stroke weight with AR-024 status icons so the HUD reads as one set.
