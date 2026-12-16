# AR-084: Guild banners and lair cosmetics

- **Status:** delivered
- **Priority:** P3
- **Intended use:** Light personalisation: the player picks a banner and a few cosmetics that show in the Table room and the hallway, and on save cards. Cosmetic only.
- **Dimensions:** wall banners 1 x 2 m, rugs 2 x 2 and 1 x 2 m, others under 1 m
- **Grid footprint:** banners wall-mounted, rugs 1 x 2 and 2 x 2
- **Perspective:** 3D model, orthographic isometric camera
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things.
- **Transparency:** n/a
- **File format:** .glb plus 128 px thumbnails in `assets/ui/furniture_thumbs/` and a 64 px sigil icon each in `assets/ui/icons/sigils/`
- **Deliver to:** `assets/models/cosmetics/`
- **Variants / states:** 8 guild sigils on banners (candle, lantern, key, rat, hand, rope knot, crown with a crack, drowned bell); 4 rugs (threadbare, patched, red wool, canal-blue); string of lanterns, hanging wreath of bones, a shrine candle shelf, a trophy hook (for a captured Watch helmet), a rat-skull mobile. Preview sheet.
- **References (original only):** lore-bible Old Candle's guild traditions.
- **Notes:** Must not look like faction banners (no Counting House seven-seal, no Watch blue-white).

- **Delivery note:** 17 GLBs and preview.png in assets/models/cosmetics/, 17 furniture thumbnails and eight matching sigil icons. Threadbare and canal-blue are 1 x 2 m runners. Patched and red wool are 2 x 2 m. Blender checks passed for dimensions and triangle budgets.
