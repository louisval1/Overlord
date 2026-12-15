# Playtest Gate: The Undercroft core concept

Status: OPEN, waiting on Louis. Gate = M0-M4 + room art + the 3 additions below.
Judges the brief's kill condition: is digging, building and running the lair fun on
its own, before any threat arrives?

## 1. Additions before the test (all data-driven, about 1.5 days total)
1. **Temporary coin income** (half a day). `economy.json`: `stub_coin_per_dug_cell`
   (salvage paid when a Runner finishes a cell) and `stub_coin_per_hour` (guild tithe).
   Hourly, not daily: one day is 10 min at 1x, so a session sees only about 2 days.
   Marked TEMPORARY; removed when M7 supply runs land. One unit test.
2. **Apply the Food/Rest work-speed penalty to digging** (half a day). It is in the
   model but not applied, so neglecting needs has no visible cost.
3. **Web build smoke** (half a day). Export Web, load in a browser, run 5 minutes,
   keep a screenshot in `production/qa/evidence/gate/`. Louis gets one link.

Not needed: intruders, research, save/load, tutorial, new art.

## 2. Louis's playtest (20 min, 1x then 3x, take notes)
1. Start fresh. Without help, can you tell what to do in the first 2 minutes?
2. Hire 4 Runners, drag a dig area. Is watching them dig satisfying, or a wait?
3. Build Bunks, Kitchen, Cistern and Hoard. Is choosing where and how big a real
   decision, or busywork?
4. Hire to 10-12 and dig a long route. Can you read who is doing what, and why?
5. Watch the top bar for 5 min at 3x. Do Coin, Lamp oil and Supplies make sense
   without this page?
6. Remove the Cistern. Do the dark rooms and their effect read clearly?
7. Let coin run low. Does it feel tight but recoverable, or hopeless / no pressure?
8. Stop. Did you want to keep playing? What did you want to do next?

**Decide:**
- Is building fun on its own? (Steps 2, 3, 8) No = rethink construction first.
- Is the dig/room/crew/oil loop readable? (1, 4, 5, 6) No = UI/feedback fixes.
- Is the economy pressured but fair? (7) No = retune numbers (data only).

Answer: **KEEP** (go to M4.5), **TUNE** (data/UI fixes, retest), or **CHANGE**
(rework construction; re-plan the roadmap).

## 3. Frozen until Louis signs off
- M4.5 intruders and command (doors, traps, Holding Cells, orders, stances)
- M5 research; M6 visitors, Suspicion, raids; M7 supply runs; M8; M9
- New art requests beyond the room art; new depth in `design/theme-undercroft/`

Allowed during the freeze: the 3 additions, bugs found in the playtest, data tuning.
