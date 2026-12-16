# AR-083: Panel art: Door Book, hire list, prisoner and ledger screens

- **Status:** delivered
- **Priority:** P2
- **Intended use:** Themed backgrounds and furniture for the larger panels (GDD 12): the Door Book (entrances and visitors), the hire candidate list, the prisoner screen, the Ledger and factions panel, the research tree board, the heist card table. They currently use flat slate boxes (AR-068 gave panels and buttons).
- **Dimensions:** panel backgrounds 960 x 600 px (9-slice friendly with a 32 px border), card frames 256 x 360 px, small ornaments 64 px
- **Grid footprint:** n/a
- **Perspective:** 2D UI flat
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things.
- **Transparency:** alpha blend, centres calm and low contrast so text reads
- **File format:** .png (sRGB)
- **Deliver to:** `assets/ui/panels/`
- **Variants / states:** `door_book_bg` (a leather ledger spread), `hire_list_bg` (a notice board), `prisoner_bg` (stone wall with manacle rings in the corners), `ledger_bg` (ruled paper with a wax stain), `research_board_bg` (corkboard with pinned strings), `heist_table_bg` (map table top with a candle), `card_frame_common`, `card_frame_rare` (gilded), `card_frame_danger` (brick red). Ornaments: `corner_flourish`, `ribbon_banner`, `wax_seal`, `pin`, `string_knot`, `rope_divider`, `bone_divider`, `candle_bullet`.
- **References (original only):** AR-068 chrome and AR-076 art for the palette.
- **Notes:** No text in images.
- **Delivery:** 17 PNGs in assets/ui/panels/ in two batches. Six backgrounds and three open frames, then eight ornaments. [Preview](AR-083-preview.png) and [generation prompts](AR-083-prompts.txt). Dimensions and alpha checked outside Godot.
