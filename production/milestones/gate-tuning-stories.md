# Gate tuning story breakdown: Louis playtest 1 fixes

Spec: [design/gate-tuning.md](../../design/gate-tuning.md). Verdict TUNE: fix and
retest; no M4.5 work (`design/playtest-gate.md` §3 freeze holds). Rigor: minimal
(tests with the code; evidence screenshots required for UI and visual stories, in
`production/qa/evidence/gate-tuning/`). Code root `src/`, tests in `tests/unit/` and
`tests/integration/`. Rough budget: 6 days expected (4 optimistic, 8 pessimistic).

## Dependency graph

```text
A  GT-01 bunk/seat slot cells          GT-02 room info panel + income tooltips
B  GT-03 room build state --> GT-04 build jobs (Runners build) --> GT-05 foundation look
C  GT-03 --> GT-06 station config + service --> GT-07 tend Cistern / sort Hoard
D  GT-01, GT-04, GT-07 --> GT-08 status icons + AR-024 --> GT-09 retest build
```

GT-01 and GT-02 are parallel-safe. GT-03 touches every room consumer, so it goes alone
before GT-04 and GT-06; after it, GT-04 and GT-06 are parallel-safe.

## Stories

| ID | Batch | Story | Type | Depends on | Acceptance (what proves it) |
|---|---|---|---|---|---|
| GT-01 | A | **Bunk and seat slot cells.** Rooms expose slot cells (first cell of each `tiles_per_slot` group); `NeedSeeking` reserves a free slot cell, walks to it, releases on end/abort/room removal. Spec E. | Logic | none | Unit: 3 tired Runners in one 2x3 Bunks end on 3 different cells; a 4th goes to a second Bunks; removing the room frees its reservations; Kitchen seats behave the same. Existing M4-S08 tests pass. |
| GT-02 | A | **Room info panel and income tooltips.** Select-click on a room shows name, `purpose`, state, slots with occupant names, rates from data; Table shows the Income block; top-bar Coin/Oil/Supplies get the same text as tooltips. All strings in `rooms.json` / `hud.json`. Spec A. | UI | none | Screenshots: Bunks with 2 sleepers named; Cistern; Table Income block; top-bar tooltip. Scene test: panel text changes when a `economy.json` rate changes. |
| GT-03 | B | **Room build state.** `PlacedRoom.built_tiles`; unbuilt rooms ignored by oil capacity, Supplies cap, lamp-oil demand, need seeking and stations; `room_completed` signal; unfinished removal refunds `unfinished_refund_rate`, Table foundation removable. | Logic | GT-01 | Unit: foundation adds no capacity/cap/burn/beds; completion adds them once; unfinished removal refunds 100%; finished keeps 50%; finished Table not removable. |
| GT-04 | B | **Build jobs.** Placing posts one `build` job per cell (`jobs.json`, Normal); Runners claim, work `build_seconds_per_tile` from an adjacent cell, increment `built_tiles`; removal cancels open/claimed build jobs. | Integration | GT-03 | Integration on a headless map: 2 Runners finish a 2x2 Cistern in about 4 x 3 s / 2; the room starts holding oil only at completion; removing mid-build frees both Runners. |
| GT-05 | B | **Foundation look.** Translucent scaffold-tint floor, no props, `Building n/N` label; props appear on completion. Alpha and tint in data. | Visual/Feel | GT-04 | Screenshots: foundation, half built, complete. Lead sign-off. |
| GT-06 | C | **Station config and service.** `rooms.json.<id>.station`; `tend_cistern`, `sort_hoard` job types (Low); a service keeps one job per station cell while below cap and Coin covers oil; stops at cap. | Logic | GT-03 | Unit: built 2x2 Cistern posts 2 jobs; none for a foundation; none at oil capacity or with Coin < oil cost; jobs return when stock drops. |
| GT-07 | C | **Tending and sorting.** Completed shift applies yield (oil for Coin, Supplies), reposts the job; `oil_inflow_per_tile_per_day` = 0. GT-02 panel shows the station lines. | Integration | GT-06, GT-02 | Integration: with no dig jobs, 2 Runners raise oil and Supplies to cap and then go idle; a dig job outranks tending. Screenshot: Cistern panel with 2 tenders. |
| GT-08 | D | **Runner status icons.** Placeholder billboard icon per Runner, priority order in spec C, colours/letters in `hud.json`; write `design/asset-requests/AR-024-runner-status-icons.md` and README row. | UI | GT-01, GT-04, GT-07 | Screenshots: one frame showing sleeping, eating, hungry, building, mining, tending, idle at two zoom levels. Unit: icon priority function. |
| GT-09 | D | **Retest build.** Real-window 20-min session with the gate checklist, Web export, link for Louis; short note appended to `design/playtest-gate.md` §2 ("Retest 1"). | Visual + report | all | Evidence PNGs in `production/qa/evidence/gate-tuning/`; Web build loads and runs 5 min; Louis has the link. |
| GT-10 | A | **Unmet needs cost Loyalty.** Spec F: `slept_in_place_today` and `meal_failed_today` flags set in `need_seeking.gd`, read by `loyalty.gd` `care_term()` with `no_bed` -2, `no_meal` -2, `care_floor` -6 in `staff.json.loyalty`; flags cleared after the day-change Loyalty step; Runner info line shows `Slept on the floor` / `Went hungry`. | Logic | none | Unit: tired and no free bed gives -1 + -2 = -3 care at day change; hungry and no seat gives -2 + -2; both in one day clamp at -6; one failure or several in a day count once; flags clear; a fed, rested Runner is still +1. Integration: 3 Runners, 2 beds, the third sleeps on the floor and loses 2 extra Loyalty at day change. Size S (about an hour of build time). |

## Risks

- **GT-03 touches 5 consumers** (oil store, supplies cap, lamp oil, seeking, renderer):
  keep it alone and merge first in batch B.
- **Build wait at start**: a slow first room reads as busywork; tune `build_seconds_per_tile` (data).
- **Station jobs crowd the board**: Low priority plus cap check; watch tick cost with 12 Runners.
- **Oil now depends on crew**: no tenders means dark rooms; panel and icons must make this readable.
- **AR-024 art** lands after the retest; placeholders must be readable on their own.
