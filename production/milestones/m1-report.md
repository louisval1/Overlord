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
- Automated: 42 gdUnit4 tests, 8 suites, all passing in the cloud check (exit 0); the
  first 40 also passed on the dev PC (exit 0). The 2 added after the technical review
  (HUD click guard, unknown-tile fallback) are not yet run on the dev PC. Unit: tile catalog, map data, map loader, grid math, cell picker
  (top faces, side faces, rays from outside the map), camera math (zoom limits,
  rotation, pan direction, edge pan, map clamping). Integration: shipped data files
  load; the main scene selects the clicked tile, Esc clears it, E rotates 90°, wheel
  zooms within limits.
- Run and observe: 4 windowed screenshots on the dev PC (Vulkan Forward+, RTX 5080),
  one per camera rotation, with a selected floor tile:
  `production/qa/evidence/m1-map/rot0.png` … `rot3.png`. No errors in the logs.
  **The 4 PNGs exist only on the dev PC (commit d256f75, not yet pushed) and are added
  to this PR when the PC is reachable; the visual gate is not closed until then.**
  A cloud software-renderer screenshot confirmed the layout meanwhile.
- Not tested: real mouse-and-keyboard feel (needs your playtest below); frame rate
  was not measured.

## Technical review (technical-director): CONCERNS, nothing blocking
Fixed in this milestone: HUD panels now stop clicks explicitly (the regression test
passes with or without the fix, so Godot 4.8 already blocked it; the guard stays);
a missing or incomplete tile file now logs an error instead of crashing; the scene
test restores the window size and reads the zoom limit from data.
Deferred to the start of Milestone 2 (the director's list): a `cell_changed` signal
and incremental map redraw for digging; a tool controller (Select / Dig / Place room)
out of `main.gd`; one economy data file owning funds; a HUD Theme resource; tests for
picking at all four rotations. The reviewer could not run Godot, so it checked the
code by reading only.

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
