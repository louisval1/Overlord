# Milestone 3 spec: staff, walking and jobs

> **Current design lives in [the GDD](GDD.md).** If this file disagrees with the GDD, the GDD wins. This file keeps the detail and the history.

Status: DRAFT for Louis. Rigor is minimal, so this one page replaces a GDD for the
staff and job systems. Source of truth for the idea: design-bible §5 (Employees) and
assumptions A8, A9. Roadmap row: M3. Starting numbers are tuning guesses and live in
data files, never in code.

Written while Milestone 2 was still being built. Where it relies on something M2
provides, it says so under "What M3 expects from M2". If M2 ends up different, only
story M3-S01 changes.

## 1. Goal in one sentence

The player marks rock to dig, hires workers, and workers walk there and dig it on
their own; the player controls the *order* only through per-job-type priorities.

## 2. Player fantasy

"I point at the rock, hire some people, and watch the base grow while I plan the next
room." Pillar 2 (plan, then watch): no unit selection, no orders to individuals.

## 3. What M3 adds

| Piece | What the player sees |
|---|---|
| Dig designation | Drag with the Dig tool; marked rock gets an amber overlay. Right-drag or Esc-drag with the Clear tool removes marks. |
| Hiring | Staff panel → Recruitment: 3 candidates (name, dig skill, fee). Click Hire; the worker appears at the base entrance. Candidates refresh each in-game day. |
| Workers | Capsule placeholders in amber/teal. Walk the grid, stand next to the rock, dig, go idle. Click one to see its name, skill, current job. |
| Job priorities | Staff panel → Jobs: one row per job type with High / Normal / Low / Off. |
| Time | A fixed-rate simulation clock with pause, 1×, 2×, 3× (the top-bar clock from bible §11). |

Out of M3 (kept for later): salaries, Rest/Food/Morale (M4); Scientist, Guard and
Operative roles (they arrive with their milestones, M5, M6, M7); workers building rooms
(rooms stay instant in M3); collision between workers (they may share a tile); hauling
and cleaning jobs; per-person orders (excluded by A9).

## 4. Rules

### 4.1 Roles and staff
- One role live in M3: **Worker**. The data file declares all four roles so later
  milestones only flip a flag (A8).
- A staff member is plain data: id, name, role, cell, skill, state (`idle`, `walking`,
  `working`), current job id. No node holds the truth; the view reads the data.
- Roster cap: 30 (data). Hire fee 100 Funds (data). Fee paid at hiring, no salary in
  M3.

### 4.2 Candidates
- 3 candidates at a time. Each has a name (from a data list) and a **skill** between
  0.8 and 1.2 that multiplies dig speed. Skill is rolled when the day rolls over, from a
  seeded RNG so tests are deterministic. Skill is the only difference between people in
  M3.
- Hiring removes that candidate; an empty slot refills at the next day change.

### 4.3 Jobs
A job is one cell of work: id, type, target cell, status, claimed-by, work remaining.
Status: `open`, `claimed`, `done`, `cancelled`. A job whose target has no reachable
neighbour is `open` but *unreachable*; it is not an error and it wakes up by itself
when the map changes.

M3 job types (data, `assets/data/jobs.json`):

| Type | Created by | Target kinds | Work time at skill 1.0 | Result |
|---|---|---|---|---|
| `dig` | Dig tool drag | soft rock, hard rock | soft 4 s, hard 12 s (3×, bible §3) | cell becomes floor |
| `mine` | Dig tool drag on ore | ore vein | 6 s | cell becomes floor, +Supplies (see 4.7) |

The Dig tool picks the type from the tile kind, so the player makes one gesture.
Bedrock and floor are skipped. (Decision D1 below: whether `mine` ships in M3.)

### 4.4 Priorities (A9)
- Levels per job type: High (3), Normal (2, default), Low (1), Off (0).
- Priorities are global. There is no per-person setting.

### 4.5 Job selection (the one rule that matters)
An idle worker chooses among open, reachable, unclaimed jobs of types whose level is
above Off:
1. Highest priority level wins.
2. Within a level, shortest walking path wins.
3. Ties break on lowest job id (keeps tests deterministic).

A worker finishes the job it has. Changing priorities never interrupts work; it affects
the next choice. A cancelled job drops the worker back to idle at once.

### 4.6 Walking and working
- Movement: AStarGrid2D over the walkable cells (floor, not solid), 4-way only, so
  nobody cuts a corner through rock. Speed 2.0 cells/s (data).
- Working: the worker stands on a walkable neighbour of the target (the *approach
  cell*, nearest by path), counts down the work time divided by skill, then calls the
  map's dig rule (M2) which turns the cell to floor and emits `cell_changed`.
- Because only rock next to open floor is reachable, a dragged rectangle is dug from the
  outside in without any special code.
- Frontier rule: only *frontier* jobs (target has at least one walkable neighbour) are
  candidates. The flag is recomputed for the 4 neighbours of a changed cell on
  `cell_changed`. Interior rock of a big drag is never considered until exposed.
- Shortlisting for speed: frontier candidates are ranked by Manhattan distance and only
  the nearest 8 per priority tier get a real A* path. So the rule in 4.5 is "shortest
  path within the shortlist", not a global optimum; that is deliberate.
- The approach cell comes from one A* run: treat the target as walkable temporarily,
  path to it, and take the second-to-last point. If A* fails the job is marked
  unreachable until the next map change (coalesced to once per tick).
- Budget guard: at most 4 workers select per tick, round-robin by worker id (still far
  inside the 5 s idle limit at 10 ticks/s). Selection and claiming happen one worker at
  a time in id order, so two workers can never take the same job.
- Determinism: work and walk times are converted to whole ticks (`ceil`) and progress is
  kept as integers.

### 4.7 Ore and Supplies
Supplies are a stub counter in the economy data owner until M4. `mine` adds a fixed
amount (data, start 10) to it and the top bar shows it (it already has a Supplies slot
from M1).

### 4.8 Time
Fixed simulation step of 10 ticks per second at 1×; 2× and 3× run more ticks per frame
(capped so a slow frame cannot spiral). Paused = no ticks; the camera and UI still work.
All durations above are in simulation seconds.

## 5. Formulas

- Work seconds = `base_time(type, kind) / skill`.
- Selection key = `(-priority_level, path_length, job_id)`, smallest wins.
- Walk time = `path_length / move_speed`.
- Candidate skill = `lerp(0.8, 1.2, rng.randf())`, rounded to 2 decimals.

## 6. Edge cases

| Case | Rule |
|---|---|
| Target dug by someone else / by M2 instant tool | Job becomes `done` without work. |
| Player cancels a claimed job | Worker goes idle immediately, no refund needed (digging is free). |
| Worker is standing on a cell that must stay walkable | Digging only makes floor, so this cannot trap anyone. |
| Last approach cell gets removed (room placed on it) | Worker's path is invalid; it releases the job and re-selects. |
| All job types Off | Workers idle; no error. |
| No path to any job | Workers idle; the staff panel shows "waiting: no reachable work". |
| Roster full | Hire button disabled with the reason. |
| Not enough Funds | Hire button disabled with the reason. |
| 0 candidates | Panel shows "No candidates until tomorrow". |
| Two workers want the same job | Select and claim run one worker at a time in id order; the second sees it taken. |

## 7. Tuning knobs (all in data)

`assets/data/staff.json`: role flags, hire fee, roster cap, move speed, skill range,
candidate count, name list. `assets/data/jobs.json`: type, allowed kinds, work seconds,
default level, Supplies yield. `assets/data/sim.json`: ticks per second, speed
multipliers, per-frame tick cap, day length.

## 8. What M3 expects from M2 (the contract)

1. `MapData` emits a `cell_changed(cell)` signal (listed as the first M2 task in the M1
   report).
2. A pure dig-rule function: "can this cell be dug, and what does it become?", used by
   both the instant tool and the worker.
3. A tool controller with Select / Dig / Place-room modes, so the Dig tool can change
   from "dig now" to "designate" without edits in `main.gd`.
4. One economy owner holding Funds and a Supplies counter (stub until M4) that M3 can
   charge and credit.
5. A Command Center or start-cavern cell usable as the worker spawn point.
6. One walkability rule `is_walkable(cell)` covering both tiles and rooms (a room
   cell is walkable unless its type says otherwise). Nav uses only this rule. Placing a
   room over a cell a worker stands on is refused with a reason, so nobody is ever
   stranded.

If any of these is missing, M3-S01 adds it.

## 9. Architecture fit (technical review)

Follows the M1 pattern: rules live in `RefCounted` classes under `src/core/` with no
nodes, so gdUnit4 tests run headless; the 3D scene only draws state.

```text
src/core/sim/      sim_clock.gd
src/core/staff/    staff_member.gd, staff_roster.gd, candidate_pool.gd
src/core/jobs/     job.gd, job_board.gd, job_priorities.gd, job_selector.gd
src/core/nav/      nav_grid.gd   (AStarGrid2D, one cell updated per change)
src/ui/            staff_panel.gd (+ priorities rows, recruitment list)
src/view/staff/    staff_view.gd, designation_overlay.gd
assets/data/       staff.json, jobs.json, sim.json
tests/unit/staff|jobs|nav|sim, tests/integration/m3
```

Godot notes (check in the editor, the engine reference has no AStarGrid2D page):
`AStarGrid2D` with `DIAGONAL_MODE_NEVER` and Manhattan heuristic; set `region`, call
`update()` once, then per changed cell only `set_point_solid` (never `update()` per
cell); paths to or from a solid cell fail, so always path to the approach cell. The
tick runs from an accumulator in `_process` and views interpolate between ticks. With at
most 30 staff, plain `MeshInstance3D` capsules are enough (no MultiMesh). Never `extends`
an inner class of your own (an error in 4.8).

Everything is plain data (ids, cells, numbers, no node references), so M8 saving needs
no rewrite.

## 10. Acceptance (from the roadmap, made testable)

1. A designated rock rectangle is fully dug by hired workers with no player input after
   hiring.
2. Setting `mine` to High and `dig` to Low makes workers take ore first; swapping the
   levels swaps the order.
3. 20 workers and 100 designated cells finish with no worker idle more than 5 simulated
   seconds while reachable work exists, and the tick costs under 2 ms on the dev PC.
4. Hire fails with a clear reason when Funds or roster are short.
5. Pause stops all work; 3× is three times faster.

## 11. Decisions for Louis

- **D1, second job type**: one job type makes priorities pointless, so the spec ships
  `mine` (ore) beside `dig` (rock). Recommended. The alternative is Dig only and
  priorities tested with a fake type until a real second type exists.
- **D2, hiring style**: 3 candidates with different skill (recommended) vs. one-click
  hire of identical workers.
- **D3, room building**: keep rooms instant in M3 (recommended, matches the roadmap) vs.
  make workers build rooms too (adds a second job family, roughly +3 stories).

## Theme note (2026-12-15)

The theme is now The Undercroft (see `design/design-bible.md`). Display names only;
no M3 rule changes: Worker → **Runner**, Scientist → **Tinker**, Guard → **Lookout**,
Operative → **Cutpurse**. **Loyalty = Morale** (M4), with one extra rule: very low
Loyalty means the person may inform on the guild, not only quit
(`design/theme-undercroft/systems-and-loops.md`).
