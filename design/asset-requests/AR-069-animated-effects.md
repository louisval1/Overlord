# AR-069: Furniture animation strips and small effects

- **Status:** delivered
- **Priority:** P2 (polish backlog; Louis asked for hearth fire and bubbling cauldron)
- **Intended use:** Simple living details: the kitchen hearth fire, the bubbling cauldron, candle flicker, dripping water, dust and rubble when digging, trap spring puffs, a bell swing, a sparring hit spark, a coin sparkle, a Z for sleepers, a thought bubble for needs.
- **Dimensions:** 64 x 64 px per frame (the fire and cauldron 128 x 128), 8 frames in one horizontal strip each
- **Grid footprint:** n/a
- **Perspective:** 2D billboard sprites that face the camera, transparent
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things. Fire uses candle gold and brick red only.
- **Transparency:** alpha blend, premultiplied-friendly (no black halo)
- **File format:** .png strips (sRGB) plus a 4-frame low-cost variant for the cauldron if useful
- **Deliver to:** `assets/fx/strips/<name>_<frames>f.png`
- **Variants / states:** `hearth_fire`, `cauldron_bubble`, `candle_flame`, `drip`, `dig_dust`, `rubble_puff`, `trap_spring_puff`, `bell_swing` (6 poses), `hit_spark`, `coin_sparkle`, `sleep_z`, `need_bubble_food`, `need_bubble_rest`, `need_bubble_fun`, `alarm_pulse`, `smoke_wisp`.
- **References (original only):** none beyond mood. Looping where it makes sense, and mark one-shots in the delivery note.
- **Notes:** Claude will play strips with a small sprite animator. Frames must tile with identical canvas size.

- **Delivery (2026-12-16)** — 16 transparent strips plus the four-frame cauldron alternate. Play drip, dig_dust, rubble_puff, trap_spring_puff, hit_spark and coin_sparkle once per event. Loop the rest, including the six-pose bell while ringing. [Frame preview](AR-069-preview.png).
