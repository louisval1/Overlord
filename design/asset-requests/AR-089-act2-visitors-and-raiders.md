# AR-089: Late-game visitors and raid units

- **Status:** delivered
- **Priority:** P2
- **Intended use:** Later game stages bring bigger visitors and enemies beyond AR-064: a magistrate's inspector, a Gilt Hands collector, a Watch sergeant, a Watch crossbow marksman, a torch-bearing sapper, a bounty hunter, and two named story visitors.
- **Dimensions:** 1.8 m tall
- **Grid footprint:** n/a
- **Perspective:** 3D model, orthographic isometric camera
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things.
- **Transparency:** n/a
- **File format:** .glb as AR-064 (rigged static poses)
- **Deliver to:** `assets/models/units/late/`
- **Variants / states:** Each in _idle, _walk_a, _walk_b, _downed (4 states) x 8 units = 32 models. 8 matching 64 px portraits in `assets/ui/portraits/late/`. Preview sheet.
- **References (original only):** existing assets in the same folders, `design/design-bible.md` §14, GDD §16. Original only.
- **Notes:** Visitors read as guests, raiders as threats; Watch units may use Watch light. Silhouettes must differ from AR-064 units at a glance. Names are placeholders; check lore bible factions.
- **Delivery:** 2026-12-16. 32 rigged static GLBs (948-1,278 triangles), eight 64 px portraits and preview-sheet.png. Story guests are Sabine Lorne and Joss Marrable. Rebuild with Blender 5.3 late.py -- batch1 then -- batch2.
