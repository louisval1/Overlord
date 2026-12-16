# Milestone 4 spec: coin, lamp oil, supplies, wages and needs

> **Current design lives in [the GDD](GDD.md).** If this file disagrees with the GDD, the GDD wins. This file keeps the detail and the history.

Status: DRAFT for Louis. Rigor minimal: this page replaces a GDD. Sources: roadmap
row 4; design-bible §3-§6; systems-and-loops §4.1-4.2, §5.1, §5.6, §6.1, §6.4, §15.3-15.4;
lore-bible §8. Every number lives in data, never in code. Time: 1 day = `sim.ticks_per_day`
(6000 ticks = 10 min at 1x); 1 hour = day / 24.

## 1. Undercroft names (data only)

| Old id | New id | Display name | Min size | Coin/tile | Start | dark_order |
|---|---|---|---|---|---|---|
| command_center | guildmasters_table | Guildmaster's Table | 3x3 | 30 | yes, unique | 99 (last) |
| barracks | bone_bunks | Bone Bunks | 2x3 | 15 | yes | 6 |
| mess_hall | cellar_kitchen | Cellar Kitchen | 3x3 | 20 | yes | 5 |
| generator_room | lamp_cistern | Lamp Cistern | 2x2 | 40 | yes | 7 |
| storage | fences_hoard | Fence's Hoard | 2x2 | 10 | yes | 4 |
| laboratory | cartographers_crypt | Cartographer's Crypt | 3x3 | 25 | tier 1 | 3 |
| security_office | watchers_nook | Watchers' Nook | 2x3 | 25 | tier 1 | 2 |
| operations_room | long_table | The Long Table | 3x3 | 35 | tier 1 | 1 |
| training_room | (removed) | | | | | |

Roles (`staff.json`): worker->runner (Runner, live), researcher->tinker (Tinker),
guard->lookout (Lookout), envoy->cutpurse (Cutpurse), plus fixer (Fixer, declared,
off). `staff.default_role` replaces the `StaffConfig.WORKER` constant. Reason texts
and HUD labels use Coin / Table / Runner wording (`rooms.json`, `staff.json`, `hud.json`).

## 2. Cell fields (plain data, unused in M4)

`MapData` gains per cell: `level` int 0, `wet` int 0, `support` int 0, `hidden` bool
false, `fittings` Array of StringName (empty). Defaults in `tiles.json.cell_defaults`.
`to_dict()` / `from_dict()` round-trip: kinds plus non-default fields only (sparse,
keyed `"x,y"`). No rule reads them yet.

## 3. Coin and wages (`economy.json`, `staff.json`)

Coin is the existing Wallet balance renamed in text (never negative in M4).
Wage per day per role: Runner 4, Tinker 6, Lookout 6, Cutpurse 8, Fixer 10
(`staff.roles.<id>.wage`). Payday at each day change, staff in id order:
`due = owed + wage`; if `coin >= due`: pay, `owed = 0`, `days_late = 0`; else
`owed = due`, `days_late += 1`. No partial pay.

## 4. Supplies (`economy.json`)

`supplies_cap = supplies_cap_base (50) + 25 * fences_hoard tiles`. Start 30. Mining
credit is clamped to the cap (excess lost). One meal costs `meal_supplies` (1).

## 5. Lamp oil (`economy.json`, `rooms.json`)

- `oil_capacity = 50 * lamp_cistern tiles`. Start stock 100 (clamped to capacity).
- Every hour, in order:
  1. Inflow `= min(20/24 * cistern_tiles, capacity - stock)`, costing `oil_price` (1)
     coin per oil, rounded up; only as much as coin covers.
  2. `demand(room) = tiles * 0.5 / 24` (burn 0.5 oil per lit tile per day) for rooms
     with `needs_oil: true` (all 8).
  3. Sort rooms by `(dark_order asc, room id desc)`. Start all lit. While
     `stock < sum(demand of lit rooms)` and a lit room is not the Table, darken the
     first lit room in the list. If only the Table remains and stock still falls short,
     the Table goes dark too.
  4. `stock -= sum(demand of lit rooms)`, floor 0.
  - Rooms relight in reverse order the next hour the stock covers them (same rule).
- A dark room works at `dark_work_mult` (0.5): sleep and eating there take twice as long.
- Per-room `dark_order` override is a plain-data field on `PlacedRoom` (no UI in M4).

## 6. Needs (`staff.json.needs`; per Runner, 0-100, start 100)

| Need | Decay | Seek when | Recover |
|---|---|---|---|
| Food | 66 per day | Food < 40 | Walk to nearest Cellar Kitchen with a free seat, 10 s, spend 1 Supplies, Food = 100 |
| Rest | 100 per awake day | Rest < 30 | Nearest Bone Bunks with a free bed, +400 per day; no free bed: sleep in place at x0.5 |

- Seats/beds = `floor(tiles / 2)` (`rooms.json.<id>.tiles_per_slot` 2).
- Seeking releases the claimed job. Food before Rest. Asleep until Rest = 100.
- No Kitchen, no free seat reachable, or 0 Supplies: worker goes back to work, retries
  hourly; Food keeps falling.
- Work speed multiplier (product): Rest < 30 x0.8; Rest < 10 x0.5 (replaces 0.8);
  Food = 0 x0.5.

## 7. Loyalty and the informer rule (`staff.json.loyalty`)

Start 50, clamp 0-100. At each day change, after wages:
`dL = pay_term + care_term`.
- pay_term: paid +1; `days_late` 1 -> -2, 2 -> -4, 3+ -> -6.
- care_term: +1 if Food >= 40 and Rest >= 30; else -2 if Food < 40, and -1 if
  Rest < 30 (both can apply).
- Shown only when `L < 40` (icon over the Runner, staff panel row).
- **Informer:** at day change, if `L < 15` then `informer = true`. Sticky in M4; it has
  no effect yet (Suspicion is M6) and is not shown to the player except in the debug
  info line.

*Update 2026-12-16: failing to find a bed or a meal now costs extra Loyalty; see `gate-tuning.md` section F.*

## 8. Day-change order

1 wages, 2 Loyalty, 3 informer check, 4 candidate refresh (M3). Hourly: oil. Every tick:
needs decay and seeking.

## 9. HUD (`hud.json`)

Top bar: `Coin 4 812` · `Lamp oil 96 / 200` (red, plus `N dark`, when any room is dark) ·
`Supplies 30 / 100`. Power, Intel and Heat stubs removed (Suspicion returns in M6).
Dark rooms draw with a soot-black tint. Info panel for a Runner adds Food, Rest and
(when low) Loyalty.

## 10. Assumptions (Louis may change; all are data)

A1 Prices and sizes keep M2 values. A2 Training Room dropped. A3 Wallet stays
non-negative; the "below zero 3 days" lose rule waits. A4 Oil inflow 20/cistern tile/day
at 1 coin each; capacity 50/tile; start 100. A5 Burn 0.5/lit tile/day (§5.6). A6 Dark
order above; Table last. A7 dark_work_mult 0.5. A8 Supplies cap 50 + 25/Hoard tile;
start 30. A9 Need thresholds and rates in §6. A10 Seats/beds 1 per 2 tiles. A11 Informer
at L < 15, sticky, deterministic. A12 Owed wages accumulate; no partial pay. A13 Only
Runner is live. A14 No coin income in M4 (fences arrive M7): the session is a slow drain.
