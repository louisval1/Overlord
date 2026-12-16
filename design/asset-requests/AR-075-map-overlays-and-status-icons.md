# AR-075: Map overlays, combat status icons and tutorial callouts

- **Status:** delivered
- **Priority:** P2
- **Intended use:** World-space markers drawn on the map and small icons for combat and prisoner states (GDD 9): fog-of-knowledge last-known marker, alert ping rings, trap-armed and trap-sprung floor badges, Nerve broken (fleeing), Surrendering, Hurt, Downed, Bound, Carried, Stunned, Slowed, Alarmed, Hidden door found, Sealed, Guard post flag, patrol waypoint numbers 1 to 9, rally point, zone corner handles, placement ghost arrows, out-of-bounds cross, plus tutorial callouts (arrow, circle ring, speech tail).
- **Dimensions:** 64 x 64 px (waypoints 48 px, ring 128 px), atlas 512 px
- **Grid footprint:** n/a
- **Perspective:** 2D billboard sprites
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things. Danger states may use brick red, information verdigris.
- **Transparency:** alpha blend, no text except the numerals 1 to 9
- **File format:** .png (sRGB)
- **Deliver to:** `assets/ui/markers/`
- **Variants / states:** as listed, one file each, plus `atlas_markers_2.png`. Existing alert icons live in `assets/ui/icons/alerts/`, do not duplicate those.
- **References (original only):** AR-032, AR-043 for style and weight.
- **Notes:** Must stay readable over dark rock and over bright floors: give every glyph a thin soot-black outline.

## Delivery

32 transparent sRGB sprites and atlas_markers_2.png in assets/ui/markers/. The two 128 px rings start at (0,0) and (128,0). Remaining sprites use 64 px cells from y=128, with 48 px waypoints aligned top left. See production/previews/AR-075.png for the layout on dark and light floors.
