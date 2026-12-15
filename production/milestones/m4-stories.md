# Milestone 4 story breakdown: coin, lamp oil, supplies, wages and needs

Spec: [design/m4-economy-and-needs.md](../../design/m4-economy-and-needs.md). Rigor: minimal
(tests are written with the code; evidence screenshots are still required for visual
and UI stories, in `production/qa/evidence/m4-*/`). Code root `src/`, tests in
`tests/unit/` and `tests/integration/`.

Start condition: Undercroft theme merged to `main` (PR 15). M4-S01 renames ids used by
M2/M3 code and tests, so it goes first and alone.

## Dependency graph

```text
A  S01 names in data --> S02 cell fields (round-trip)
B  S01 --> S03 economy config + stores --> S04 wages
                                       --> S05 lamp oil + dark order --> S06 dark-room effect
C  S03 --> S07 needs model --> S08 need seeking (Kitchen, Bunks) --> S09 Loyalty + informer
                                                                       ^ S04
D  S04, S05 --> S10 HUD resource bar + dark tint
   S08, S09 --> S11 Runner info + Loyalty icon --> S12 30-min playtest + report
```

After S01, S02 and S03 are parallel-safe. After S03, S04, S05 and S07 are parallel-safe
(separate files). S09 needs S04 (days_late) and S08.

## Stories

| ID | Batch | Story | Type | Depends on | Acceptance (what proves it) |
|---|---|---|---|---|---|
| M4-S01 | A | **Undercroft names in data.** Rename room ids and display names (spec §1, 8 rooms, Training Room removed), role ids (runner, tinker, lookout, cutpurse, fixer off), reason texts and HUD labels. Add `staff.default_role`; delete the `StaffConfig.WORKER` constant. Update fixtures and tests. | Config/Data | PR 15 merged | `grep` finds no old room or role id in `src/`; all existing tests pass with new ids; catalog test asserts 8 room types and 5 roles. Smoke: place a Guildmaster's Table in the real window. |
| M4-S02 | A | **Cell fields as plain data.** `MapData` gains `level`, `wet`, `support`, `hidden`, `fittings` with defaults from `tiles.json.cell_defaults`; sparse `to_dict()` / `from_dict()`. No rule reads them. | Logic | S01 | Unit: default map round-trips to an equal map; a map with one non-default value of each field round-trips exactly; sparse dict omits default cells; unknown keys are ignored with an error log. |
| M4-S03 | B | **Economy config and stores.** New keys in `economy.json` (oil, supplies cap, price, dark mult); `oil_store.gd` (stock, capacity from Cistern tiles); Supplies cap from Hoard tiles; mining credit clamped. | Logic | S01 | Unit: capacity follows room add/remove; start stock clamps to capacity; mining at the cap loses the excess; bad file falls back with an error. |
| M4-S04 | B | **Wages at payday.** `payroll.gd` runs at day change in id order: `due = owed + wage`, pay in full or carry, `days_late`. Wages from `staff.roles.<id>.wage`. | Logic | S03 | Unit: exact coin pays and zeroes `owed`; one short carries `owed` and `days_late = 1`; three missed days accumulate; id order decides who is paid when coin covers only some. |
| M4-S05 | B | **Lamp oil hourly tick and dark order.** Inflow (coin-limited), demand, darken by `(dark_order, id desc)`, Table last, relight in reverse (spec §5). | Logic | S03 | Unit: with ample oil all rooms lit; shortfall darkens Long Table, then Nook, then Crypt, in that order; Table darkens only when it alone is short; relight order is the reverse; inflow stops when coin is short; per-room override changes the order. |
| M4-S06 | B | **Dark-room effect.** Rooms expose `is_dark`; meal and sleep timers in dark rooms use `dark_work_mult`; `room_darkened` / `room_relit` signals. | Integration | S05 | Integration on a headless map: draining oil darkens the Kitchen and a meal takes 2x as long; refilling relights it; signals fire once per change. |
| M4-S07 | C | **Needs model.** Food and Rest per Runner (decay per tick, thresholds, work multiplier), all values in `staff.json.needs`. | Logic | S03 | Unit: Food falls 66 per day within 0.1; Rest falls only while awake; multiplier is 0.8 at Rest 29, 0.5 at Rest 9, 0.25 at Rest 9 and Food 0. |
| M4-S08 | C | **Need seeking.** Staff controller: hungry Runner releases its job, walks to the nearest Kitchen with a free seat, eats (1 Supplies), returns to work; tired Runner sleeps in Bunks or in place at x0.5; Food before Rest; retry hourly. | Integration | S06, S07 | Integration: a hungry Runner eats and Supplies drop by 1; with 0 Supplies it goes back to work and retries; full Bunks means sleeping in place; the released job is taken by another Runner. 20 Runners, mean tick under 2 ms (logged). |
| M4-S09 | C | **Loyalty daily rule and informer flag.** pay_term + care_term at day change after wages; clamp; `informer` set at L < 15, sticky. | Logic | S04, S08 | Unit: paid, fed and rested gives +2; late 3+ days, hungry and tired gives -9; clamp at 0 and 100; L 15 is not flagged, L 14 is; the flag stays when L rises. |
| M4-S10 | D | **HUD resource bar and dark tint.** Top bar Coin, Lamp oil `stock / capacity` (red plus `N dark`), Supplies `n / cap`; Power, Intel, Heat removed; dark rooms tinted soot black. Labels in `hud.json`. | UI | S04, S05 | Screenshots in `production/qa/evidence/m4-hud/`: normal bar; oil short with 2 dark rooms visible; Supplies at cap. Scene test: labels update on each store signal. |
| M4-S11 | D | **Runner info and Loyalty icon.** Info panel shows Food, Rest, Loyalty (when < 40); icon over Runners under 40; staff panel row warning; informer only in debug line. | UI | S08, S09 | Screenshots in `production/qa/evidence/m4-needs/`: a hungry Runner selected; low-Loyalty icon at two camera rotations; staff panel with a warning row. |
| M4-S12 | D | **Playtest, report and roadmap tick.** 30-minute real-window session with 10 Runners; checklist below; write `production/milestones/m4-report.md`; mark M4 done. | Visual + report | all | Report lists tests, controls, known issues, next task; evidence PNGs committed. |

## Suggested order and parallel lanes

1. **Lane A, alone:** S01.
2. **Lane B, parallel:** S02, S03.
3. **Lane C, parallel:** S04, S05, S07.
4. **Lane D:** S06, then S08, then S09; S10 can start after S04 and S05.
5. **Lane E:** S11, then S12.

## Manual playtest checklist (S12)

- After 30 minutes (3 days), can you say from the top bar alone how much coin, oil and
  Supplies you have, and whether anything is dark?
- Remove the Cistern: do rooms go dark in the order the spec lists, Table last?
- Hungry Runners: do they walk to the Kitchen and back without stalling the dig?
- Drop coin below the wage bill: do Loyalty icons appear within 2 days?
- Does anything flicker (rooms toggling dark and lit each hour)?

## Risks

- **S01 rename churn** touches 12+ test files; keep it alone and merge first.
- **No coin income in M4** (fences arrive M7): the session is a slow drain; check it
  still reads as a pressure, not a timer.
- **Dark-room flicker** at the oil break-even point; if seen, add a relight margin
  (data) in S05.
- **Pathfinding cost** rises with need trips; measure in S08.
- **Art:** dark tint and icon are placeholders; queue real art in M9.
