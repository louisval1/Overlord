# AR-025: Zone furniture cleanup, zone floor tiles and modular walls

- **Status:** delivered
- **Intended use:** Free-form zones replace fixed rooms (spec: `design/zones-and-furniture.md` §2 furniture table and §6 on branch `origin/claude/project-thread-gehrur`). Furniture is auto-placed on the 1 m grid and rotated in 90 degree steps. Floors and walls are assembled per tile for any rectangle of any zone type. Must read as the same candlelit Undercroft as AR-019 to AR-023.
- **Dimensions:** 1 tile = 1 m. Floor tile 1 x 1 m, 0.1 m thick. Wall piece 1 m long, 0.12 m thick, 2.6 m tall (same height as AR-019 `wall_corner`). Corners: 1 m per leg plus 0.12 m overhang, 2.6 m tall. Furniture heights stay as in the existing models.
- **Grid footprint:** bunk 1x2, map_table 2x1, hearth 2x1, trestle_table 2x1, bench 2x1, oil_tank 2x2, appraisal_cage 2x1; new bunk_b 1x2, stool 1x1, oil_tank_small 1x1; tiles 1x1; wall pieces 1x0 (edge).
- **Perspective:** 3D model, viewed by orthographic camera at isometric angle (about 35 degrees down, 45 degrees around)
- **Color palette:** AR-019 palette. Brick closer to red `#8A3B2E`, less orange (desaturate, no orange cast under the warm light); wet slate `#2A2F36` ribs and trim; soot black `#1A1A1F` floors; candle gold `#E0A84A` for emissive parts only. Each zone type gets one accent on its floor tile only: Table parchment `#C9B48A` flecks, Bunks desaturated timber brown, Kitchen scorched soot, Cistern verdigris `#4F8A7B`, Hoard gold flecks, plain dug floor none.
- **Transparency:** none
- **File format:** .glb, one file per piece, built by Blender 5.3 script, metres, Y-up, origin bottom-centre of the footprint, facing -Z
- **Deliver to:** see Pieces. One new script per new group in `tools/asset-pipeline/blender/`.
- **Variants / states:** none beyond the pieces listed. Keep flames and similar parts as separate hideable meshes, as before.
- **References (original only):** AR-019 pilot (vaulted brick, slate ribs, flagstones); medieval cellars. No other games' assets.
- **Notes:** No text anywhere. Under 1.8k triangles per piece. Flat or simple gradient materials, shared with the existing room materials. Single Codex job, models only: no concept sheet stage (concept style already approved). Wiring into Godot is Claude's job.

## Pieces
**(a) Footprint and pivot cleanup.** Re-export the existing models, same filenames, same folders under `assets/models/rooms/`, keeping their scripts in `tools/asset-pipeline/blender/` (edit, do not replace). Rule: the mesh fills its footprint (W x D whole metres, centred on the origin on X and Z, resting on Y = 0), so a 90 degree rotation about the origin lands exactly on the grid. A rotation of a 2x1 swaps to 1x2 with no half-tile offset.
- `bone_bunks/bunk.glb` 1x2 (also check `bunk_occupied.glb` and `bunk_private.glb` match the same footprint and pivot)
- `guildmasters_table/map_table.glb` 2x1
- `cellar_kitchen/hearth.glb` 2x1; `trestle_table.glb` 2x1; `bench.glb` 2x1
- `lamp_cistern/oil_tank.glb` 2x2
- `fences_hoard/appraisal_cage.glb` 2x1
- Bench and trestle_table must line up side by side: same 2 m length, same end faces, bench edge flush with the table edge when placed on adjacent rows, no overlap and no gap.
- Report each piece's final bounds (min and max X, Y, Z in metres) in the delivery note.

**(b) Floor tiles.** New 1x1 floor per zone type, seamless in any rectangle in any rotation: no pattern or accent crossing the tile edge, edge geometry identical on all four sides, no bevel or seam gap. Files under `assets/models/zones/<zone>/`: `floor_tile.glb` for each zone folder `table`, `bunks`, `kitchen`, `cistern`, `hoard`, plus `assets/models/zones/dug/floor_tile.glb` for plain dug floor (rough soot-black flagstone, no accent). Script: `tools/asset-pipeline/blender/zone_floors.py`.

**(c) Walls.** Pilot vaulted-brick style, usable for any zone size. Per zone type (same folders), `wall_straight.glb` (1 tile; neighbours join seamlessly, ribs and brick courses continue across the joint), `wall_corner_outer.glb` and `wall_corner_inner.glb`. Outer and inner corners must each fit the straight piece with no gap or overlap on either leg. The zone type differs only by a small detail (niche, shelf bracket, lamp hook and the like), never by the structure. Script: `tools/asset-pipeline/blender/zone_walls.py`.

**(d) New furniture.** Same folders as (a). Script: `tools/asset-pipeline/blender/zone_furniture_extra.py`.
- `bone_bunks/bunk_b.glb` 1x2, a second skin of the bunk (different blanket and frame colour, same silhouette and bounds so it swaps in place)
- `cellar_kitchen/stool.glb` 1x1 kitchen stool
- `lamp_cistern/oil_tank_small.glb` 1x1, the cheap early option, same look family as `oil_tank.glb`

## Delivery
Branch `codex/zone-art`. Set Status to `delivered`, list files and the bounds report in this file. Add `model-preview.png` (assembled sample zone) to each of `assets/models/zones/<zone>/` if cheap.

## Delivery — 2026-12-15

Built on `codex/zone-art` with Blender 5.3.1. Verified all 36 GLBs, including child meshes. Bounds below are glTF XYZ in metres, measured from the exported positions. The map table re-export matched the existing binary.

| File under `assets/models/rooms/` | Triangles | Min XYZ | Max XYZ |
|---|---:|---|---|
| bone_bunks/bunk.glb | 956 | −0.5, 0, −1 | 0.5, 1.7, 1 |
| bone_bunks/bunk_b.glb | 956 | −0.5, 0, −1 | 0.5, 1.7, 1 |
| bone_bunks/bunk_occupied.glb | 988 | −0.5, 0, −1 | 0.5, 1.7, 1 |
| bone_bunks/bunk_private.glb | 1192 | −0.5, 0, −1 | 0.5, 1.7, 1 |
| guildmasters_table/map_table.glb | 1388 | −1, 0, −0.5 | 1, 1.053, 0.5 |
| cellar_kitchen/hearth.glb | 1668 | −1, 0, −0.5 | 1, 1.8, 0.5 |
| cellar_kitchen/trestle_table.glb | 1524 | −1, 0, −0.5 | 1, 0.974, 0.5 |
| cellar_kitchen/bench.glb | 468 | −1, 0, −0.5 | 1, 0.45, 0.5 |
| cellar_kitchen/stool.glb | 460 | −0.5, 0, −0.5 | 0.5, 0.528, 0.5 |
| lamp_cistern/oil_tank.glb | 1776 | −1, 0, −1 | 1, 1.6, 1 |
| lamp_cistern/oil_tank_small.glb | 1204 | −0.5, 0, −0.5 | 0.5, 0.93, 0.5 |
| fences_hoard/appraisal_cage.glb | 1156 | −1, 0, −0.5 | 1, 2, 0.5 |

Each folder under `assets/models/zones/` includes `model-preview.png` and the following files. Cells give triangle counts.

| Folder | floor_tile.glb | wall_straight.glb | wall_corner_outer.glb | wall_corner_inner.glb |
|---|---:|---:|---:|---:|
| table | 126 | 568 | 1148 | 1148 |
| bunks | 126 | 592 | 1196 | 1196 |
| kitchen | 126 | 580 | 1172 | 1172 |
| cistern | 126 | 532 | 1076 | 1076 |
| hoard | 126 | 580 | 1172 | 1172 |
| dug | 126 | 492 | 996 | 996 |

Floor bounds run from (−0.5, 0, −0.5) to (0.5, 0.1, 0.5), straight walls from (−0.5, 0, −0.06) to (0.5, 2.6, 0.06), and both corners from (−0.56, 0, −0.56) to (0.56, 2.6, 0.56). Both legs extend along +X and −Z. Outer arches face into the L, inner arches face away. Relative to the corner, the next straight centres in XZ are (1.06, 0.5) and (−0.5, −1.06). Both end profiles and all rotated tile borders matched.

Under `tools/asset-pipeline/blender/`, updated `bone_bunks.py`, `guildmasters_table.py`, `cellar_kitchen.py`, `lamp_cistern.py` and `fences_hoard.py`. Run `zone_furniture_extra.py`, `zone_floors.py` and then `zone_walls.py` in separate headless Blender processes. The last script also renders the assembled previews.
