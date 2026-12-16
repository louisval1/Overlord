# AR-054: Tool bar and command bar icons

- **Status:** delivered
- **Delivery:** 16 transparent 64 x 64 PNGs and a 256 x 256 atlas in request order. Reviewed at 24 px on wet slate. Attack shows a single upright sword.
- **Intended use:** Small icons in front of the short labels of the bottom tool bar and the unit command bar. The buttons already work with text only; an icon is loaded automatically when the file below exists, so deliveries need no code change.
- **Dimensions:** 64 x 64 px each, drawn to read at 24 px.
- **Grid footprint:** n/a
- **Perspective:** 2D UI flat, front-on glyphs.
- **Color palette:** wet slate `#2A2F36` base, candle gold `#E0A84A` main glyph colour, verdigris `#4F8A7B` for accents. Transparent background, no text in the image.
- **Transparency:** alpha blend, transparent background
- **File format:** .png (sRGB)
- **Deliver to:** `assets/ui/toolbar/<name>.png`
- **Variants / states:** one image per name:
  - Unit commands: `cmd_move`, `cmd_attack`, `cmd_guard`, `cmd_patrol`, `cmd_hold`, `cmd_stance`, `cmd_done`
  - Tools: `tool_select`, `tool_dig`, `tool_remove`, `tool_place_room`, `tool_furniture`, `tool_wall`, `tool_door`, `tool_guard_post`, `tool_patrol_route`
  - Optional second sheet `atlas_toolbar.png` with all of them in a grid for review.
- **References (original only):** a boot step with an arrow (move), a single upright sword (attack), a pennant on a pole (guard), a looping arrow with dots (patrol), a raised open palm (hold), a balanced pair of cuffs and dagger (stance), a pickaxe (dig), a trowel on brick (wall), a barred door (door), a hand cursor (select). Hand-inked catacomb look, thick strokes.
- **Notes:** Louis wants every action to read from its picture first (Attack = a sword, Guard = a flag, Patrol = a looping route, Hold = a raised hand), so make each icon clear at 24 px with no text; the button label stays beside it. Keep the silhouette simple, 2-3 colours per icon. No other game's icons as reference.
