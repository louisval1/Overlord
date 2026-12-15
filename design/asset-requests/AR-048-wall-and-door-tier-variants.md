# AR-048: Wall and door tier variants (extends AR-030 and AR-025)

- **Status:** draft (waiting on Louis approving the variant list)
- **Priority:** P1. Needed by M4.5 (spec section 5a, stories M45-S03 to S03c and S14). Placeholders (coloured slabs by tier) until it lands.
- **Intended use:** The player hand-places walls and doors on cell edges in tiers. Each tier must be told apart at a glance from the isometric camera (cheap and weak to expensive and strong), and each state (closed, open, sealed, broken) must read clearly. Louis's decision: normal, secure, vault and double doors, hidden door, and several wall types.
- **Dimensions:** Door leaf 1 m wide, 2.6 m tall including frame, 0.15 m thick (secure 0.2 m, vault 0.35 m); wall pieces 1 m span, 2.6 m tall; thickness by tier below
- **Grid footprint:** 1 x 0 (edge). Double door is 2 x 0 (two leaves, one per edge).
- **Perspective:** 3D model, orthographic camera at isometric angle (about 35 degrees down, 45 degrees around); must read at all 4 rotations
- **Color palette:** AR-019 Undercroft palette (design-bible section 14): wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (close, not orange), verdigris `#4F8A7B`, candle gold `#E0A84A` emissive only, Watch light `#CFE3F0` only on the Watch. Tier cue: rough timber and rope = normal; soot-black iron bands and brick-red studs = secure; verdigris-stained thick riveted iron slab = vault; two timber leaves with an iron cross-bar = double.
- **Transparency:** none
- **File format:** glTF binary (.glb), one file per piece, metres, Y-up, origin bottom-centre of the footprint, facing -Z, under 1.8k triangles per piece, flat or simple gradient materials, built by a Blender 5.3 script in tools/asset-pipeline/blender/ (same pipeline and conventions as AR-030 and AR-025). Single Codex job, models plus icons (no concept stage; style approved by AR-019 to AR-023). Add model-preview.png.
- **Deliver to:** doors in `assets/models/doors/` (script: extend `tools/asset-pipeline/blender/doors.py`); walls in `assets/models/walls/` (new script `walls.py`); icons in `assets/ui/icons/barriers/` (64 px PNG plus `atlas_barriers.png`)
- **Variants / states:** see Pieces
- **References (original only):** damp brick catacombs, tallow candles, rope and rough timber, iron-banded cellar doors, bank-vault bolts, plank partitions, mortared brick, dressed stone. No other games' assets.
- **Notes:** No text or lettering. Original designs only. Branch `codex/ar-045-wall-and-door-tiers`. Set Status to `delivered` when done and note the file list. **Do not redo what AR-030 already delivered.**

## What AR-030 already covers (do not duplicate)

- `door_closed`, `door_open`, `door_sealed` are the **normal door** (tier `normal`); keep them, keep the names. Extend their set with a broken state only.
- `hidden_door_frame_closed` and `hidden_door_frame_open` are the **hidden door** pieces; extend with a Found state only.
- `merrow_door` is the fixed entrance; no change.
- The AR-025 zone `wall_straight`, `wall_corner_outer` and `wall_corner_inner` stay as zone decoration. They are **not** one of the tiers below, except that the `brick_wall` tier may reuse the AR-025 straight wall look so a placed brick wall matches room art (state which in the delivery note).

## Pieces

**Doors, new (extend AR-030 in `assets/models/doors/`):**
- `door_normal_broken` (splintered leaf hanging, gap open)
- `door_secure_closed`, `door_secure_open`, `door_secure_sealed` (heavy bar across), `door_secure_broken`
- `door_vault_closed`, `door_vault_open` (thick slab swung back), `door_vault_broken` (torn from bolts, bent, still heavy). No sealed state: a vault door cannot be sealed.
- `door_double_leaf_closed`, `door_double_leaf_open`, `door_double_leaf_sealed`, `door_double_leaf_broken`: **one 1 m leaf each**, built so the right leaf is the mirror of the left (Godot mirrors it). Plus `door_double_frame` (2 m wide, 2.6 m tall, shared lintel and centre post). Each leaf breaks on its own.
- `hidden_door_frame_found` (the same seamless panel, now with a visible seam, scratch marks and a small lever; closed)

**Walls, new in `assets/models/walls/` (1 m span, 2.6 m tall; thickness in brackets):**
- `wall_timber_straight` (0.10 m, plank partition with rope lashings), `wall_timber_post`, `wall_timber_rubble`
- `wall_brick_straight` (0.12 m, may reuse AR-025 straight), `wall_brick_post`, `wall_brick_rubble`
- `wall_reinforced_straight` (0.20 m, dressed stone with iron ties), `wall_reinforced_post`, `wall_reinforced_rubble`
- `wall_vault_straight` (0.30 m, thick stone with iron plating), `wall_vault_post`, `wall_vault_rubble`
- A **post** is one small pillar piece (about 0.3 m square, 2.6 m tall) that covers any junction (corner, T, end) so no per-corner pieces are needed.
- Natural rough rock needs nothing new: it is the AR-026 rock blocks.

**Door-in-wall frames:** each door piece carries its own frame at the matching wall thickness so it can sit between any two wall tiers (the game sets the edge; a vault door in a timber wall is allowed on purpose).

**UI icons (new, `assets/ui/icons/barriers/`, 64 x 64 PNG, transparent):** door tiers `door_normal`, `door_secure`, `door_vault`, `door_double`, `door_hidden`; wall tiers `wall_timber`, `wall_brick`, `wall_reinforced`, `wall_vault`; state badges `badge_sealed`, `badge_broken`, `badge_damaged`, `badge_hidden_found`.

**Not requested (done in Godot):** damaged state (a crack-and-darken tint over the intact piece), ghost red and green tints, repair progress. Fire is not in M4.5, so no burned variants.

## Delivery
(to be filled when delivered: file list, triangle counts, note whether `wall_brick_straight` reuses AR-025.)
