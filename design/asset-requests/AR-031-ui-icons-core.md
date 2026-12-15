# AR-031: UI icons: resources, needs, orders, stances

- **Status:** requested
- **Priority:** P1. Needed by M4 to M4.5. Forecast art: made ahead of the code, so only stable designs; wiring into Godot is Claude's job.
- **Intended use:** P1. The HUD and command bar. Each icon's greyscale silhouette must differ from the others and read at 32 px.
- **Dimensions:** 64 x 64 px each, plus an atlas (one row per group)
- **Grid footprint:** n/a
- **Perspective:** 2D UI flat
- **Color palette:** AR-019 Undercroft palette (design-bible §14): wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (keep close, not orange), verdigris `#4F8A7B`, candle gold `#E0A84A` emissive only, Watch light `#CFE3F0` only on the Watch
- **Transparency:** alpha blend
- **File format:** PNG (sRGB), built-in image generation
- **Deliver to:** assets/ui/icons/ (resources/, needs/, orders/, stances/)
- **Variants / states:** see Pieces
- **References (original only):** AR-019 to AR-023 style; damp brick catacombs, tallow candles, rope and rough timber. No other games' assets.
- **Notes:** No text or lettering. Original designs only. Branch `codex/ar-031-ui-icons-core`. Set Status to `delivered` when done and note the file list.

## Pieces
2D UI flat, transparent background, sRGB PNG, dark outline, bone white and candle gold with verdigris for information and brick red for danger. Resources (6): coin, lamp oil, supplies, materials, blueprints, suspicion. Needs (3): rest, food, loyalty. Orders (7): move, attack, capture, guard, hold, seal door, retreat. Stances (3): capture, kill, hold. Separate files named by meaning plus `atlas_<group>.png`. Uses built-in image generation (no 3D, no Blender); keep a consistent hand-drawn chalk-mark style as in AR-024.
