# AR-061: Named crew and character portraits

- **Status:** delivered
- **Delivery note:** All ten neutral portraits and their tighter strip crops are in `assets/ui/portraits/`. Verified 256 × 256 and 64 × 64 opaque sRGB PNGs. Optional hurt variants omitted.
- **Priority:** P1 (briefings, crew cards and the hire list need faces)
- **Intended use:** Bust portraits on crew cards, the hire list, the portrait strip, briefings and the prisoner screen. Characters and voices: `design/theme-undercroft/crew-voices.md`; world: `design/theme-undercroft/lore-bible.md`.
- **Dimensions:** 256 x 256 px each (readable at 64 px). Also a 64 x 64 crop per character for the portrait strip.
- **Grid footprint:** n/a
- **Perspective:** 2D UI flat, head-and-shoulders, three-quarter view, soot black vignette background, one candle-gold rim light.
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things.
- **Transparency:** opaque square with soot black background (so frames from AR-044 sit over it)
- **File format:** .png (sRGB)
- **Deliver to:** `assets/ui/portraits/<id>.png` and `assets/ui/portraits/<id>_64.png`
- **Variants / states:** one neutral image per person. Optional second image `<id>_hurt.png` for the eight crew only (same face, bruised, worried).
- **Cast (10):** `wren_tolliver` (Runner, 12, quick, hungry), `dun_pask` (Thug, broad, ex-watchman), `hilde_garrow` (Tinker, soot on her hands), `cassian_roe` (Cutpurse, lean, charming), `marrit_sloe` (Cutpurse, sharp, scarred chin), `perrin_oake` (Tinker, spectacles, failed apprentice), `izzy_fenn` (Fixer, calm, cast-off servant), `gaspar_linn` (Fixer, the betrayer: warm and helpful, one detail that is slightly off, do not make him look evil), plus `guildmaster` (the player: hooded, candle stub in hand, face half shadowed, gender neutral) and `sabine_lorne` (Goldfinch, Gilt Hands leader, gilded gloves).
- **References (original only):** Lore bible character notes, crew-voices.md talk and want lines. Hand-painted look, matches `undercroft/art/crew-lineup.png`. Hooded and rounded for crew.
- **Notes:** Consistent lighting across all ten so they read as one set. No text in image.
