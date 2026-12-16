# AR-050: Floor types (7 floors, 3 variants, foundation ghost) and hallway furniture (10 pieces)

- **Status:** in progress
- **Floor delivery:** 21 tiles plus foundation ghost, seven 3 x 3 previews and an overview in `assets/models/floors/`. Hallway furniture remains open. Triangle counts (a/b/c) are dug flagstone 94/110/122, packed earth 96/106/128, barge plank 159/163/172, herringbone brick 149/159/162, wet slate 74/128/177, chequer tile 124/140/142 and bone cobble 164/180/190. Ghost is 12 triangles.
- **Intended use:** Floors paint zones (design/floors-and-hallways.md section 1; art direction in design/floor-types-art.md, which stays the style source). Hallway furniture furnishes the new Hallway zone (same doc, section 2). Hallways are 1 m wide or more, so every piece must read at far zoom and never look like it blocks the walkway.
- **Dimensions:** Floors: 1 x 1 x 0.1 m tiles. Hallway pieces below, in metres (W x D x H).
- **Grid footprint:** Floors 1 x 1. Pieces: floor pieces as listed; **wall pieces are 1 x 0 edge pieces** (origin on the wall plane at Y = 0, facing -Z away from the wall, like AR-045); the overhead piece is 1 x 1 and takes no floor space.
- **Perspective:** 3D models, orthographic isometric camera (about 35 degrees down, 45 degrees around).
- **Color palette:** AR-019 Undercroft palette: soot `#1A1A1F`, slate `#2A2F36`, brick `#8A3B2E` (desaturated), verdigris `#4F8A7B` (film on wet slate only), candle gold `#E0A84A` (emissive flames and flecks only), parchment `#C9B48A` (chequer tile muted to 60 percent). Floors are the darkest layer. Watch light blue never appears.
- **Transparency:** none, except `floor_ghost.glb` (one flat translucent material, tinted in Godot).
- **File format:** .glb, metres, Y-up, origin bottom-centre, under 200 triangles per floor tile and under 1.5k per hallway piece, flat or gradient materials shared with the room materials, no text.
- **Deliver to:** `assets/models/floors/<floor_id>/floor_tile_a.glb`, `_b`, `_c` for the 7 floor ids `dug_flagstone`, `packed_earth`, `barge_plank`, `herringbone_brick`, `wet_slate`, `chequer_tile`, `bone_cobble`; `assets/models/floors/floor_ghost.glb`; `assets/models/hallway/<piece>.glb` (list below); `model-preview.png` per floor and one `assets/models/hallway/model-preview.png`; scripts `tools/asset-pipeline/blender/floor_types.py` and `tools/asset-pipeline/blender/hallway_furniture.py`.
- **Variants / states:**

| File (assets/models/hallway/) | Mount | Size (W x D x H, m) | States and notes |
|---|---|---|---|
| `hanging_lantern.glb` | overhead, 1x1 | 0.35 x 0.35 x 0.5 | Hangs from a short chain; **top no higher than 1.4 m** (3D view cuts walls at 1.4 m). Separate `flame` mesh |
| `brazier.glb` | floor 1x1 | 0.7 x 0.7 x 1.0 | Iron bowl on three legs; separate `flame` mesh (taller flame) |
| `bench.glb` | floor 2x1, slim | 2.0 x 0.45 x 0.5 | Sits against a wall side; leaves visible walk lane; own hallway design, not the kitchen bench |
| `banner_plain.glb`, `banner_guild.glb` | wall 1x0 | 0.6 x 0.05 x 0.9 | Hangs from a rod, top at 1.35 m; guild skin carries an abstract mark (no text, no letters) |
| `statue_niche.glb` | wall 1x0 | 0.9 x 0.3 x 1.2 | Recessed alcove with a hooded figure on a plinth; no inscription |
| `rug_runner_mid.glb`, `rug_runner_end.glb` | floor 1x1 | 1.0 x 1.0 x 0.02 | Seamless along its length (a line is drawn from mid tiles with an end at each tip, rotated by code); frayed fringe on the end only; 2 colour skins as `_a` and `_b` suffix optional |
| `trap_mount.glb` | floor 1x1 | 0.6 x 0.6 x 0.12 | Iron plate with a hinge slot and a stub spring; the bell and net traps (AR-029) sit on it, so keep its top flat |
| `guard_post.glb` | floor 1x1 | 0.7 x 0.7 x 1.2 | Lintel-height post with a spear rack and a hooked lantern bracket; reads as "stand here" |
| `signal_bell_idle.glb`, `signal_bell_ringing.glb` | wall 1x0 | 0.35 x 0.25 x 0.5 | Bracket-hung bell; ringing is a swung pose with a pale arc mark |
| `crate_stack.glb` | floor 1x1 | 0.9 x 0.9 x 0.9 | Two stacked crates and a sack; reads as storage, not as the Hoard chest |

  Reused, not requested: `assets/models/lamps/wall_sconce.glb` (AR-045) is the hallway sconce.
- **References (original only):** old cellar tunnels, guild hall corridors, hooded saints in wall niches, iron brackets and braziers in crypts. No other games' assets.
- **Notes:** Floors, from the art director's Notes (design/floor-types-art.md section 5): "Seven floors for zone painting, replacing one floor per zone. Per floor three seamless 1 x 1 m tiles, 0.1 m thick, origin bottom-centre, edge geometry identical on all four sides, no accent crossing the tile edge, joints darker than the surface, usable in any rotation. Variant a is the clean base, b and c add wear, and c may carry one feature (crack, puddle, bone hint) that stays inside the tile. Palette: soot `#1A1A1F`, slate `#2A2F36`, brick `#8A3B2E` desaturated, verdigris `#4F8A7B` film only on wet slate, parchment `#C9B48A` muted to 60% on chequer tile, candle gold flecks only on one chequer variant. Floors must be the darkest layer in the room and keep contrast with furniture. Add one translucent foundation ghost tile (floor_ghost.glb), same footprint. Under 200 triangles per tile, flat or gradient materials shared with room materials, no text." `dug_flagstone` variant a re-uses the `zones/dug/floor_tile.glb` look. Hallway pieces must stay visually narrow enough that a 1 m hallway still shows a clear walk lane; the pieces are walkable in the game. Total: 22 floor glb plus 13 hallway glb (35) and 8 previews. Wire-up into Godot is Claude's job. Single Codex job, models only, no concept stage. Branch `codex/floors-and-hallway`. Set Status to `delivered` with triangle counts.

> **Reconcile note:** AR-049 (underground floor variants: earth, flagstone, gravel, wet, rubble, bones, for dug ground) overlaps the floor types here. AR-049 is the dug-ground look; AR-050 is the painted zone and hallway floors. Reuse AR-049 textures where the names match (packed earth, flagstone, wet slate) instead of redrawing them.
