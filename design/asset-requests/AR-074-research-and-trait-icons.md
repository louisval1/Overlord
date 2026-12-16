# AR-074: Research project, trait and background icons

- **Status:** requested
- **Priority:** P2 (M5 research tree)
- **Intended use:** One icon per research project (about 18 in three branches: Arcane Lore, Alchemy, Craft; GDD 10, `design/theme-undercroft/systems-and-loops.md` research section), plus crew trait and background icons for crew cards.
- **Dimensions:** 64 x 64 px each (also 128 px for research), atlases 512 px
- **Grid footprint:** n/a
- **Perspective:** 2D UI flat
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things. Arcane Lore leans verdigris, Alchemy a green-gold mix, Craft candle gold on slate. Research branch icons already exist in `assets/ui/research/` (match their style).
- **Transparency:** alpha blend, transparent background, no text
- **File format:** .png (sRGB)
- **Deliver to:** `assets/ui/research/projects/`, `assets/ui/icons/traits/`, `assets/ui/icons/backgrounds/`
- **Variants / states:** one icon per project id found in the research section of systems-and-loops.md (read it and name files by project id; list them in the delivery note), each with a locked (greyed, padlock corner) and a done (gold tick corner) variant. Backgrounds (8): orphan runner, ex-watchman, failed apprentice, dockhand, cast-off servant, gambler's child, defrocked acolyte, smuggler's cousin. Traits: pick 12 from the trait table (for example Gambler, Pious, Drinker, Brave, Nervous) and name them in the note.
- **References (original only):** AR-031 and AR-032 icon style.
- **Notes:** Read at 24 px.
