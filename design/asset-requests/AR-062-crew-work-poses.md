# AR-062: Runner work poses and Thug poses (rename from Lookout)

- **Status:** delivered
- **Priority:** P1
- **Intended use:** Crew animation by static pose swap (the Runner rig has idle, walk, dig, sleep, build, carry, downed already). New activities need their own poses so the lair looks alive. The Thug replaces the Lookout (renamed by Louis 2026-12-16).
- **Dimensions:** same rig, scale and height as AR-028 and AR-042 (1.7 m).
- **Grid footprint:** n/a, 3D model, orthographic isometric camera.
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things.
- **Transparency:** n/a
- **File format:** .glb (metres, Y-up, origin bottom-centre, facing -Z), under 2k triangles each
- **Deliver to:** `assets/models/units/crew/`
- **Variants / states:** Runner: `runner_eat`, `runner_rest_bunk` (lying on a bunk), `runner_gamble` (at the Crown and Rat table), `runner_drink`, `runner_train` (sparring in the Rat Pit), `runner_haul` (crate on shoulder), `runner_repair`, `runner_reset_trap`. Thug: `thug_idle`, `thug_walk_a`, `thug_walk_b`, `thug_strike`, `thug_guard` (planted, arms folded), `thug_hold` (raised palm, bracing), `thug_patrol` (alert walk, lantern-less), `thug_downed`, `thug_bind`, `thug_carry`, `thug_train`. The Thug is a bigger, squarer hooded figure with a cudgel and a studded jerkin; it must not look like the Watch (no plume, no pike, no blue-white).
- **References (original only):** Existing `runner_*` and `lookout_*` models and `undercroft/art/crew-lineup.png`.
- **Notes:** Keep naming exact so Claude can wire by name. Leave the old lookout_* files in place until the rename pass.
- **Delivery:** 2026-12-16. All 19 static rigged GLBs and crew-work-1.png / crew-work-2.png delivered. Rebuild with crew_work.py in Blender 5.3. Verified 1,078–1,602 triangles per pose. Lookout files retained.
