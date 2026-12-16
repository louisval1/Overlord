# AR-053: The Crown and Rat (recreation room): 9 furniture pieces with the Rat Pit, zone kit and 5 icons

- **Status:** approved (delivered) (list revised by the creative director pass, 2026-12-16: card nook, wall bench, tally slate and minstrel corner cut; Rat Pit, Dumb-Show Booth and Quiet Lamp Niche added; dart lane refined)
- **Intended use:** Furniture for the Recreation zone, The Crown and Rat, where crew take a mental break and where Runners train as Lookouts at the Rat Pit (design/recreation.md sections 3, 4 and 4.2). Pieces are placed from the furniture palette and walked on, so each must read at far zoom and stay under 1.4 m (the 3D view cuts walls at 1.4 m).
- **Dimensions (W x D x H, m):** see the table.
- **Grid footprint:** as listed. Floor pieces use exact footprints with a centred pivot that rotates cleanly in 90 degree steps (AR-025). The overhead piece is 1 x 1 and takes no floor space.
- **Perspective:** 3D models, orthographic isometric camera (about 35 degrees down, 45 degrees around).
- **Color palette:** AR-019 Undercroft palette: soot `#1A1A1F`, slate `#2A2F36`, brick `#8A3B2E` (desaturated), verdigris `#4F8A7B` (small touches only), candle gold `#E0A84A` (emissive flames and small flecks only, such as the ale in the mugs), parchment `#C9B48A` (cards, chalk, sawdust). Timber is brick red desaturated. Watch light blue never appears, not even on the Watch shield or the Blue puppet (shape tells them apart, not colour). No other colours.
- **Transparency:** none (flames are small emissive meshes).
- **File format:** .glb, metres, Y-up, origin bottom-centre, facing -Z, under 1.5k triangles per piece (the Rat Pit may use up to 2.5k), flat or gradient materials shared with the room materials, no text or letters anywhere (chalk tallies are abstract strokes only).
- **Deliver to:** `assets/models/rooms/crown_and_rat/<piece>.glb` for the pieces below; `assets/models/zones/crown_and_rat/` with `floor_tile.glb`, `wall_straight.glb`, `wall_corner_outer.glb`, `wall_corner_inner.glb` (1 m tiles, walls 2.6 m tall and 0.12 m thick, as AR-025); `assets/models/rooms/crown_and_rat/model-preview.png` (the assembled room, including the Rat Pit) and `assets/models/zones/crown_and_rat/model-preview.png`; script `tools/asset-pipeline/blender/crown_and_rat.py`.
- **Variants / states:** "active" is done by **separate, hideable child meshes** inside one file (named as below) so the game can show occupied or active without extra files. The only extra file is `ale_barrel_low.glb`.
- **Placeholder rule:** every piece must be buildable first from boxes and cylinders with the same footprint and height, so GT-12 to GT-18 can run before the models land.

| File (assets/models/rooms/crown_and_rat/) | Footprint | Size (W x D x H, m) | Hideable meshes and notes |
|---|---|---|---|
| `dice_table.glb` (Crowns and Rats Table) | 2x1 | 2.0 x 1.0 x 0.85 | Round-edged slab with a chalked ring. Meshes `dice`, `stake_chalk`, `knucklebones`. Four seat spots on the long sides (stools reused from AR-025 `stool`) |
| `rat_pit.glb` (The Rat Pit) | 4x4 | 4.0 x 4.0 x 1.2 | Inner 2x2 sawdust mat (0.02 m, parchment over soot); four barrel-stave corner posts 1.1 m with chalk tally strokes; two rows of rope (old bell-pull) between the posts with a gap on one side for entry; a straw dummy on a 1.2 m post in one outer corner. Outer ring cells are bare floor for 6 standing watchers. Meshes `rope`, `chalk_tallies`, `straw_dummy`, `scuffs` (shown during a bout), `purse_pouch` (small pouch hung on a post, shown when the Fight purse is on). Fighters use the existing AR-042 attack and hit poses, no new animation |
| `dart_lane.glb` (Plume Board) | 3x1 | 3.0 x 0.9 x 1.2 | An old round Watch shield with a crested plume shape, nailed to an upright coffin lid at one end; a scratched throw line and a mug on a crate at the other. Meshes `darts` (3), `board_hit_marks`. The lane stays readable as walkable |
| `ale_barrel.glb`, `ale_barrel_low.glb` | 1x1 | 0.8 x 0.8 x 1.0 | Barrel on a rack with a tap and 2 mugs. Meshes `mugs`, `drip`. `_low` is the tipped, near-empty look shown when Supplies are under 5 |
| `puppet_booth.glb` (Dumb-Show Booth) | 2x2 | 2.0 x 2.0 x 1.35 | Narrow booth (1.0 x 0.6 x 1.35) at the back of the footprint with a cloth front and a window; two hand puppets, a fat clerk with a ledger shape and a Watch officer with a tall plume; 4 floor cushions in front. Meshes `puppets`, `curtain_open`. Top never above 1.35 m |
| `candle_stools.glb` (Story Circle) | 2x2 | 2.0 x 2.0 x 0.6 | Round rug, 4 low stools, central candle cluster. Mesh `flame` separate |
| `mending_bench.glb` (Mending Bench) | 2x1 | 2.0 x 0.7 x 0.9 | Bench with a boot on a last, awl, whetstone and a short blade. Meshes `boot`, `blade` |
| `lamp_niche.glb` (Quiet Lamp Niche) | 1x1 | 0.6 x 0.6 x 1.2 | Stone plinth with the Temple's hooded lamp on top and a few burnt-down candle stubs at its foot; a kneeling stone at the front. Meshes `flame` (lamp), `stubs_lit` (small flames on the stubs, shown when in use) |
| `string_lanterns.glb` (Horn Lanterns) | overhead 1x1 | 1.0 x 1.0 x 0.5 | Two horn lanterns hanging on a cord; **top no higher than 1.4 m**; each with a separate `flame` mesh |

- **Icons (PNG, 64 px, transparent, same style as AR-031 and AR-024):**
  - `assets/ui/icons/needs/recreation.png` (a knucklebone or dice with a candle spark; also added to `atlas_needs.png`).
  - `assets/ui/status_icons/unwinding.png` (Runner on a break), `bored.png` (Recreation low, no break yet), `tipsy.png` (swaying mug) and `bruised.png` (a closed fist with a small star, no blood); `atlas.png` regenerated with the four new icons appended on a second row (512 x 128) after the existing eight.
- **References (original only):** old cellar taverns, guild halls, bare-knuckle prize rings in cellars, Punch-and-Judy style street booths, bone-dice and knucklebone sets, ossuary benches, chapel votive niches, ship's-barrel racks. No other games' assets.
- **Notes:** Floors are the darkest layer; keep contrast with furniture. The Rat Pit's sawdust mat must stay darker than the furniture but lighter than the floor so the ring reads at far zoom. Pieces must read from all four camera rotations. Furniture thumbnails for these 9 pieces are drawn by the AR-052 pipeline (add them to that list when this request is approved). Wire-up into Godot is Claude's job. Single Codex job, models and icons only, no concept stage. Branch `codex/crown-and-rat`. Set Status to `delivered` with triangle counts. Total: 10 furniture glb (incl. `ale_barrel_low`), 4 zone-kit glb, 2 previews, 5 icons.

## Delivery

Built with Blender 5.3 on `codex/crown-and-rat`. Counts include all hideable meshes.

| GLB | Triangles |
|---|---:|
| dice_table | 868 |
| rat_pit | 2380 |
| dart_lane | 1104 |
| ale_barrel | 1056 |
| ale_barrel_low | 1056 |
| puppet_booth | 1488 |
| candle_stools | 1256 |
| mending_bench | 428 |
| lamp_niche | 588 |
| string_lanterns | 528 |
| floor_tile | 332 |
| wall_straight | 604 |
| wall_corner_outer | 1220 |
| wall_corner_inner | 1220 |

Both previews and five transparent icons delivered. Recreation occupies needs column four. Status row two contains unwinding, bored, tipsy and bruised in that order. Existing atlas cells are unchanged.

Mount string_lanterns at 0.90 m above the floor for a 1.40 m top. Toggle its two flame children independently with `flame` and `flame_2`. Kitchen stools are separate preview props. Godot wiring and in-game validation remain with Claude.
