# AR-048: Wall and door tier variants (extends AR-030 and AR-025; supersedes AR-046 and AR-047)

- **Status:** delivered
- **Priority:** P1. Needed by M4.5 (stories M45-S03 to S03f and S14). Placeholders (coloured slabs by tier) until it lands.
- **Intended use:** The player hand-places walls and doors on cell edges in tiers. Each tier must be told apart at a glance from the isometric camera (cheap and weak to expensive and strong), and each state (closed, open, sealed, broken) must read clearly. Door modes (Auto, Open, Locked, Sealed) are shown with badges, not new models.
- **Dimensions:** Door leaf 1 m wide, 2.6 m tall including frame, 0.15 m thick (secure 0.2 m, vault 0.35 m); wall pieces 1 m span, 2.6 m tall; thickness by tier below
- **Grid footprint:** 1 x 0 (edge). Double door is 2 x 0 (two leaves, one per edge).
- **Perspective:** 3D model, orthographic camera at isometric angle (about 35 degrees down, 45 degrees around); must read at all 4 rotations
- **Color palette:** AR-019 Undercroft palette (design-bible section 14): wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (close, not orange), verdigris `#4F8A7B`, candle gold `#E0A84A` emissive only, Watch light `#CFE3F0` only on the Watch. Tier cue: rough timber and rope = normal; soot-black iron bands and brick-red studs = secure; verdigris-stained thick riveted iron slab = vault; two timber leaves with an iron cross-bar = double.
- **Transparency:** none
- **File format:** glTF binary (.glb), one file per piece, metres, Y-up, origin bottom-centre of the footprint, facing -Z, under 1.8k triangles per piece, flat or simple gradient materials, built by a Blender 5.3 script in tools/asset-pipeline/blender/ (same pipeline and conventions as AR-030 and AR-025). Single Codex job, models plus icons (no concept stage; style approved by AR-019 to AR-023). Add model-preview.png.
- **Deliver to:** doors in `assets/models/doors/` (script: extend `tools/asset-pipeline/blender/doors.py`); walls in `assets/models/walls/` (new script `walls.py`); icons in `assets/ui/icons/barriers/` (64 px PNG plus `atlas_barriers.png`)
- **Variants / states:** see Pieces
- **References (original only):** damp brick catacombs, tallow candles, rope and rough timber, iron-banded cellar doors, bank-vault bolts, plank partitions, mortared brick, dressed stone. No other games' assets.
- **Notes:** No text or lettering. Original designs only. Branch `codex/ar-048-wall-and-door-tiers`. Set Status to `delivered` when done and note the file list. **Do not redo what AR-030 already delivered.** This request replaces AR-046 (door tiers) and AR-047 (wall tiers); do not start those.

## What AR-030 already covers (do not duplicate)

- `door_closed`, `door_open`, `door_sealed` are the **normal door** (tier `normal`); keep them, keep the names.
- `hidden_door_frame_closed` and `hidden_door_frame_open` are the **hidden door** pieces.
- `merrow_door` is the fixed entrance; no change.
- The AR-025 zone `wall_straight`, `wall_corner_outer` and `wall_corner_inner` stay as zone decoration. `wall_brick_straight` may reuse the AR-025 straight look; state which in the delivery note.

## Pieces (27 models, 17 icons plus atlas)

**Doors (`assets/models/doors/`), new:**
- `door_normal_broken` (splintered leaf hanging, gap open)
- `door_secure_closed`, `door_secure_open`, `door_secure_sealed` (heavy bar across), `door_secure_broken`
- `door_vault_closed`, `door_vault_open` (thick slab swung back), `door_vault_broken` (torn from bolts, bent, still heavy). No sealed state: a vault door cannot be sealed.
- `door_double_frame` (2 m wide, shared lintel and centre post) and one **1 m leaf** each of `door_double_leaf_closed`, `_open`, `_sealed`, `_broken`; the right leaf is the mirror of the left (Godot mirrors it); each leaf breaks on its own.
- `hidden_door_frame_found` (the same seamless panel, now with a visible seam, scratch marks and a small lever; closed)
- `barrier_foundation_1m`: one shared low threshold slab (0.15 m tall) with two short stubs (0.5 m tall), 1 m wide. Godot tints it by tier and scales it with build progress; the double door uses two.

**Walls (`assets/models/walls/`), 1 m span, 2.6 m tall (thickness in brackets). Each tier has three files:**
- `wall_timber_straight` (0.10 m, plank partition with rope lashings), `wall_timber_post`, `wall_timber_rubble`
- `wall_brick_straight` (0.12 m), `wall_brick_post`, `wall_brick_rubble`
- `wall_reinforced_straight` (0.20 m, dressed stone with iron ties), `wall_reinforced_post`, `wall_reinforced_rubble`
- `wall_vault_straight` (0.30 m, thick stone with iron plating), `wall_vault_post`, `wall_vault_rubble`
- A **post** is one small pillar (about 0.3 m square, 2.6 m tall) that covers any junction (corner, T, end).
- Natural rough rock needs nothing new: it is the AR-026 rock blocks.

**Door-in-wall frames:** each door piece carries its own frame at the matching wall thickness so it can sit between any two wall tiers (a vault door in a timber wall is allowed on purpose).

**UI icons (`assets/ui/icons/barriers/`, 64 x 64 PNG, transparent):** door tiers `door_normal`, `door_secure`, `door_vault`, `door_double`, `door_hidden`; wall tiers `wall_timber`, `wall_brick`, `wall_reinforced`, `wall_vault`; badges `badge_sealed`, `badge_locked`, `badge_auto`, `badge_open`, `badge_damaged`, `badge_broken`, `badge_found`, `badge_crew_only`; plus `atlas_barriers.png`. Badges are simple pictograms (padlock, swinging arrow, open frame, crack, split, eye, two-figure) readable at 24 px.

**Not requested (done in Godot or later):** damaged tint, ghost red and green tints, repair progress, the Locked state (closed mesh plus `badge_locked`). Later or cut, no art: jammed, portcullis, grate or arrow-slit panel, wide gate, hatch, burned or flooded. Per-tier foundation models and `wall_end` caps from AR-046 and AR-047 are dropped.

## Delivery
### Doors and shared foundation delivered

Blender 5.3 exports and `model-preview.png` in `assets/models/doors/`.
Run `tools/asset-pipeline/blender/doors.py` with factory startup for this set.
The preview pairs each double leaf with its X mirror at ±0.5 m from the
frame centre. The foundation stubs reach 0.5 m from floor level.
AR-030 GLBs unchanged.

| File | Triangles |
|---|---:|
| barrier_foundation_1m.glb | 84 |
| door_double_frame.glb | 452 |
| door_double_leaf_broken.glb | 384 |
| door_double_leaf_closed.glb | 576 |
| door_double_leaf_open.glb | 632 |
| door_double_leaf_sealed.glb | 1016 |
| door_normal_broken.glb | 440 |
| door_secure_broken.glb | 636 |
| door_secure_closed.glb | 880 |
| door_secure_open.glb | 936 |
| door_secure_sealed.glb | 1320 |
| door_vault_broken.glb | 1112 |
| door_vault_closed.glb | 1032 |
| door_vault_open.glb | 1088 |
| hidden_door_frame_found.glb | 1344 |

### Walls delivered

`tools/asset-pipeline/blender/walls.py` generates the following GLBs and
`model-preview.png` in `assets/models/walls/`. The brick straight uses a new
0.12 m running bond based on `#8A3B2E`. AR-025 remains unchanged.

| File prefix | `_straight.glb` triangles | `_post.glb` triangles | `_rubble.glb` triangles |
|---|---:|---:|---:|
| wall_timber | 824 | 308 | 192 |
| wall_brick | 740 | 320 | 160 |
| wall_reinforced | 756 | 404 | 236 |
| wall_vault | 1044 | 684 | 236 |

### UI icons delivered

`assets/ui/icons/barriers/atlas_barriers.png` is 320 x 256 px with five
64 x 64 cells per row. The individual transparent PNGs appear left to right
in this order, with unused cells transparent.

1. `door_normal.png`, `door_secure.png`, `door_vault.png`, `door_double.png`, `door_hidden.png`
2. `wall_timber.png`, `wall_brick.png`, `wall_reinforced.png`, `wall_vault.png`
3. `badge_sealed.png`, `badge_locked.png`, `badge_auto.png`, `badge_open.png`
4. `badge_damaged.png`, `badge_broken.png`, `badge_found.png`, `badge_crew_only.png`

Triangle counts are inapplicable to all 18 raster files. Model counts are listed above.
