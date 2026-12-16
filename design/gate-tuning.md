# Gate tuning: Louis playtest 1 fixes (verdict TUNE)

> **Current design lives in [the GDD](GDD.md).** If this file disagrees with the GDD, the GDD wins. This file keeps the detail and the history.

Status: DRAFT for Louis. Scope: readability and crew-work fixes only; still at the
gate (`playtest-gate.md`), no M4.5 work. All numbers and text live in data.

## A. Room info panel (click a room with Select)
Panel title = room name; body lines from `rooms.json.<id>.purpose` and `hud.json` templates:
- Purpose, one line (e.g. Cistern "Runners refine lamp oil here; lit rooms burn it").
- State: `Building 4/9 tiles` / `Lit` / `Dark (no oil)`.
- Slots: `Beds 2/3 in use: Mara, Pell` (Bunks), `Seats` (Kitchen), `Stations` (Cistern, Hoard).
- Rates, computed from data: Cistern `+2 oil per shift (2 Coin), holds 200`;
  Hoard `+1 Supplies per shift, raises cap by 25/tile`; Kitchen `1 Supplies per meal, 10 s`;
  Bunks `Rest +400/day`; every room `burns 0.5 oil/tile/day`.
- Table panel adds an **Income** block, also shown as hover tooltips on the top bar:
  Coin `+3 per dug cell, +4 per hour guild tithe (temporary); out: wages 4/Runner/day, oil`.
  Supplies `+10 per ore vein mined, +1 per Hoard shift; out: 1 per meal`.
  Lamp oil `+2 per Cistern shift; out: 0.5 per lit tile per day`.

## B. Idle work loop: station jobs (smallest version)
- `rooms.json.<id>.station = {job_type, tiles_per_station}`; Cistern and Hoard only.
- New `jobs.json` types `tend_cistern` (30 s, yields 2 oil, costs `oil_price` per oil)
  and `sort_hoard` (30 s, yields 1 Supplies, TEMPORARY until M7 supply runs).
  Default priority **Low**, so dig, mine and build always win.
- A built station room keeps one job per station cell on the board while its store is
  below cap (oil < capacity, Supplies < cap) and Coin covers the oil. At cap: no jobs,
  Runners go idle (icon shows why: idle).
- Completing a shift applies the yield and reposts the job. Uses the existing
  claim/walk/work path; Food/Rest speed penalty applies.
- `economy.json.oil_inflow_per_tile_per_day` set to 0: oil now only comes from tending.

## C. Status icon over each Runner
Billboard above the capsule, one icon, priority: sleeping > eating > hungry (Food <
seek threshold, or walking to Kitchen) > building > mining/digging > tending > walking
> idle. Placeholder: coloured shape + letter (Z, E, !, B, M, T, >, ?), colours and size in
`hud.json.status_icons`; Loyalty icon stays beside it. Final art, one request
**AR-024 Runner status icons** for Codex: 8 icons, 64 px, one atlas, readable at
max zoom-out: sleeping (Zz), eating (bowl and spoon), hungry (empty bowl, red),
building (hammer), digging/mining (pick), tending (oil drop over crate), walking
(boot), idle (ellipsis). Undercroft palette, dark outline.

## D. Rooms are built by Runners
- Placing pays the full price up front and creates a **foundation**: the room is in
  the registry with `built_tiles = 0`, drawn translucent (alpha in data) with a
  scaffold tint, no props, and a `Building n/N` label.
- One `build` job per room cell goes on the job board (Normal priority).
  `rooms.json.<id>.build_seconds_per_tile` (start: 3 s; Table 2 s). The worker works
  from an adjacent walkable cell, like digging.
- Until every tile is built the room does nothing: no beds, seats, stations, oil
  capacity, Supplies cap, oil burn or dark order. On the last tile: props appear,
  `room_completed` signal, stores recompute.
- Removing an unfinished room: build jobs cancelled, refund `unfinished_refund_rate`
  (1.0) of the price paid. Finished rooms keep `refund_rate` (0.5). Table: a
  foundation may be removed; a finished one may not (unchanged).

## E. Bunk bug ("2 bunks, only 1 used")
Cause in `src/core/staff/need_seeking.gd` `_nearest()`: the target cell is the
room cell closest to the Runner (`clampi` of its position into the rect), so every
sleeper walks to and lies on the **same edge tile**; beds are only a counter, never a
place. Also the nearest room is filled first (a 2x3 Bunks has 3 beds), so a second
Bunks room sits empty until 3 sleep at once.
Fix: each room has bed/seat cells (the first cell of every `tiles_per_slot` group,
row order); a session reserves one free slot cell and walks there; release on end or
abort. Room choice stays nearest-with-a-free-slot (now visible via panel A). Same fix
for Kitchen seats.

## F. Unmet needs cost Loyalty (Louis, 2026-12-16)
Loyalty is the single happiness stat. Today (`m4-economy-and-needs.md` section 7) a
Runner loses Loyalty at day change only while Food < 40 (-2) or Rest < 30 (-1). Louis wants
the failure itself to hurt: tired and no bed, hungry and no meal.
- **No bed:** if a tired Runner could not claim a free bed today and slept in place, set
  `slept_in_place_today`. At day change: `loyalty_no_bed` = **-2** (on top of tired -1).
- **No meal:** if a hungry Runner's search failed today (no Kitchen, no free seat, or 0
  Supplies), set `meal_failed_today`. At day change: `loyalty_no_meal` = **-2** (on top of hungry -2).
- Both flags clear after the Loyalty step. Several failures in one day count once.
- **Cap:** `care_term` never goes below `loyalty_care_floor` = **-6** per day, so one bad day
  cannot wipe out a crew.
- **Readable:** Runner info line shows `Slept on the floor` / `Went hungry`; the status icon
  and staff panel already surface low Loyalty (spec C).
- **Worked example:** Food 20, no seat today, Rest 50: hungry -2, no meal -2, paid +1 = **-3**.
  Same day, Rest 20 and slept on the floor: tired -1, no bed -2 more = **-6** total with the cap.
- Data keys in `staff.json.loyalty`: `no_bed`, `no_meal`, `care_floor`. Code: set the two flags in
  `need_seeking.gd` where the sleep-in-place and failed-retry branches already are; read them in
  `loyalty.gd` `care_term()`; clear at the end of `apply_day()`.

## Assumptions (all data, Louis may change)
T1 Shift 30 s; oil 2 per shift at 1 Coin each; Supplies 1 per shift. A full-time tender
makes ~40 oil/day (40 Coin); a 32-tile base burns 16/day. T2 Station jobs Low priority. T3 Build 3 s per tile.
T4 Full refund for unfinished rooms. T5 Hoard Supplies is a stand-in like the coin
stub; removed with M7. T6 No new rooms, resources or roles.
