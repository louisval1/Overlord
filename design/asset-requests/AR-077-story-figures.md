# AR-077: Named story figures: portraits and models

- **Status:** delivered
- **Delivery:** 2026-12-16. Nine neutral portraits in both sizes. Cast Corvane Pell as factor, Brannock Dree as captain, the Ferrywoman as emissary and Ilsabet Verane as prioress. Pell, Dree and Sabine Lorne have three rigged poses each (1,056–1,168 triangles). Rebuild with Blender 5.3 story.py -- first then -- second. Previews in assets/models/units/story/story-{first,second}.png.
- **Priority:** P3
- **Intended use:** Faction leaders and story characters for briefings, faction cards and later scenes: Osric Vale "Old Candle" (the hanged guildmaster, shown as a framed memory), the Counting House factor (a head of one of the seven families), a City Watch captain with a name from the lore bible, the Drowned Court emissary, the Embassy of Ostrel envoy, the Beggars' Brotherhood speaker, the Smugglers' League harbour boss, the Temple of the Quiet Lamp prioress, the Collegium of Alchemists master.
- **Dimensions:** portraits 256 x 256 px (plus 64 px crop), same framing and lighting as AR-061
- **Grid footprint:** n/a
- **Perspective:** 2D bust portraits; optional 3D standing models for the three most likely to appear on the map (factor, Watch captain, Sabine Lorne), same rules as AR-064 visitors
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things.
- **Transparency:** opaque portraits
- **File format:** .png and optional .glb
- **Deliver to:** `assets/ui/portraits/` (match AR-061 naming) and `assets/models/units/story/`
- **Variants / states:** one neutral portrait each; the 3 models get idle, walk_a, walk_b.
- **References (original only):** lore-bible character and faction entries (use the names and descriptions there; if a leader is unnamed, pick a fitting name and list it in the note).
- **Notes:** Open Hand versus Shut Fist should not change the look of these characters.
