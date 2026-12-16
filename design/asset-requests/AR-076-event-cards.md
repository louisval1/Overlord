# AR-076: Event and choice card illustrations

- **Status:** requested
- **Priority:** P3 (M6 and M7)
- **Intended use:** Random event cards with two or three choices (systems-and-loops event table, for example The Unmarked Cart, debt collectors, a Watch bribe offer, a plague rat scare, a drowned-court omen). One 512 x 288 illustration per event.
- **Dimensions:** 512 x 288 px
- **Grid footprint:** n/a
- **Perspective:** 2D painted illustration, lantern light, calm lower third for text
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things.
- **Transparency:** opaque
- **File format:** .png (sRGB)
- **Deliver to:** `assets/ui/events/<event_id>.png`
- **Variants / states:** one image per row of the events table in `design/theme-undercroft/systems-and-loops.md` (find the heading by grep for "Unmarked Cart"; about 12 to 20 events). Name files by a snake_case slug of the event title and list the mapping in the delivery note.
- **References (original only):** AR-067 card art style.
- **Notes:** No text in images. No close-up faces.
