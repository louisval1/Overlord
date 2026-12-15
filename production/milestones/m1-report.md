# Milestone 1 report: playable map

Date: 2026-12-15 · Branch: `claude/project-thread-gehrur` · Godot 4.8 stable

## What was built
- 64×64 starting map from data (`assets/data/maps/start_map.txt`, tile kinds in
  `assets/data/tiles.json`): soft rock, hard rock, bedrock, ore veins and a dug-out
  starting cavern, drawn as placeholder low-poly blocks (one MultiMesh per kind).
- 2.5D orthographic camera at an isometric angle: pan, zoom, 90° rotation; tuning in
  `assets/data/camera.json`.
- Tile hover (teal) and click selection (amber); picking accounts for block height,
  so clicking the top or the side of a rock selects that rock.
- HUD: top bar with stub resources (from `assets/data/hud.json`), info panel for the
  selected tile, controls hint. Teal light pool over the start cavern.
- gdUnit4 6.2.3 test framework in `addons/gdUnit4/` (MIT).

## How to launch
- Editor: open Godot 4.8, Import → `E:\github\Overlord\project.godot`, press F5.
- Command line (from the repo folder):
  `"<Godot console exe>" --path . --windowed --resolution 1280x720`
  (the exe path is `engine.path` in `project.yaml`).

## Controls
| Action | Input |
|---|---|
| Pan | WASD / arrow keys, mouse at screen edge, or hold middle mouse and drag |
| Zoom | Mouse wheel, or + / − |
| Rotate view 90° | Q / E |
| Select tile | Left click |
| Clear selection | Esc or right click |
| Fullscreen | Alt+Enter (built into Godot 4.8) |

## Tests performed
- Automated: 40 gdUnit4 tests, 8 suites, all passing on the dev PC (exit 0) and in
  the cloud check. Unit: tile catalog, map data, map loader, grid math, cell picker
  (top faces, side faces, rays from outside the map), camera math (zoom limits,
  rotation, pan direction, edge pan, map clamping). Integration: shipped data files
  load; the main scene selects the clicked tile, Esc clears it, E rotates 90°, wheel
  zooms within limits.
- Run and observe: 4 windowed screenshots on the dev PC (Vulkan Forward+, RTX 5080),
  one per camera rotation, with a selected floor tile:
  `production/qa/evidence/m1-map/rot0.png` … `rot3.png`. No errors in the logs.
- Not tested: real mouse-and-keyboard feel (needs your playtest below); frame rate
  was not measured.

## Manual playtest (please try, ~5 minutes)
1. Pan with WASD, the screen edge and middle-drag. Does speed feel right when zoomed in and out?
2. Zoom fully in and out. Are the limits comfortable?
3. Rotate with Q/E four times. Do you lose track of where you were?
4. Click rock tops, rock sides and floor tiles at each rotation. Does the panel always
   name the tile you meant?
5. Can you tell soft rock, hard rock, bedrock and ore veins apart?

## Known issues
- Tall rock can hide floor behind it at some angles; the cut-away planned in the bible
  (§3) arrives with rooms in Milestone 2.
- `godot` is not a terminal command on the dev PC yet (winget shortcut needed admin);
  use the full path.
- The map is a `.txt` file: the Windows export (Milestone 8) must add `*.txt` to the
  export filter or it won't be packaged.
- HUD numbers are placeholders until Milestone 4.

## Next recommended task
Milestone 2: instant digging, room placement by drag with validation, removal with
refund, and costs.
