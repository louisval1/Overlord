# Milestone 3 story breakdown: staff and jobs

Spec: [design/m3-staff-and-jobs.md](../../design/m3-staff-and-jobs.md). Rigor: minimal
(tests are written with the code; evidence screenshots are still required for visual
and UI stories, in `production/qa/evidence/m3-*/`). Code root `src/`, tests in
`tests/unit/` and `tests/integration/`.

Start condition: Milestone 2 merged to `main`. M3-S01 is the only story that touches M2
files, so it goes first and alone.

## Dependency graph

```text
S01 contract --> S02 sim clock ----------------------+
             --> S03 nav grid --> S05 job selector --+--> S07 staff controller --> S09 panel UI --> S11 playtest + report
             --> S04 job board + priorities ---------+        |                       ^
             --> S06 staff roster + candidates ---------------+                       |
                                                    S08 views (workers, overlay) -----+
                                                    S10 data files (needed by S02-S06; trivial, do inside S02)
```

After S01, S02, S03, S04 and S06 are independent (parallel-safe, different files). S05
needs S03 and S04. S07 needs S02 to S06. S08 needs only the data types from S04 and S06,
so it can start next to S07.

## Stories

| ID | Story | Type | Depends on | Acceptance (what proves it) |
|---|---|---|---|---|
| M3-S01 | **M2 contract.** Confirm or add the six items in spec §8 (`cell_changed`, pure dig rule, tool controller modes, economy owner with Supplies stub, spawn cell, `is_walkable` incl. rooms and the refusal to place a room under a worker). Dig tool in "designate" mode behind a flag; instant mode stays for tests. | Integration | M2 merged | Unit: `cell_changed` fires once per `set_kind`, not for no-ops; dig rule returns the same answer for the instant and designate paths. Existing 42+ tests still pass. |
| M3-S02 | **Sim clock and data files.** `sim_clock.gd` (fixed 10 Hz, speeds 0/1/2/3, per-frame tick cap), `staff.json`, `jobs.json`, `sim.json` with loaders on `DataFile`. Top-bar clock and speed buttons. | Logic + UI | S01 | Unit: N frames at 2× give 2N ticks; pause gives 0; cap holds on a 1 s frame; bad file logs an error and falls back. Screenshot of the top bar with speed buttons. |
| M3-S03 | **Nav grid.** `nav_grid.gd` wraps `AStarGrid2D`, 4-way, built from `MapData`, updates single cells on `cell_changed`. Functions: `path(from, to)`, `approach_cell(target, from)` (one A* with the target temporarily open, second-to-last point), `is_frontier(cell)`. `DIAGONAL_MODE_NEVER`, one `update()`, then `set_point_solid` only. | Logic | S01 | Unit on small test maps: path around a wall, no diagonal corner cut, no path to sealed room, `approach_cell` picks nearest by path, update after a cell is dug opens a new route. |
| M3-S04 | **Job board and priorities.** `job.gd`, `job_board.gd` (add, cancel, claim, release, complete, query by status), `job_priorities.gd` (level per type, default Normal). Designation creates one job per diggable cell (type from kind), skips bedrock and floor, ignores duplicates. | Logic | S01, S02 | Unit: duplicate designation is a no-op; cancel frees a claim; claim is exclusive; priorities default Normal and round-trip through a plain Dictionary. |
| M3-S05 | **Job selector.** `job_selector.gd`: pure function `choose(worker_cell, board, priorities, nav) -> job_id or -1` using the rule in spec §4.5 over frontier jobs only, Manhattan shortlist of 8 per tier, then A*. | Logic | S03, S04 | Unit: higher level beats nearer job; equal level picks the shorter path (not the shorter Manhattan); tie picks lowest id; Off is never chosen; unreachable is skipped; result is identical on repeat runs. |
| M3-S06 | **Roster and candidates.** `staff_member.gd`, `staff_roster.gd` (hire, cap, spawn cell), `candidate_pool.gd` (3 candidates, seeded skill 0.8 to 1.2, refresh on day change). Hire charges the economy owner. | Logic | S01, S02 | Unit: hire at exact funds works and at one less fails with a reason; cap blocks; same seed gives same candidates; hired candidate leaves the pool; refresh fills empty slots only at day change. |
| M3-S07 | **Staff controller.** `staff_controller.gd` ticks every worker: idle, select, claim, walk, work, finish, dig via the dig rule. Select and claim one worker at a time in id order, at most 4 selections per tick (round-robin). Whole-tick integer timers. Handles lost approach cell, cancelled job, and re-check of unreachable jobs on `cell_changed` (coalesced per tick). | Integration | S02 to S06 | Integration on a headless map: one worker digs a 3×3 block outside-in; ore-first when `mine` is High; pause halts; speed 3× is 3× faster; sealed designation completes after the seal is opened; **20 workers and 100 cells finish with no worker idle over 5 s while reachable work exists, mean tick under 2 ms (logged, not asserted in CI).** |
| M3-S08 | **Views.** `staff_view.gd` (capsule per worker from roster data, smooth move between ticks), `designation_overlay.gd` (amber cell markers, red-tinted for unreachable), selection of a worker shows name, skill, job in the info panel. Placeholder meshes only; no art request needed in M3. | Visual | S04, S06 | Retained screenshots in `production/qa/evidence/m3-views/`: workers mid-walk, designation overlay with one unreachable cell, worker selected, at two camera rotations. No errors in the log. |
| M3-S09 | **Staff panel UI.** Bottom-bar Staff button opens a panel with two tabs: Recruitment (3 candidate rows, Hire buttons with disabled reasons) and Jobs (priority rows High / Normal / Low / Off). Roster list with each worker's state. Theme colours from `ui_palette.gd`. | UI | S06, S07 | Screenshots of each tab and of a disabled Hire with its reason; scene test: clicking Hire adds a worker, clicking a priority button changes the level in `job_priorities`. |
| M3-S10 | **Dig tool designate mode and clear tool.** Tool controller wiring: drag-rectangle designates, right-drag clears, preview colours reuse M2's drag preview. | Integration | S01, S04 | Scene test: a drag over mixed rock creates the expected job count and types; clearing removes only unclaimed and claimed jobs in the area and frees workers. |
| M3-S11 | **Playtest, report and roadmap tick.** Run the 20-worker session in the real window, record the manual checklist, write `production/milestones/m3-report.md` (format of the m1 report), mark M3 done in the roadmap. | Visual + report | all | Report lists tests performed, controls, known issues and next task; evidence PNGs committed. |

## Suggested order and parallel lanes

1. **Lane A, alone:** S01 (touches M2 files).
2. **Lane B, parallel:** S02, S03, S04, S06 (separate files, separate tests).
3. **Lane C, parallel:** S05 (after S03 and S04), S08 (after S04 and S06), S10.
4. **Lane D:** S07, then S09, then S11.

Roughly 11 stories, 4 of them runnable side by side after S01.

## Manual playtest checklist (S11)

- Hire 3 workers with different skills; do their dig speeds feel different?
- Drag a 10×10 area; do workers spread out or bunch up and look silly?
- Flip `mine` and `dig` between High and Low mid-dig; does the order follow within a few
  seconds?
- Hire to 20 workers and dig a long corridor; does anyone stand idle while work exists?
- Pause, 1×, 2×, 3×: does everything stay in sync (walking, digging, clock)?
- Rotate the camera 90° four times while workers walk: do capsules and overlay stay
  aligned with the tiles?

## Risks

- **M2 differs from the contract.** Cost lands in S01 only; do not start S02 to S06 until
  S01 is merged.
- **Pathfinding cost** (roadmap risk): bounded by the shortlist and event-driven
  re-checks; measure in S07 before adding more job types.
- **Corridor bunching:** workers may share tiles by design, so a corridor can look odd
  but cannot deadlock. Real collision is out of scope.
- **Art:** none required for M3 (capsules). A real worker model belongs in the M9 art
  pass; queue it then.
