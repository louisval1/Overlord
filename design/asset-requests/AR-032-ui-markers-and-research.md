# AR-032: Alert icons and research marks

- **Status:** delivered
- **Priority:** P1/P2 (after AR-031 approved). Needed by M4.5 and M5. Forecast art: made ahead of the code, so only stable designs; wiring into Godot is Claude's job.
- **Intended use:** P1/P2. Event feed and map overlay: alerts must pop against dark rock; research marks label the three research branches.
- **Dimensions:** 64 x 64 px each (markers 128 x 128)
- **Grid footprint:** n/a
- **Perspective:** 2D UI flat
- **Color palette:** AR-019 Undercroft palette (design-bible §14): wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (keep close, not orange), verdigris `#4F8A7B`, candle gold `#E0A84A` emissive only, Watch light `#CFE3F0` only on the Watch
- **Transparency:** alpha blend
- **File format:** PNG (sRGB), built-in image generation
- **Deliver to:** assets/ui/icons/alerts/, assets/ui/research/
- **Variants / states:** see Pieces
- **References (original only):** AR-019 to AR-023 style; damp brick catacombs, tallow candles, rope and rough timber. No other games' assets.
- **Notes:** No text or lettering. Original designs only. Branch `codex/ar-032-ui-markers-and-research`. Set Status to `delivered` when done and note the file list.

## Pieces
2D, transparent PNG, same style as AR-031. Alerts: intruder sighted, trap fired, captive escaping, door breached, raid warning (Watch light blue-white allowed here only for the Watch). Research: Arcane Lore, Alchemy, Craft.

## Delivery
Transparent sRGB PNGs. Each single-row atlas follows the file order below. Triangle count for every listed piece is N/A (2D).

- `assets/ui/icons/alerts/` (64 × 64) — intruder_sighted.png, trap_fired.png, captive_escaping.png, door_breached.png, raid_warning.png, atlas_alerts.png
- `assets/ui/icons/alerts/` (128 × 128) — marker_intruder_sighted.png, marker_trap_fired.png, marker_captive_escaping.png, marker_door_breached.png, marker_raid_warning.png, atlas_markers.png
- `assets/ui/research/` (64 × 64) — arcane_lore.png, alchemy.png, craft.png, atlas_research.png
