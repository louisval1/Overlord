# AR-065: Remaining traps and the six guardians

- **Status:** delivered
- **Priority:** P2 (traps appear on corridor cells; guardians live in rooms)
- **Intended use:** The designed catalogue (GDD 8.2): 12 traps in five groups (Harm, Delay, Alarm, Reroute, Capture). Bell and net exist (AR-029); this request is the other ten and the six guardians (`design/theme-undercroft/dungeon-builder-pass.md` sections on guardians and traps).
- **Dimensions:** traps fit one 1 x 1 floor cell, under 0.6 m tall; guardians 0.5 to 1.2 m.
- **Grid footprint:** 1 x 1 (traps), 1 x 1 or 2 x 1 (guardians)
- **Perspective:** 3D model, orthographic isometric camera
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things. Brick red marks Harm traps only.
- **Transparency:** n/a
- **File format:** .glb as AR-062, plus a 128 px icon per piece (`.png`, transparent)
- **Deliver to:** `assets/models/traps/` and `assets/models/guardians/`, icons in `assets/ui/icons/traps/`
- **Variants / states:** Traps (armed and sprung each): `spike_pit`, `dart_wall`, `falling_net_weight` (rename if clashes), `oil_slick`, `stuck_door`, `whistle_pipe`, `pressure_gong`, `false_wall`, `mirror_turn` (reroute), `cage_drop`. Guardians (idle, alert, strike, downed where it makes sense): `cellar_mastiff`, `rats` (a swarm marker), `canal_eel` (in water cell), `bats`, `the_restless` (translucent pale figure, never menacing in gore, verdigris glow), `delver_doorwarden` (carved stone guard, slow).
- **References (original only):** dungeon-builder-pass guardians table; lore: eels and mastiffs only, no monsters.
- **Notes:** Pick sensible names and tell Claude the final list in the delivery note. Crew are never harmed by traps, so no blood or gore.
- **Delivery:** 2026-12-16. 44 static GLBs (248-1,176 triangles), 16 transparent 128 px icons named <piece>.png. Rebuild in Blender 5.3 with undercroft_065.py -- 1 then -- 2. See traps/ar065-1.png and guardians/ar065-2.png in assets/models.
  - trap_<piece>_{armed,sprung}.glb for spike_pit, dart_wall, falling_net_weight, oil_slick, stuck_door, whistle_pipe, pressure_gong, false_wall, mirror_turn, cage_drop.
  - <piece>_{idle,alert,strike,downed}.glb for cellar_mastiff, rats, canal_eel, bats, the_restless, delver_doorwarden. Restless strike is a feint. Doorwarden is carved stone per this brief. All footprints fit one tile.
