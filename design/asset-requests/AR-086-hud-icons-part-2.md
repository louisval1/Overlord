# AR-086: HUD icons part 2: minimap, finance, clock, system and keys

- **Status:** delivered
- **Delivery:** 28 transparent sRGB PNGs, atlas_hud.png and preview.png with a 24 px strip. Clock hand pivots at (64, 64). Keep the spacebar at native width for hint text.
- **Priority:** P2
- **Intended use:** Remaining small HUD art: minimap frame and markers, income and expense arrows for resource tooltips, day and night clock face, notification bell, system buttons (save, load, settings, quit, help), audio and video setting icons, keycap shapes for key hints, and speed control framing.
- **Dimensions:** 48 or 64 px icons, minimap frame 256 x 256, clock 128 x 128
- **Grid footprint:** n/a
- **Perspective:** 2D UI flat
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things.
- **Transparency:** alpha blend, no text
- **File format:** .png (sRGB)
- **Deliver to:** `assets/ui/hud/`
- **Variants / states:** `minimap_frame`, `minimap_player`, `minimap_camera_box`, `minimap_alert_dot`, `minimap_entrance`, `arrow_income`, `arrow_expense`, `arrow_net_zero`, `clock_face_day`, `clock_face_night`, `clock_hand`, `bell_notification`, `bell_muted`, `icon_save`, `icon_load`, `icon_settings`, `icon_quit`, `icon_help`, `icon_audio_music`, `icon_audio_sfx`, `icon_video`, `icon_controls`, `icon_language`, `keycap_small`, `keycap_wide`, `keycap_space`, `icon_pause_menu`, `icon_fullscreen`. Atlas for review.
- **References (original only):** AR-054 and AR-068 style.
- **Notes:** Readable at 24 px.
