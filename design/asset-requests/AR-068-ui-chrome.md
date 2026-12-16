# AR-068: UI chrome: panels, buttons, top bar, feed, cursors

- **Status:** delivered
- **Priority:** P1 (HUD currently uses flat theme styles)
- **Intended use:** A hand-made skin for the existing HUD (GDD 12): slate panels with candle-gold edges, replacing flat boxes. Wired through Godot StyleBoxTexture, so each piece must be 9-slice friendly.
- **Dimensions:** panel 96 x 96 px with a 24 px border (9-slice); button 64 x 32 px in 4 states; others as listed
- **Grid footprint:** n/a
- **Perspective:** 2D UI flat
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things.
- **Transparency:** alpha blend
- **File format:** .png (sRGB)
- **Deliver to:** `assets/ui/chrome/`
- **Variants / states:** `panel_slate`, `panel_dark`, `panel_tooltip`, `panel_alert` (brick red edge), `button_gold` and `button_slate` (normal, hover, pressed, disabled), `tab_active`, `tab_idle`, `top_bar` (strip, tileable horizontally), `event_feed_row`, `progress_bar_frame` and `progress_bar_fill`, `scroll_bar`, `check_on`, `check_off`, `divider_horizontal`, `speed_pause`, `speed_1x`, `speed_2x`, `speed_3x`, `view_auto` and `view_topdown` (the camera view toggle icons, 64 px, Auto and Top-down), `view_rotate_left`, `view_rotate_right`. Cursors (32 px with a hotspot note): `cursor_default`, `cursor_dig`, `cursor_build`, `cursor_select`, `cursor_move`, `cursor_attack`, `cursor_forbidden`.
- **References (original only):** wet slate with brass corner studs, rope-wrapped edges, wax drips. Existing icons in `assets/ui/icons/` for line weight.
- **Notes:** Nothing glossy or sci-fi. Text is drawn by the game, keep centres empty.

- **Delivery:** 37 sRGB RGBA sprites and preview.png in assets/ui/chrome/. Preview shows 24 px panel slices and four repeats of top_bar. Button states run normal, hover, pressed, disabled from left to right.
- **Suggested slice margins (px):** panels 24, buttons and feed 10, tabs 12, progress frame 6, fill 3, scroll thumb 6, divider 10 horizontally. Inset fill 4 horizontally and 3 vertically.
- **Cursor hotspots (x, y from top left):** default (6, 4), dig (3, 21), build (5, 14), select (10, 2), move/attack/forbidden (16, 16).
