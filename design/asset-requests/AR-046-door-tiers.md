# AR-046: Door tiers (built and foundation)

- **Status:** superseded by AR-048 (2026-12-15; final list in `design/walls-and-doors.md` section 7). Do not start.
- **Priority:** P1, high. Louis's door tiers; the game thread is building them as data now with placeholders.
- **Intended use:** Five door tiers, each with a built look and a foundation look (the unbuilt ghost a Runner is about to build). The tiers must be told apart at a glance at far zoom by material and weight: plain wood, reinforced, iron vault, double, hidden.
- **Dimensions:** Single doors span one 1 m wall edge, 2.6 m tall (same as AR-025 `wall_straight`), frame 0.12 to 0.2 m thick. Double door spans 2 m (two edges), 2.6 m tall. Foundation: a low threshold slab 0.15 m tall plus two short posts or stubs 0.5 m tall, same width as the finished door
- **Grid footprint:** 1 x 0 edge (double door 2 x 0), origin on the wall plane at the bottom-centre of the span, facing -Z
- **Perspective:** 3D model, orthographic camera at isometric angle (about 35 degrees down, 45 degrees around); must read at all 4 rotations
- **Color palette:** AR-019 Undercroft palette: wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (close, not orange), verdigris `#4F8A7B`, candle gold `#E0A84A` for emissive only; timber browns desaturated from brick red; iron near soot black. No Watch light
- **Transparency:** none
- **File format:** .glb, one file per piece, metres, Y-up, under 1.8k triangles per piece, flat or simple gradient materials, built by a Blender 5.3 script in tools/asset-pipeline/blender/; add model-preview.png. Single Codex job, models only.
- **Deliver to:** `assets/models/doors/tiers/`; script `tools/asset-pipeline/blender/door_tiers.py`
- **Variants / states:** per tier: `<tier>_closed`, `<tier>_open`, `<tier>_foundation`. Tiers: `wood` (plain planks, light iron straps), `reinforced` (thick planks, heavy iron bands, bolt heads, a crossbar bracket), `vault` (solid dark iron slab, rivets, a large gold-trimmed wheel lock), `double` (two leaves, 2 m wide, matching reinforced style, a central bar), `hidden` (reuse the existing `hidden_door_frame_closed/open` look: re-export as `hidden_closed`, `hidden_open`, and add a `hidden_foundation`: a rough brick footing with a loose stone). Existing `door_closed/open/sealed` in assets/models/doors/ stay for now; `wood_*` should match them in size and be a cleaner, simpler version
- **References (original only):** AR-030 doors; cellar and dungeon doors, bank vault hardware. No other games' assets
- **Notes:** No text. Damaged and breached states are NOT part of this request (M4.5 design may add them; do not make them). Frames and joints must meet the AR-025 straight walls and the AR-047 wall tiers with no gap or overlap (frame depth 0.12 m matching wall thickness; the double door's frame must also align). Branch `codex/door-tiers`. Set Status to `delivered` with the file list and triangle counts.
