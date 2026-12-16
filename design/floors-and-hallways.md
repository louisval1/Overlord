# Floors and hallways (Louis, 2026-12-16)

> **Current design lives in [the GDD](GDD.md).** If this file disagrees with the GDD, the GDD wins. This file keeps the detail and the history.

Status: DRAFT, decided for Louis except the 3 choices in section 6. Builds on `design/floor-types-art.md` (art director), `design/zones-and-furniture.md` (zones, furniture), `design/walls-and-doors.md` and `design/m45-intruders-and-command.md`. Sizes are XS to L. Every number is a starting value in data. Like all M4.5 work it waits for the playtest gate KEEP.

## 1. Floors (every number lives in `assets/data/floors.json`)

### 1.1 The set: confirmed, with two changes
The art director's 7 floors stay: dug flagstone, packed earth, barge plank, herringbone brick, wet slate, chequer tile, bone-chip cobble. They cover Louis's tile, brick, wood and dirt. Changes:
1. **The Lamp Cistern is retired** (README, 2026-12-15), so wet slate loses its home. Wet slate becomes the default of **Holding Cells** (damp dungeon, strong look).
2. **Plain dug corridor is not paintable.** The Hallway zone (section 2) is how you give a corridor a floor. This keeps one rule: floors belong to zones.

### 1.2 Cost, build time, effect

Coin and Supplies are per tile. The zone's own paint cost (5 Coin, Table 10, Hallway 3) stays as today. **A zone's default floor is free; any other floor pays its price on top.** Supplies are scarce (cap 50 plus furniture), so they are fractions per tile; the total for one paint action is rounded up.

| Floor | Coin/tile | Supplies/tile | Build s/tile | Effect |
|---|---|---|---|---|
| Dug flagstone | 0 | 0 | 0.5 | none |
| Packed earth | 0 | 0 | 0.5 | none; quiet (step noise 0) |
| Barge plank | 2 | 0.25 | 1.0 | Bunks only: rest recovery x1.10; step noise 2 |
| Herringbone brick | 4 | 0.5 | 1.5 | none; step noise 1 |
| Wet slate | 2 | 0.25 | 1.0 | none in V1; step noise 2 |
| Chequer tile | 6 | 0.5 | 1.5 | none; step noise 1 (the luxury look) |
| Bone-chip cobble | 3 | 0.25 | 1.0 | step noise 3 |

Examples: Bunks 20 tiles in plank = 40 Coin and 5 Supplies. Kitchen 3x3 in brick = 36 Coin and 5 Supplies (4.5 rounded up).

**Effects, V1 or Later (each must add a real decision):**
- **V1: `rest_mult`** (plank in Bunks, x1.10). You spend Supplies for faster sleep. Reads in the Bunks panel as "Rest x1.10". One multiplier on the existing bed recovery (+400 per day, `m4-economy-and-needs.md` section 6).
- **V1b (after S06, not in the slice): `step_noise`.** An intruder standing on a cell is **heard** by any awake crew within `step_noise x 2` cells: it shows as a last-known marker (no ping, no sighting). Values 0 to 3 give 0, 2, 4, 6 cells. Decision: a quiet earth hallway is cheap but gives no warning; a bone cobble hallway is an alarm floor (this is the fog-of-knowledge tie: sound reveals position, never knowledge of your layout). Crew are not affected.
- **Later:** wood burns, wet slate slows crew by 5 percent, light reveals a trap to intruders, Hoard prestige for chequer tile (art director's open choice 2), edge transition tiles.

### 1.3 Repaint rules
- **Floor brush** (new tool, hotkey F): drag a rectangle over built tiles of one zone. Only tiles whose floor changes are charged. Pay Coin and Supplies up front, floor ghost (`floor_ghost.glb`, tinted per floor in Godot) appears, the old floor works until a Runner finishes.
- A Runner does a `repaint_floor` job per chunk of at most 6 tiles. Priority is below building, same as `reset_trap`.
- **No refund** when a floor is replaced (decided, art director agrees). Repainting back to the zone default costs nothing but still takes a Runner. Cancelling an unbuilt ghost refunds 100 percent, like rooms.
- Painting a zone: pick type, then floor (default preselected). Floors are stored **per cell**, so patchwork is allowed. The 3 variants are picked by cell hash; the feature variant (crack, puddle, bone) shows in about 1 of 6 cells.
- Removing a zone removes its floors with no extra refund.

### 1.4 Which zones allow which floors (D = default, x = not allowed)

| Zone | Flag | Earth | Plank | Brick | Slate | Chequer | Cobble |
|---|---|---|---|---|---|---|---|
| Guildmaster's Table | plank D | x | D | ok | ok | ok | ok |
| Bone Bunks | earth D | D | ok | ok | ok | ok | ok |
| Cellar Kitchen | brick D | ok | ok | D | ok | ok | ok |
| Fence's Hoard | chequer D | ok | ok | ok | x | D | ok |
| Holding Cells | slate D | ok | ok | x | D | x | ok |
| Hallway | flagstone D | ok | ok | ok | ok | ok | ok |
| Later zones | crypt brick, nook plank, long table cobble | | | | | | |

Flagstone is allowed everywhere. Reasons: no dirt under the Guildmaster's seat; damp slate spoils goods in a Hoard; cells are not dignified (no brick or chequer). Data: `rooms.json` per type gets `default_floor` and `blocked_floors`.

### 1.5 Data, code, tests
- **`assets/data/floors.json`:** `_doc`, `repaint` {`chunk_tiles` 6, `refund` 0, `job_type` "repaint_floor"}, `floors.<id>`: `display_name`, `coin_per_tile`, `supplies_per_tile`, `build_seconds_per_tile`, `rest_mult`, `step_noise`, `ghost_tint`, `variants` (3 glb paths), `feature_one_in` 6. Plus `step_noise_hear_cells_per_point` 2. `jobs.json` gets `repaint_floor`.
- **Code:** new `src/core/rooms/floor_catalog.gd`, `src/core/rooms/floor_painter.gd` (validate, price, apply); edit `src/core/rooms/placed_room.gd` (per-cell floor id), `room_cost.gd` (surcharge), `placement_validator.gd` (blocked floors), `room_catalog.gd`, `src/core/jobs/jobs_config.gd`, `src/view/map_view.gd` (draw variant by cell hash), `src/ui/palette_text.gd`.
- **Tests (`tests/unit/rooms/`):** every floor loads; default free, non-default priced and rounded up; blocked floor refused with reason; repaint charges only changed tiles and never refunds; cancel refunds 100 percent; variant pick deterministic per cell; rest_mult applies in Bunks only; heard radius by step_noise.
- **Evidence (`production/qa/evidence/floors/`):** all 7 floors in one room at far and near zoom; brush palette; ghost during repaint; patchwork zone; a Bunks zone panel showing Rest x1.10.

## 2. Hallway zone

### 2.1 What it is and what it adds
A zone type `hallway` painted over **built dug floor**, width 1 or more, any length (`min_size` [1,2], orientation-free; no maximum), **3 Coin per tile**, no Supplies, removable, tier 0. It must connect to the Table by floor like any zone. It gives nothing by itself, like every zone, but beyond a plain dug corridor it adds: (a) a **floor choice**, (b) **its own furniture** (below), (c) **trap mounts** and guard posts, (d) a named, selectable area (info panel, door-set group). It requires no piece. A hallway can cross doors: barriers live on edges and zones never own them (walls-and-doors 5.2).

### 2.2 Pieces (`furniture.json` zone type `hallway`)
Mounts: **floor** (a cell footprint), **wall** (an edge, 1 x 0, on a rock or wall-barrier edge; never a door edge), **overhead** (cell centre, ceiling, takes no floor space). A wall piece whose wall is breached or removed is removed with a 50 percent refund. Pieces with an effect: Coin and Supplies are paid at placement like all furniture.

| Piece | Mount, footprint | Cost | Req | Effect |
|---|---|---|---|---|
| `wall_sconce_hall` (AR-045 art) | wall, 1x0 | 12 + 0 | no | Light radius 2 |
| `hanging_lantern` | overhead, 1x1 | 20 + 1 | no | Light radius 3 |
| `brazier` | floor, 1x1 | 30 + 2 | no | Light radius 4 (best, dearest) |
| `bench` | floor, 2x1, slim | 10 + 1 | no | Loyalty points 1 |
| `banner` (plain and guild-mark skins) | wall, 1x0 | 8 + 0 | no | Loyalty points 1 |
| `statue_niche` | wall, 1x0 | 24 + 2 | no | Loyalty points 3; one per hallway |
| `rug_runner` | floor, 1x1, drag a line | 5 + 0 per tile | no | Crew speed x1.05 on the cell; step noise -1 (min 0) |
| `trap_mount` | floor, 1x1 | 10 + 1 | no | A bell or net trap on it resets in 3 s (not 5) and rings every 5 s (not 10) |
| `guard_post` | floor, 1x1; must touch a door edge | 25 + 2 | no | A Lookout on Guard here engages within 6 cells (not 4) and sees within 7 (not 6) |
| `signal_bell` | wall, 1x0 | 20 + 1 | no | An intruder within 3 cells rings it: amber ping at the bell and the intruder is marked seen for 20 s; 12 s re-arm. Needs no Lookout |
| `crate_stack` | floor, 1x1 | 12 + 0 | no | +10 Supplies cap |

That is 11 pieces (10 new art, 1 reused). The brief's "sconce brackets" is the sconce; "guild marker" is the banner's second skin; "door lintel" is the guard post.

### 2.3 How the effects plug into existing systems
- **Light:** each lit piece lights cells within its radius along walkable hallway cells (doors block light, walls-and-doors 3.8). It feeds `LightQuery.is_lit(cell)` (backlog G5), so a lit cell shows intruders to everyone (m45 spec 6, "standing on a lit cell is seen"). Cost is Coin only, so light is the cheap way to watch a corridor without a Lookout. The existing zone `adds.lamps` (speed bonus) is unchanged.
- **Loyalty from decor (Loyalty is the one happiness stat; there is no separate morale):** all built hallway Loyalty points are added up. At day change (after wages and care, `m4-economy-and-needs.md` section 7) every Runner and Lookout gets `+1 Loyalty` per `loyalty_points_per_loyalty` (4) points, capped at `loyalty_cap_per_day` (1). It is a small, visible, capped way to offset a bad week without changing pay. (Choice 3.)
- **Traps:** trap placement today is "built corridor cell, not inside a room" (m45 spec 5). Change: **hallway cells count as corridor.** Mount is optional. S04 reads `mounted` from the cell.
- **Doors and chokepoints:** the guard post must touch a door edge, so it rewards defending a door instead of a random wall. Light stops at closed doors. A bell near a door gives warning before the pick roll finishes (pick 5 s).
- **Movement and pathing (V1):** **all hallway furniture is walkable**, same as the zones pass (no nav rework; S03g owns `nav_grid.gd`). Benches and crates do not narrow a corridor in V1. Data key `blocks_move` exists, default false for all pieces, so a later pass can make a statue or crate block; the rule then is "never close the last open cell of a cross-section", checked by `src/core/rooms/connectivity.gd`.
- **Anti-degenerate:** (1) corridor blocking is impossible in V1 and refused later by the cross-section rule. (2) Decor Loyalty capped +1 per day, so banner spam stops paying after 4 points. (3) One trap per cell; mounts are optional and cost, not free power. (4) Statue niche one per hallway. (5) Lighting every cell is allowed but lights up the route (choice 2). (6) A rug removes 1 point of step noise, so a rug-laden alarm floor is quieter: the player trades crew speed for hearing.
- **Floors in hallways:** default dug flagstone, all 7 allowed (section 1.4). Rug is an overlay, not a floor.

### 2.4 Data, code, tests
- **`furniture.json`:** zone type `hallway`. New keys per piece: `mount` ("floor", "wall", "overhead"), `light_radius`, `loyalty_points`, `crew_speed_mult`, `step_noise_delta`, `blocks_move` (false), `needs_door_edge` (guard post), `max_per_zone` (niche 1), `skins` (banner). `adds` gets `supplies_cap` (crate). `economy.json` or `staff.json`: `loyalty_points_per_loyalty`, `loyalty_cap_per_day`. `rooms.json`: `hallway`. `defences.json`: `trap_mount` {`reset_seconds` 3, `rearm_seconds` 5}, `signal_bell` {`radius` 3, `mark_seconds` 20, `rearm_seconds` 12}. `command.json`: guard post `engage_radius` 6, `sight_radius` 7.
- **Code:** edit `src/core/furniture/furniture_validator.gd` (wall and overhead mounts, door-edge rule, max per zone), `furniture_footprint.gd` (edge footprint), `furniture_catalog.gd`, `placed_furniture.gd`; edit `src/view/furniture_view.gd` (edge and overhead drawing) and `src/ui/furniture_palette_panel.gd`; new `src/core/rooms/hallway_effects.gd` (Loyalty-points sum, light cells).
- **Tests (`tests/unit/furniture/`):** wall piece only on a rock or wall edge; refused on a door edge; breach removes it with 50 percent refund; overhead plus floor piece share a cell; guard post needs a door edge; niche limit; Loyalty-points sum, cap and day-change order; light radius and door blocking; rug step-noise floor 0; a hallway cell accepts a bell trap. Integration: a signal bell pings once per 12 s.
- **Evidence (`production/qa/evidence/hallway/`):** a 1-wide hallway with every piece; a lit versus dark hallway at night; palette; a guard post at a door; a bell trap on a mount.

## 3. Interaction with fog of knowledge and noise (M4.5)
Intruders still only try barriers they have seen (walls-and-doors 4.4). Light is the only new thing that changes what they see (choice 2). Step noise (V1b) changes what the crew hears. Neither reveals the player's layout to intruders.

## 4. Stories and slotting

IDs `FH-*`. All blocked until gate KEEP like M4.5. None is in the SLICE, so the first playable slice is not delayed; the new-file stories run in idle lanes.

| ID | Where | Title | Type | Size | Depends on | Notes |
|---|---|---|---|---|---|---|
| FH-F1 | B1 | `floors.json`, loader, `FloorCatalog`, rooms.json keys, tests | Config | S | S01 | New files only, parallel-safe |
| FH-F2 | B3 | Per-cell floor in `PlacedRoom`, price, blocked floors, cost refund rules | Logic | M | FH-F1 | Edits `room_cost.gd`, `placed_room.gd` |
| FH-H1 | B3 | Hallway zone type (min 1 wide), connect rule, default floor | Logic | S | FH-F2 | Data plus `rooms.json` |
| FH-F3 | B6 | Draw floors by cell hash, ghost tint, far-zoom screenshots | Visual | M | FH-F2 | Placeholder tint until AR-050 lands |
| FH-H2 | B6 | Hallway furniture data and mount rules (wall, overhead, door edge) | Logic | M | FH-H1, S03 | Uses edge occupancy from `BarrierRegistry` |
| FH-H3 | B9 | Light via `LightQuery`, Loyalty at day change, rug speed | Logic | S | FH-H2, S06 | |
| FH-F4 | B9 | Floor brush tool, `repaint_floor` job, ghost | UI | M | FH-F3, S03j | Edits `tool_controller.gd` after S03j |
| FH-H4 | B9 | Hallway palette, edge and overhead views, screenshots | UI | M | FH-H2, AR-050 | |
| FH-F5 | B10 | Plank rest bonus (V1) | Logic | XS | FH-F2 | |
| FH-H5 | B10 | Trap mounts (bell, net) | Logic | S | S04, FH-H2 | Also relaxes S04 "corridor not room" |
| FH-H6 | B10 | Guard post (needs S08 Guard order), signal bell | Logic | S | S08, S06, FH-H2 | |
| FH-F6 | B10 | Step-noise hearing (V1b) | Logic | S | S06, FH-F2 | |
| FH-E1 | B11 | Evidence run and smoke check for floors and hallway | Config | XS | all | Retained PNGs |

Cut list for these stories, in order: FH-F6, FH-H6, FH-H5, FH-H3 (lights only), FH-F5.

## 5. Risks
- `view_wall_height` is 1.4 m in `defences.json`, but the delivered sconce has its body at 1.42 to 1.77 m (AR-045) and room sconces in `furniture.json` are 1x1 cell pieces, not edge pieces. Check the sconce reads above a 1.4 m drawn wall during FH-H4 and cap overhead pieces at 1.4 m in AR-050.
- FH-H2 and S03g both change edge occupancy; FH-H2 only reads it.

## 6. Open decisions for Louis
1. **Do floors do anything?** Options: (a) looks only, as the art director suggested; (b) looks, plus plank Rest x1.10 now and footstep noise after the slice. Recommend **(b)**: two small effects, each a real choice (Supplies for rest; quiet versus alarm hallway), and one data switch turns them off.
2. **Light cuts both ways?** Options: (a) light only helps you see intruders; (b) light also lets intruders see farther (sight 4 cells lit, 2 dark), so lit hallways expose doors and traps. Recommend **(b)**: lamps stop being free. Needs `intruders.json` sight values from S05b; if S05b has one radius, ship (a) and add (b) later.
3. **Hallway decor gives Loyalty?** Options: (a) none, hallway pieces are decor and light; (b) +1 Loyalty per day at most, from banners, benches and the statue. Recommend **(b)**: a cheap non-pay way to hold crew, small enough not to hide wage problems.

## 7. Art
One request: `design/asset-requests/AR-050-floors-and-hallway-furniture.md` (35 glb, 8 previews).
