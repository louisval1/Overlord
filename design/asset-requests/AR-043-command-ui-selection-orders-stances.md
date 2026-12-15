# AR-043: Command UI: selection ring, order markers, stance icons

- **Status:** delivered
- **Intended use:** Feedback for selecting and ordering units (box-select, right-click orders, stances). A ring on the ground under each selected unit, a marker on the floor where an order will happen, a dotted-line segment style for queued orders, and three stance icons on the selection card. Must read at the game's widest zoom-out. Placeholders (flat coloured circles and letters) are in use until this lands; keep the same meanings.
- **Dimensions:** Selection ring: 1.0 m outer diameter ring, 0.08 m wide, as a flat ground mesh (.glb) and as a 128 × 128 px PNG for UI use; order markers 96 × 96 px each; stance icons 64 × 64 px each; dotted line dot 16 × 16 px; box-select frame 9-slice 96 × 96 px (corner 16 px)
- **Grid footprint:** selection ring 1 × 1 tile; order markers 1 × 1 tile when billboarded on the floor; others n/a
- **Perspective:** ring and markers are flat on the floor in the 3D view (viewed at the isometric angle); stance icons and frame are 2D UI flat
- **Color palette:** bone white `#E8E0CC` ring (tinted in code per team: crew warm, hostile cold); candle gold `#E0A84A` order accents; brick red `#8A3B2E` attack and kill; verdigris `#4F8A7B` capture and hold; wet slate `#2A2F36` icon backplate; dark outline on every icon. Each silhouette must differ from the others in greyscale
- **Transparency:** alpha blend, transparent background
- **File format:** .png (sRGB) for 2D, plus `selection_ring.glb`
- **Deliver to:** `assets/ui/command/` (`selection_ring.png`, `selection_ring.glb`, `order_<kind>.png`, `stance_<kind>.png`, `queue_dot.png`, `box_select_frame.png`, atlas `command_atlas.png`)
- **Variants / states:** order markers (6): `move` (chevron), `attack` (crossed cudgels), `capture` (net knot), `guard` (shield), `seal_door` (cross bar), `unseal_door` (open bar); stance icons (3): `capture` (net), `kill` (crossed cudgels, red), `hold` (planted boot or square stone); ring states: selected, hovered (dashed), and group-numbered badge 1 to 5 (5 small digit plates, bone on slate)
- **References (original only):** thieves'-guild chalk marks, tavern signs, cellar tally marks. No other games' assets
- **Notes:** The digit plates are the only text in this set (numerals 1 to 5, no letters). No other text. Group badges must stay readable at 24 px. Priority when several apply (code, for info): kill over capture over hold on the card.


> **Reconcile note (M4.5 planning):** Overlap: AR-031 (UI icons) already covers order and stance icons; this request adds only the selection ring and the in-world order markers. Drop duplicated icons.

## Delivery

`tools/asset-pipeline/blender/selection_ring.py` builds `assets/ui/command/selection_ring.glb` (192 triangles, 1 m diameter, 0.08 m band) and renders `model-preview.png`. Triangle counts are N/A for all PNGs. AR-031 supplies the command-bar and stance icons.

`assets/ui/command/command_atlas.png` (576 × 240) contains these separate files at the listed top-left pixel coordinates.

- From (0, 0), every 96 px horizontally — `order_move.png`, `order_attack.png`, `order_capture.png`, `order_guard.png`, `order_seal_door.png`, `order_unseal_door.png`.
- At (0, 104) and (128, 104) — `selection_ring.png`, `selection_ring_hovered.png`. At (264, 104) — `box_select_frame.png` (16 px corners). At (368, 160) — `queue_dot.png`.
- From (368, 104), every 32 px horizontally — `group_badge_1.png`, `group_badge_2.png`, `group_badge_3.png`, `group_badge_4.png`, `group_badge_5.png` (24 px each).
