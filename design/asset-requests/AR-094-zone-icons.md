# AR-094: Zone icons for the Zones tab (8 zone types)

- **Status:** delivered
- **Delivery:** Eight transparent 64 x 64 RGBA icons saved in two batches under assets/ui/icons/rooms/. Verified at button size alongside the four existing icons in rooms-sheet.png.
- **Priority:** P1 (build thread is using furniture thumbnails as stand-ins)
- **Intended use:** Zones tab buttons. Picked up by file name, so names must match exactly.
- **Dimensions:** 64 x 64 px, RGBA, transparent background
- **Grid footprint:** n/a
- **Perspective:** 2D icon, same style, outline, lighting and framing as `assets/ui/icons/rooms/holding_cells.png` (and kennel, ossuary_niche, flooded_trench next to it)
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E`, verdigris `#4F8A7B`, candle gold `#E0A84A`. Watch light `#CFE3F0` not used.
- **Transparency:** transparent background
- **File format:** PNG
- **Deliver to:** `assets/ui/icons/rooms/<type_id>.png`
- **Variants / states:** 8 icons, one object each, instantly distinguishable at 64 px: `guildmasters_table` (map table with pins and a chair), `bone_bunks` (bunk bed with a skull or bone motif), `cellar_kitchen` (hearth and cauldron), `fences_hoard` (open chest or sack of loot), `cartographers_crypt` (rolled maps and a quill), `watchers_nook` (lantern or spyglass at a peephole), `long_table` (long laid table with mugs and bread), `crown_and_rat` (tavern: tankard with a small crowned rat). Plus `rooms-sheet.png` showing all 8 beside the existing four.
- **References (original only):** the four existing room icons, `design/design-bible.md` §14.
- **Notes:** No text. Keep silhouettes bold; match stroke weight of the existing set exactly.
