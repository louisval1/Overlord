# AR-087: Environment effect strips: water, weather, ghosts and gas

- **Status:** delivered
- **Delivery note:** Saved all 15 eight-frame sRGB PNG strips in `assets/fx/strips/`. Verified frame sizes and alpha. [Preview](AR-087-preview.png)
  - **Loops** — `flood_edge`, `rain_entrance`, `restless_wisp`, `gas_pocket`, `bat_flutter`, `sconce_flicker`, `eel_ripple`.
  - **One-shots** — `sluice_splash`, `crack_dust`, `wax_drip`, `footstep_puddle`, `door_slam_dust`, `trap_net_snap`, `alarm_ring`, `capture_sparkle`.
- **Priority:** P3
- **Intended use:** Atmosphere that supports gameplay readability: flood water edges, sluice splash, rain at entrances, ghost wisps for the Restless, gas pockets, bat flutter, torch and wall-sconce flicker, falling dust from cracks, dripping wax. Same strip format as AR-069.
- **Dimensions:** 64 x 64 px per frame (water edge and rain 128 x 64), 8 frames in one horizontal strip each
- **Grid footprint:** n/a
- **Perspective:** 2D billboard sprites, transparent
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things. Restless in verdigris with soft glow; gas in sickly gold-green, never brick red.
- **Transparency:** alpha blend, no dark halo
- **File format:** .png strips (sRGB)
- **Deliver to:** `assets/fx/strips/<name>_<frames>f.png`
- **Variants / states:** `flood_edge`, `sluice_splash`, `rain_entrance`, `restless_wisp`, `gas_pocket`, `bat_flutter`, `sconce_flicker`, `crack_dust`, `wax_drip`, `eel_ripple`, `footstep_puddle`, `door_slam_dust`, `trap_net_snap`, `alarm_ring`, `capture_sparkle` (gold ties). Mark loops and one-shots in the note.
- **References (original only):** AR-069 strips for look and weight.
- **Notes:** Strips must tile with identical canvas size.
