# AR-074: Research project, trait and background icons

- **Status:** delivered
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

## Delivery

Delivered 2026-12-16. [24 px preview on wet slate](AR-074-preview.png). Transparent 64 px icons and 512 px atlases. Research files use optional _locked or _done, then _128 for the larger size. Atlases read left to right in the order below, wrapping by row and continuing on page 2 for 128 px.

Section 8 gives names and branch numbers, so project IDs use snake_case titles.

- Arcane Lore — reading_the_bones, warding_chalk, echo_listening, the_saints_passages, veil_of_the_dead, the_drowned_key
- Alchemy — lamp_oil_blends, salves_and_poultices, smoke_and_stink, sleeping_draught, pump_and_siphon, the_philosophers_fire
- Craft — better_picks, shoring_frames, forged_papers, trap_engineering, master_locks, the_seal_forge
- Traits — Greedy, Loyal to a fault, Coward, Hothead, Gossip, Pious, Idealist, Gambler, Ambitious, Quiet (all ten in §4.3), plus Drinker and Brave from the request.
- Backgrounds follow the eight listed above in order.
