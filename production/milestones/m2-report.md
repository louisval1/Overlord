# Milestone 2 report: digging, rooms, costs

Date: 2026-12-15 · Branch: `claude/project-thread-gehrur` · Godot 4.8 stable

## What was built
- **Digging** (instant and free in M2; workers take over in M3): drag a rectangle with
  the Dig tool; soft rock, hard rock and ore become floor, bedrock is skipped.
- **Room placement**: pick a room in the left panel, drag a rectangle on dug floor.
  Green preview with cost when valid; red preview with the reason when not.
  Rules, checked in this order: unknown type, locked, off map, not dug, overlap,
  too small, second Command Center, no Command Center yet, not connected to the
  Command Center by floor, cannot afford.
- **Removal**: Remove tool refunds 50% of the price paid (rounded down). The Command
  Center is permanent and cannot be removed.
- **Costs**: per tile, from `assets/data/rooms.json`; funds in `economy.json`
  (5000 start). Five rooms unlocked (Command Center 3×3 @30, Barracks 2×3 @15, Mess
  Hall 3×3 @20, Generator Room 2×2 @40, Storage 2×2 @10); four locked for later tiers.
- Foundations: map change signal with incremental redraw, `Wallet`, a tool controller
  out of `main.gd`, typed HUD input, bottom toolbar, room picker, status lines.
- Rooms are still grey/colour-coded placeholder slabs with name labels. The Command
  Center 3D models from Codex (merged in PR 8) are not wired in yet.

## How to launch
Open `project.godot` in Godot 4.8 and press F5, or run the Godot console exe from
`engine.path` in `project.yaml` with `--path . --windowed --resolution 1280x720`.

## Controls (additions to M1)
| Action | Input |
|---|---|
| Tools | 1 Select · 2 Dig · 3 Place room · 4 Remove (or the toolbar) |
| Dig / place | Drag a rectangle, release to apply |
| Cancel | Esc or right-click |

## Tests performed
- Automated: **150 gdUnit4 tests, all passing** (cloud, headless Godot 4.8, after
  merging main). New in M2: 108 (42 at the end of M1), covering every placement rule and rule order, cost and
  refund rounding, dig rules per tile kind, drag directions, connectivity, wallet,
  place–remove cycles over 10 rooms, and real mouse-event flows in the main scene
  (dig a corridor, place Command Center for 270, barracks, remove with 45 refund,
  clicks on HUD panels do nothing).
- Run and observe: cloud software-renderer screenshots in `production/qa/evidence/`
  (`m2-b2-*`, `m2-b4-*`). The real-GPU screenshots for M1 and M2 still need the dev PC.
- Not tested: real mouse feel in a window, frame rate, good-placement (teal) preview
  in a screenshot, label legibility at other zoom levels.

## Manual playtest (please try, ~10 minutes)
1. Press 2, drag across rock. Do the dug tiles look right? Try dragging over bedrock.
2. Press 3, choose Command Center, drag on the dug cavern. Try a bad spot on rock.
3. Place a Barracks, Mess Hall and Generator touching the Command Center. Then try one
   separated by rock and read the message.
4. Place and remove 10 rooms. Does the funds number match what you expect?
5. Rotate with Q/E. Do room labels stay readable?

## Known issues
- The red "bad placement" preview is dim on the dark floor; the reason text is the
  clearer signal. Needs a readability pass in Milestone 9.
- Room labels are small and cramped when rooms touch.
- Rock cut-away for rooms hidden behind tall rock is NOT built (planned risk; the
  producer's first cut if time ran short). Rooms behind rock can be hard to see.
- The "stale" status line stays on screen until its timer ends.
- Room colours are palette tints chosen by the programmer: please confirm or change
  them in `rooms.json`.
- Digging is instant (by design until Milestone 3).

## Next recommended task
Milestone 3: employees, pathfinding and jobs. The spec and stories are in
`production/milestones/m3-stories.md`. First, wire the Command Center models from
Codex in place of its slab, and add the M1/M2 PC screenshots.
