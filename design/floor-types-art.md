# Floor types: art direction (Undercroft)

> **Current design lives in [the GDD](GDD.md).** If this file disagrees with the GDD, the GDD wins. This file keeps the detail and the history.

Status: DRAFT for Louis. Art director proposal. Louis's examples (tile, brick, wood, dirt) were "only examples", so this set keeps those four ideas but renames them to fit the catacombs. Builds on AR-025 (delivered `floor_tile.glb` per zone, 126 triangles, 1 x 1 x 0.1 m).

## 1. The set (7 floors)

Palette base: soot `#1A1A1F`, slate `#2A2F36`, brick `#8A3B2E`, verdigris `#4F8A7B`, gold `#E0A84A` (emissive or flecks only), parchment `#C9B48A`. Floors stay the darkest layer so furniture and Runners pop. Only the Watch uses `#CFE3F0`, never on floors.

| # | Name | Lore reason | Look and hexes | Wear and variation | Far zoom read | Fits |
|---|---|---|---|---|---|---|
| 1 | **Dug flagstone** (exists) | Delver-cut stone, the default of the whole warren | Rough slabs `#1A1A1F`, joints `#0F0F12`, slate chips `#2A2F36` | Chipped corners, one cracked slab in a variant | Near-black, fine grid | Corridors, Holding Cells, any zone |
| 2 | **Packed earth** | Bare ground where the crew never paved; burial floors under straw | `#2B241E` base, `#3A3026` clods, `#5A4A36` straw flecks | Footpath dips, scattered straw, dry cracks | Warm brown, no grid | Bunks, Cells (cheap option) |
| 3 | **Barge plank** | Black oak planks reused from wrecked canal barges | Boards `#2E2620` with `#1A1A1F` gaps, nail dots `#5C5C63` | Knife scars, one worn lane, pale patch for old spills | Strong parallel lines, clearly different from stone | Table, Bunks, Cellar Kitchen (bench side) |
| 4 | **Herringbone brick** | Merchant-quarter brick, the dignified floor of old money | `#8A3B2E` desaturated toward `#6E3329`, mortar `#2A2F36` | Soot-darkened bricks, sunken bricks, no orange cast | Red-brown zigzag, the warmest floor | Kitchen, Table |
| 5 | **Wet slate** | Sluice seep and condensation near the oil tank | `#2A2F36` slabs, damp sheen, verdigris film `#4F8A7B` at 15% | Puddle patches (a gloss variant), drips | Cool blue-grey with a teal hint | Cistern |
| 6 | **Chequer tile** | A dry merchants' vault floor, cracked glaze | Alternating `#C9B48A` (muted to 60%) and `#1A1A1F`, hairline cracks | Missing tiles show earth, gold fleck on one variant | Light chequer, the brightest floor, use sparingly | Hoard, Table |
| 7 | **Bone-chip cobble** | Ossuary paving, crushed old burials set in lime | Pale chips `#B8AD94` at 25% in `#2A2F36` cobbles | Vertebra or jaw hint on one variant only | Speckled grey | Bunks (niche theme), Holding Cells, Long Table |

Later list: rush matting, rubble, saint mosaic, flooded water floor, rune-carved slab.

## 2. Tile rules (all floors)

- 1 tile = 1 m, 1 x 1 x 0.1 m, origin bottom-centre, Y-up, same as AR-025. Seamless in any rotation: no pattern crosses the tile edge, edge profile identical on all four sides, no bevel or gap.
- 3 variants per floor (`a` is the plain base, `b` and `c` add wear). The game picks a variant by cell hash so repeats do not form stripes. Use at most one "feature" variant (crack, puddle, bone) in about 1 of 6 cells.
- Joints and plank gaps are darker than the surface, never lighter. Contrast with furniture stays high.
- Walls (AR-048 / AR-025) sit on the tile edge. Floor geometry stops at the tile edge, with no wall overlap. Wall base shadow is baked in the wall, not the floor.
- Flat or gradient materials only, shared with the room materials, under 200 triangles per tile. No text.
- Zone identity is no longer the accent colour alone. The floor type carries material, and the zone type keeps its small accent only on the default floor of that zone.

## 3. Defaults per zone (player may change)

| Zone | Default floor | Other good choices |
|---|---|---|
| Table | Barge plank | Herringbone brick, Chequer tile |
| Bunks | Packed earth | Barge plank, Bone-chip cobble |
| Kitchen | Herringbone brick | Dug flagstone, Barge plank |
| Cistern | Wet slate | Dug flagstone |
| Hoard | Chequer tile | Dug flagstone, Herringbone brick |
| Holding Cells | Dug flagstone | Packed earth, Bone-chip cobble |
| Corridor (plain dug) | Dug flagstone | none (not changeable) |

All floors are allowed in all zones. Cost: same per tile for every floor in this pass (a cost tier is a later knob).

## 4. Art list (first batch)

Format: .glb, one file per tile, built by Blender script like AR-025. Script: `tools/asset-pipeline/blender/floor_types.py`.

Folder: `assets/models/floors/<floor_id>/`. Files:
- `floor_tile_a.glb`, `floor_tile_b.glb`, `floor_tile_c.glb` per floor, 7 floors, 21 tiles.
- Floor ids: `dug_flagstone`, `packed_earth`, `barge_plank`, `herringbone_brick`, `wet_slate`, `chequer_tile`, `bone_cobble`.
- `floor_ghost.glb` in `assets/models/floors/` (1 file): the "foundation" ghost tile, same 1 x 1 x 0.1 footprint, one flat translucent material, reused for every floor while it is being built. Colour tint is done in Godot (no art per floor).
- Preview: `model-preview.png` per floor (3 x 3 sample), cheap.

Existing `assets/models/zones/<zone>/floor_tile.glb` stay as the fallback until wiring lands, then are retired. `dug_flagstone` re-uses the existing `zones/dug/floor_tile.glb` look as variant `a`.

Optional, later: edge or transition tiles between floors (about 6 per pair). Not in batch 1: use a hard cut with a dark joint line (tile edges are already dark), which reads fine at 2.5D.

Total batch 1: 22 glb plus 7 previews.

## 5. AR outline (for Louis to write)

Title: AR-0xx: Floor types (7 floors, 3 variants each, foundation ghost).

Notes text: "Seven floors for zone painting, replacing one floor per zone. Per floor three seamless 1 x 1 m tiles, 0.1 m thick, origin bottom-centre, edge geometry identical on all four sides, no accent crossing the tile edge, joints darker than the surface, usable in any rotation. Variant a is the clean base, b and c add wear, and c may carry one feature (crack, puddle, bone hint) that stays inside the tile. Palette: soot `#1A1A1F`, slate `#2A2F36`, brick `#8A3B2E` desaturated, verdigris `#4F8A7B` film only on wet slate, parchment `#C9B48A` muted to 60% on chequer tile, candle gold flecks only on one chequer variant. Floors must be the darkest layer in the room and keep contrast with furniture. Add one translucent foundation ghost tile (floor_ghost.glb), same footprint. Under 200 triangles per tile, flat or gradient materials shared with room materials, no text. Wire into Godot is Claude's job. Files under assets/models/floors/<floor_id>/floor_tile_a/b/c.glb. One new script floor_types.py. Include model-preview.png per floor. Single Codex job, models only, no concept stage."

## 6. Open choices for Louis

1. **Floor change after painting.** Recommendation: let the player repaint a zone's floor with a floor brush on built tiles (a Runner swaps it, pays the cost, no refund). The alternative, floor chosen only when the zone is painted, is simpler but frustrating. Recommend the brush.
2. **Do floors change the price or the mood?** Recommendation: looks only in this pass (same cost, no effect), and revisit with the codex of effects (for example Chequer tile raising Hoard prestige) after the playtest gate.
