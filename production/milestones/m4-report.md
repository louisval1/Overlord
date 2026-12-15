# Milestone 4 report: coin, lamp oil, supplies, wages, needs

Date: 2026-12-15 · Branch: `claude/project-thread-gehrur` · Godot 4.8 stable
Spec: `design/m4-economy-and-needs.md` · Stories: `production/milestones/m4-stories.md`

## What was built
- **Undercroft names in data**: 8 rooms (Guildmaster's Table, Bone Bunks, Cellar Kitchen,
  Lamp Cistern, Fence's Hoard, Cartographer's Crypt, Watchers' Nook, The Long Table) and 4
  roles plus the default role, all in JSON. Funds became Coin.
- **Cell fields as plain data**: `level`, `wet`, `support`, `hidden`, `fittings` on every
  cell, saved sparsely, round-trip tested. No rule reads them yet.
- **Coin and wages**: wages are paid at day change in id order; unpaid wages carry over.
- **Lamp oil**: Cisterns make oil (costs coin), rooms burn it by the hour. When oil runs
  short rooms go dark in the data-set order (Long Table first, Guildmaster's Table last)
  and relight in reverse. Dark kitchens and bunks work at half speed.
- **Supplies**: capped by Fence's Hoard tiles; meals cost 1 Supplies.
- **Needs**: Runners get hungry and tired, walk to the Cellar Kitchen / Bone Bunks (or
  sleep in place), and go back to work. Hungry/tired Runners work slower in the model.
- **Loyalty**: rises with pay and care, falls with late wages, hunger and tiredness;
  below 15 a Runner is flagged as an informer (sticky, debug line only).
- **UI**: top bar shows Coin, Lamp oil (red with "N dark"), Supplies; Runner panel shows
  Food, Rest, Loyalty; a red marker over low-Loyalty Runners; dark rooms tinted.

## How to launch
Open `project.godot` in Godot 4.8 and press F5.

## Tests performed
- Automated: **364 gdUnit4 tests, all passing** (cloud, headless; 0 errors, 0 orphans).
  Covers payroll carry-over, oil shutdown/relight order, needs decay, need seeking with
  20 Runners (0.06 ms per tick), Loyalty clamps and the informer rule, cell-field
  round-trip, HUD label updates.
- Run and observe: cloud software-renderer screenshots in
  `production/qa/evidence/m4-hud/` and `m4-needs/`.
- **Not tested**: the 30-minute real-window session, rooms flickering dark/lit near the
  oil boundary, frame rate, the Loyalty icon at all four rotations. A person has not run
  the manual checklist.

## Manual playtest (please try)
1. After about 3 days, can you read Coin, oil and Supplies from the top bar alone?
2. Remove the Cistern: do rooms go dark in the spec order, Table last?
3. Do hungry Runners reach the Kitchen and return without stalling digging?
4. Let coin fall below the wage bill: do Loyalty markers appear within 2 days?
5. Does any room flicker between dark and lit every hour?

## Known issues
- **There is no coin income yet** (supply runs arrive in M7), so a long session only
  drains coin. Expect the oil and wages to run out; this is the likeliest thing to feel
  wrong in a playtest.
- The work-speed penalty from Food/Rest is in the model but not yet applied to dig speed.
- Wage range differs between two design docs (4–10 vs 5–8); the spec picked values, all
  in `staff.json`.
- Placeholder capsules and slabs; room art waits for the Codex Undercroft plates.

## Next task
Judge whether building is fun on its own (the M3/M4 kill condition) in a real playtest,
then Milestone 4.5: Intruders and command.
