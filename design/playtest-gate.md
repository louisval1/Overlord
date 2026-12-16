# Playtest Gate: The Undercroft core concept

> **Current design lives in [the GDD](GDD.md).** If this file disagrees with the GDD, the GDD wins. This file keeps the detail and the history.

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

## 4. Retest 1 (after Louis's first playtest: verdict TUNE)
Fixed: rooms now explain themselves (click a room; hover Coin, Lamp oil, Supplies);
each Runner gets its own bed and seat; rooms are foundations that Runners build over
time; idle Runners tend the Cistern (oil) and sort the Hoard (Supplies, temporary);
a status icon floats over each Runner (placeholder letters; final art is AR-024).
Retest in about 15 minutes:
1. Place the Guildmaster's Table. Do you see it being built, and can you tell what it does by clicking it?
2. Build Bone Bunks, Cellar Kitchen, Lamp Cistern, Fence's Hoard. Do the crew build them one after another?
3. Leave 4 to 6 Runners alone for 5 minutes at 3x. Does anyone just stand around? What do the icons say?
4. Do Lamp oil and Supplies visibly rise, and do you know why (click the Cistern and Hoard)?
5. Place 3 Bone Bunks. Do sleepers use different beds?
6. Does Coin feel tight but recoverable?
Then answer KEEP, TUNE or CHANGE.

## 5. Retest 2 (zones and furniture, replaces the size-based rooms)
Rooms are now **zones**: paint a zone of any size (5 Coin per tile, Table 10), Runners
build the floor, then place furniture inside (palette opens when you click the zone; R
rotates). Only furniture adds capacity or function.
1. Place a Guildmaster's Table zone (3x3 or bigger), hire 3 Runners, watch them build it.
2. Place the map table, then a Bone Bunks zone (try 4x4) and place 3 bunks. Do sleepers use each bed?
3. Add a Cellar Kitchen with a hearth, a table and a bench. Do hungry Runners eat there?
4. Add a Lamp Cistern with an oil tank and a pump, a Fence's Hoard with a chest. Do oil and Supplies rise?
5. Is the palette clear about what each piece costs and what it does? Is the panel clear about what is missing?
6. Does digging feel worth it (rock and ore give Supplies that furniture costs)?
7. Keep or change?

## 6. Retest 3 checklist (lamps, zone breakdown, walls and doors)

1. Lamp oil is gone: no oil counter, no Cistern zone, no dark rooms. Place a candle stand, lamp rack or wall sconce in a zone: the zone panel shows "lit +N%". Nothing ever fails.
2. Click a zone: the panel lists every placed item with what it adds (for example "Bone Bunk x3: +3 beds") and the zone totals.
3. Press B (Wall), pick a tier with 1-4 (or [ and ]), drag along a floor edge. A ghost appears, Coin and Supplies are paid, a Runner builds it.
4. Press N (Door), pick a tier with 1-5, click a wall edge. Click a built door: mode buttons Auto / Open / Locked, who may pass, Remove. U sets the selected door to Auto.
5. Watch a Runner walk through an Auto door (it opens, then closes). Set a door to Locked and untick Runner: they route around or are stopped.
Known gaps: breach and intruder behaviour is M4.5; Sealed sets instantly for now (the 3 s crew seal job comes with M4.5); door art uses the existing models and tinted placeholders until AR-048 lands.

## 7. Retest 4 checklist (bunks, furniture menu, zone edit)

1. Place a Bone Bunks zone, then click it: its furniture menu opens at once with a card per item (picture, cost, what it does, for example "+2 beds" or "lit +5%"). One bunk now gives 2 beds, and the zone panel shows the total.
2. Press G (Resize) and drag a zone edge out, then in. Expanding charges only the new tiles. Shrinking refunds the cut tiles, but is refused where furniture stands ("Move or remove the furniture in the cut tiles first").
3. Select a zone and press Delete twice (or click Delete zone twice): the zone, its furniture and its build jobs go, with a refund (100% unbuilt, 50% built).
Known gaps: card pictures are renders of the models until Codex's icons (AR-052) land; resize handles are the zone's edge cells, not drawn handles.

## 8. Retest 5 checklist (M4.5 raid slice)

Play at https://louisval1.github.io/Overlord/ or run `res://src/main.tscn` in Godot.
1. Place a Guildmaster's Table zone and build it. Hire 2 Lookouts in the Staff panel.
2. Dig and place a Holding Cells zone. Click it: the furniture menu opens. Add a cell door and a cot.
3. Place a Fence's Hoard and put a chest in it.
4. Press B and wall the Hoard off from the entrance, then press N and put a normal door in the wall.
5. Press F5 to spawn a burglar. Watch it walk in and work on the door.
6. Box-select the 2 Lookouts (drag in Select mode, Z) and right-click the burglar.
7. Watch it go down, get bound and carried to the cot. Do the Lookouts go back to their jobs?
8. Select the Holding Cells zone to open the prisoner screen and pick Ransom or Release. Does Coin change?
9. Replace the door with a vault door, press F5 again, and watch the burglar give up.
10. Can you tell which door stopped the burglar, and why?
