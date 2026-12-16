# AR-079: Counting House Vault finale and great raid units

- **Status:** delivered
- **Priority:** P3 (M9 finale)
- **Intended use:** The three-stage win: dig to the Counting House Vault, steal the Crown Ledger, survive the Watch's great raid (GDD 11). Also the rival Gilt Hands crew.
- **Dimensions:** props 1 to 2 m, units 1.8 m, under 2k triangles
- **Grid footprint:** vault set on a 5 x 5 footprint made of 1 x 1 to 2 x 1 pieces
- **Perspective:** 3D model, orthographic isometric camera
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things. Vault leans cold slate with gold; Watch units may use Watch light.
- **Transparency:** n/a
- **File format:** .glb as AR-062
- **Deliver to:** `assets/models/rooms/counting_house_vault/` and `assets/models/units/watch/` and `assets/models/units/gilt_hands/`
- **Variants / states:** Vault pieces: round vault door (closed, open), Crown Ledger plinth with the ledger (present, taken), gold bar stacks, strongboxes, counting desk, iron grille, chandelier, banner of the Counting House. Watch great raid: `pikeman`, `shield_bearer`, `ram_crew` (two-person ram carrier), `inspector` (magistrate in a long coat), each idle, walk_a, walk_b, strike, downed, bound. Gilt Hands: `gilt_thug`, `gilt_lockpick`, each idle, walk_a, walk_b, strike, downed, bound. Preview sheets.
- **References (original only):** lore-bible Counting House and Gilt Hands entries; existing AR-041 Watch units for consistency.
- **Notes:** The ledger must read from far away (gold cover, crown mark).
- **Delivery:** 2026-12-16. 11 modular vault GLBs including two strongboxes, 36 static rigged poses, four preview sheets and a 5 x 5 layout PNG. Blender 5.3 scripts counting_house_vault.py and great_raid.py. Verified 216 to 1,712 triangles per GLB. Layout floor is preview-only.
