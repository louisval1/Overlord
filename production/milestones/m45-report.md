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
