# AR-070: Room tier 2 and tier 3 upgrade pieces

- **Status:** delivered
- **Priority:** P3 (M5 to M7; do after the P1 and P2 requests)
- **Intended use:** Rooms have three tiers (systems-and-loops section 6, room tiers). Each tier adds visible pieces so upgrading looks like progress. Zone and furniture rules: GDD 5, `design/zones-and-furniture.md`.
- **Dimensions:** furniture pieces on 1 x 1 or 2 x 1 footprints, metres, under 2k triangles
- **Grid footprint:** as the piece
- **Perspective:** 3D model, orthographic isometric camera
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things. Tier 3 trims in candle gold.
- **Transparency:** n/a
- **File format:** .glb as AR-062
- **Deliver to:** `assets/models/rooms/<room>/tier2_*.glb` and `tier3_*.glb`
- **Variants / states:** for each of Guildmaster's Table, Bone Bunks, Cellar Kitchen, Fence's Hoard, Holding Cells, Cartographer's Crypt, Watchers' Nook, Long Table, Crown and Rat: two tier-2 pieces and two tier-3 pieces taken from the upgrade table (for example Hoard: vault door at tier 2, appraisal cage at tier 3). Read the table first and name the pieces to match.
- **References (original only):** the existing room sets, same style.
- **Notes:** Give Claude a list of final piece names and sizes in the delivery note.

- **Delivery (2026-12-16)** Delivered 36 GLBs (172–1,496 triangles) and two Blender previews in assets/models/rooms. Rebuild with tools/asset-pipeline/blender/room_upgrades.py using -- 2 then -- 3. Each preview follows its column below in reading order.
- **Design choices** The upgrade table is in systems-and-loops §7.7. Pieces for effect-only entries interpret those effects. Holding Cells and Crown and Rat have no rows, so their upgrades extend the existing room sets. Footprints below are in metres, width by depth.

| Room folder | Tier 2 | Tier 3 |
|---|---|---|
| guildmasters_table | ``tier2_map_wall.glb`` (1x1), ``tier2_informant_board.glb`` (1x1) | ``tier3_war_room_table.glb`` (2x1), ``tier3_recall_bell.glb`` (1x1) |
| bone_bunks | ``tier2_double_bunk.glb`` (2x1), ``tier2_recovery_linens.glb`` (1x1) | ``tier3_private_nook.glb`` (2x1), ``tier3_privacy_screen.glb`` (2x1) |
| cellar_kitchen | ``tier2_stew_cauldron.glb`` (1x1), ``tier2_stew_counter.glb`` (2x1) | ``tier3_feast_table.glb`` (2x1), ``tier3_feast_stand.glb`` (1x1) |
| fences_hoard | ``tier2_vault_door.glb`` (1x1), ``tier2_stacked_chests.glb`` (1x1) | ``tier3_appraisal_cage.glb`` (2x1), ``tier3_treasure_safe.glb`` (1x1) |
| holding_cells | ``tier2_raised_cot.glb`` (2x1), ``tier2_barred_cell_door.glb`` (1x1) | ``tier3_ransom_desk.glb`` (2x1), ``tier3_warden_key_rack.glb`` (1x1) |
| cartographers_crypt | ``tier2_paired_research_desk.glb`` (2x1), ``tier2_scroll_rack.glb`` (1x1) | ``tier3_second_research_station.glb`` (2x1), ``tier3_research_globe.glb`` (1x1) |
| watchers_nook | ``tier2_lookout_seat.glb`` (1x1), ``tier2_vetting_lens.glb`` (1x1) | ``tier3_murder_holes.glb`` (2x1), ``tier3_warning_bell.glb`` (1x1) |
| long_table | ``tier2_dual_heist_table.glb`` (2x1), ``tier2_suspicion_forecast.glb`` (1x1) | ``tier3_three_heist_board.glb`` (2x1), ``tier3_crew_suggestion_table.glb`` (2x1) |
| crown_and_rat | ``tier2_ale_rack.glb`` (2x1), ``tier2_dice_stand.glb`` (1x1) | ``tier3_ale_bar.glb`` (2x1), ``tier3_high_stakes_dice.glb`` (1x1) |
