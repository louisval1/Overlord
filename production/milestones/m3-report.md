# Milestone 3 report: staff, pathfinding, jobs

Date: 2026-12-15 · Branch: `claude/project-thread-gehrur` · Godot 4.8 stable

## What was built
- **Digging is now a worker job.** The Dig tool marks a rectangle; workers walk there
  and dig it over time. Right-drag with the Dig tool clears marks (frees any worker on
  them). Instant digging from M2 is gone from the Dig tool.
- **Simulation clock**: fixed ticks (10/s at 1×), Pause / 1× / 2× / 3×, a day/hour
  readout in the top bar. Space pauses, F1–F3 set speed.
- **Staff**: Recruitment tab offers 3 candidates (skill, fee); Hire is disabled with a
  visible reason (for example "Not enough Funds"). Roster shows each worker's state.
- **Jobs tab**: Dig and Mine each have High / Normal / Low / Off. Higher priority is
  picked first; Off means nobody takes it.
- **Pathfinding** on a nav grid built from floor cells; unreachable jobs are shown with
  a red marker and are not claimed.
- **Views**: capsule workers (placeholder), designation overlay (orange = open job,
  red = unreachable), worker selection with info panel.
- All numbers and visible text live in `assets/data/` (`sim.json`, `staff.json`,
  `jobs.json`, `staff_panel.json`, `hud.json`). Wording is theme-neutral on purpose:
  the setting is being reworked to fantasy, so no themed names were added.

## How to launch
Open `project.godot` in Godot 4.8 and press F5, or run the Godot console exe from
`engine.path` in `project.yaml` with `--path . --windowed --resolution 1280x720`.

## Controls (additions)
| Action | Input |
|---|---|
| Staff panel | Staff button in the bottom bar |
| Mark dig area | Dig tool, left-drag |
| Clear marks | Dig tool, right-drag |
| Pause / speed | Space, F1–F3, or the top-bar buttons |
| Select a worker | Select tool, click it |

## Tests performed
- Automated: **302 gdUnit4 tests, all passing** (cloud, headless Godot 4.8; 0 errors,
  0 failures, 0 orphans). Covers nav grid, job board and priority order, selector,
  staff controller, clock, roster and candidates, clear/designate drags, panel rows and
  disabled reasons, and real input flows in the main scene (hire from the panel,
  change a priority).
- Performance (headless, logic only): 20 workers over 100 designated cells cost about
  0.17 ms per sim tick.
- Run and observe: cloud software-renderer screenshots in
  `production/qa/evidence/m3-views/` (`m3-s08-*`: workers walking, overlay, unreachable
  marker, selection, rotated view; `m3-s09-*`: both tabs and a disabled Hire).
- **Not tested**: the 20-worker session in a real window with a GPU, real mouse feel,
  frame rate with 20 capsules on screen, and the M1/M2 real-GPU screenshots (still on
  the dev PC, not yet on main). The manual checklist below has not been run by a person.

## Manual playtest (please try, ~10 minutes)
1. Hire 3 workers with different skills. Do dig speeds feel different?
2. Drag a 10×10 area. Do workers spread out or bunch up?
3. Flip Dig and Mine between High and Low mid-dig. Does the order follow quickly?
4. Hire up to 20 and dig a long corridor. Does anyone stand idle while work exists?
5. Pause, 1×, 2×, 3×: do walking, digging and the clock stay in sync?
6. Rotate with Q/E while workers walk. Do capsules and overlay stay on their tiles?

## Known issues
- Workers may share a tile (by design); corridors can look bunched.
- The Recruitment list shows only candidates still available, so it shrinks after hiring.
- Capsule workers and slab rooms are placeholders. Real art waits for the setting
  decision (fantasy) and the M9 art pass.
- No salaries or needs yet (Milestone 4).

## Next task
Milestone 4: funds flow, Power, Supplies, salaries and the Rest/Food needs. Themed
naming (room and job names) waits for the fantasy pitch decision.
