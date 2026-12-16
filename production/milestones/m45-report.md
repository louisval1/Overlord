# M4.5 Report: first playable raid slice

Status: slice verified end to end through the real main scene (S15a). Date: 2026-12-16.

## 1. What was built (24 slice stories)

| Batch | Stories |
|---|---|
| B0 | S00 edge-nav spike, S01 data files and loaders |
| B1 | S01b Lookout live and hireable, S02 combat core, S03 barrier registry |
| B2 | S03d door control, S03a barrier placer |
| B3 | S03g edge-aware nav, S03j edge tool and ghosts, S07 order queue (Move, Seal), S03b breach pricing |
| B4 | S03k breach execution and repair, S09 selection and smart order, S14b barrier views |
| B5 | S05 intruder roster and the burglar, S12 selection card |
| B6 | S05b intruder fog of knowledge, S14 unit views, S08 stances, engagement, Attack and Capture, S10 Holding Cells zone and slots |
| B7 | S08b Downed, bind and carry, S11 Ransom and Release |
| B8 | S13b prisoner screen, S15a slice build and verification |

## 2. How to launch

- Web: https://louisval1.github.io/Overlord/
- Godot 4.8: open the project, run `res://src/main.tscn`, or `godot --path . res://src/main.tscn`.

## 3. Controls

Z select, X dig, T place zone, Del remove, F furniture, B wall, N door, G resize, U set door to Auto,
F5 spawn a burglar. Click or box-select crew, right-click for the smart order (move, seal door,
capture an intruder). Esc cancels. Stance buttons are on the selection card. Selecting a Holding
Cells zone opens its furniture menu and the prisoner screen.

## 4. Tests

- New: `tests/integration/main/main_slice_test.gd` (2 tests). Full loop with real input: Table zone,
  2 Lookouts hired, Fence's Hoard with chest, Holding Cells with cell door and cot, brick wall plus normal
  Auto door, F5 key spawns a burglar, it breaches the door, box-select (real release path),
  real right-click orders both Lookouts, burglar goes Downed, Bound, Carried, Captive on the cot slot,
  `HoldingService.captives()` holds it, Lookouts have no orders left, prisoner screen Ransom button
  pays 60 Coin. Second test: vault door plus vault wall, the burglar gives up and the door stays standing.
- Full suite after this work: 757 test cases, 0 errors, 0 failures, 0 orphans.
- Evidence: `production/qa/evidence/m45-slice/holding-lookout-burglar.png` (Holding Cells with
  door and cot, two Lookouts hired, burglar spawned via `--evidence-spawn-intruder=burglar`: no crash).

## 5. Known issues

- No bug was found by the slice test; the loop passed on the first run once the test itself used the
  right ids (wall tiers are `brick_wall`, `vault_wall`, etc.; the smart order on a standing intruder is Capture, not Attack).
- Only a headless sim run and one software-GL screenshot were done; no real-window run of the whole
  raid, no Web export check and no 5-minute Web soak yet. Screens for burglar entering, door picked,
  capture, cell and ransom are still to be captured in a real window.
- The slice test builds zones and furniture through services (no build jobs), so Runner build time
  and Lookout pathing through doors on the way to a fight are only lightly exercised.
- The test hires Lookouts directly from the roster service, not via the staff panel buttons.
- Recruit is disabled by design (later milestone).

## 6. Next task

Louis plays the retest 5 checklist (`design/playtest-gate.md` section 8). Then: capture the missing
real-window evidence, Web export smoke check, and tune breach times and ransom values from his notes.


## 7. Completion pass (2026-12-16): the post-slice stories

All 35 stories are built. After the slice (sections 1 to 6) these landed, each as its own merged PR with tests:

| Stories | What it gives the player | PR |
|---|---|---|
| S06 sight, alerts, S13 event feed | Pings and a feed of what happened; Tab jumps to the next alert | 73, 76 |
| S04 traps, trap tool | Place, arm and reset traps (key I, `[ ]` cycle) | 74, 75 |
| S05d Watch patrol | Groups of three that search for hidden doors | 77 |
| S11b Recruit | Turn a captive into crew | 78 |
| S05e spy and bribe | Gilt-Hands bribes a sealed door; seal and bribe odds from data | 79 |
| S09b queue and groups | Shift+right-click queues orders; Ctrl+1..5 save groups, 1..5 recall, press twice to jump | 80 |
| S03e, S03f door panel | Role presets, copy and paste, tier upgrade with cost, zone door modes, door lines in the feed | 81 |
| S03c barrier palette | Wall and Door tiers in plain words (right side), weakest piece on the burglar's route | 82 |
| T1, T1a, T2, T3 training | Runners retrain into Lookouts at a Guard post (or a finished job room); Train and Cancel buttons; `pit_fight` field; no `morale` keys exist | 83 |

- Tests: 897 cases, 0 failures on the last full run.
- Perf probe (headless, not an assertion): 20 crew, 30 barriers, 10 intruders spawned, mean sim tick about 0.3 ms
  (budget 2 ms). One-off measurement, not tracked in CI.
- Evidence retained under `production/qa/evidence/` (`m45-barriers`, `m45-groups`, `m45-training`, `traps`, and the earlier slice folders).

### Known issues and gaps

- The raid retest (`design/playtest-gate.md` section 8) is still waiting for Louis. No one has played the whole loop in a real window since the toolbar rework.
- The 20-minute real-window playtest of S15 was not done: there is no display here. The automated slice test, the full suite and software-GL screenshots stand in for it.
- The weakest-link line has unit tests but no screenshot: the evidence map has no barrier on the burglar's route.
- `main_dig_test` (`test_key_2_then_drag_digs_rock_into_floor`) is flaky: it failed once in CI and once locally in a full run and passes alone. Root cause not found. CI re-run passed.
- Door panel hotkeys (O, L, Shift+C, Shift+V) were not added; the buttons do the same. The extra door badges are not drawn yet.
- Watch ram against a vault door is not covered by a test.
- Only the Lookout can be trained today; Tinker, Cutpurse and Fixer are in data but their roles are not live. The Rat Pit and Crown and Rat belong to GT-13..18.
- Save and load do not exist yet (M8), so `pit_fight` persistence is untested.

## 8. Next task

Louis plays the raid retest. Then Crown and Rat (GT-13..18), floors and hallways, and the polish backlog.
