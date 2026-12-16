# AR-066: Faction crests, loot, Suspicion and Ledger icons

- **Status:** delivered
- **Delivery:** 30 transparent 64 px icons plus 8 crests at 128 px. Each 512 px atlas follows request order from top left, row by row (4 columns for factions at 128 px and loot at 64 px, 5 for meters at 64 px). Preview in assets/ui/icons/preview_ar_066.png.
- **Priority:** P2 (M6 and M7)
- **Intended use:** The Factions panel, Suspicion meter, Ledger, supply-run cards, the Hoard and the fence price list.
- **Dimensions:** 64 x 64 px each (crests also at 128 px), atlases 512 px
- **Grid footprint:** n/a
- **Perspective:** 2D UI flat
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things. Each crest may add one accent colour from the lore bible.
- **Transparency:** alpha blend, transparent background, no text in image
- **File format:** .png (sRGB)
- **Deliver to:** `assets/ui/icons/factions/`, `assets/ui/icons/loot/`, `assets/ui/icons/meters/`
- **Variants / states:** Crests (8): Counting House, City Watch, Gilt Hands, Beggars' Brotherhood, Smugglers' League, Dockers' Union, Order of Saint Merrow, Alchemists' Cabal. Loot (12): coin purse, silver plate, jewel, candlesticks, relic fragment, reagent vial, bolt of cloth, ledger page, key ring, blueprint scroll, sealed letter, crate of goods. Meters: Suspicion (eye with a lamp, 5 stages 0/25/50/75/100), Reputation Open Hand, Reputation Shut Fist, Crown Ledger, Debt, Interest. Atlas per folder.
- **References (original only):** lore-bible.md factions; hand-inked catacomb look as AR-054.
- **Notes:** Suspicion icon uses Watch light only in its top stage.
