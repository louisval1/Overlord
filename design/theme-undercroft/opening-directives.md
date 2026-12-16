# Opening Directives: the first ten

> **Current design lives in [the GDD](../GDD.md).** If this file disagrees with the GDD, the GDD wins. This file keeps the detail and the history.

Status: DRAFT for Louis; pacing set 2026-12-16 so the first burglar test lands near minute 25. Not approved by narrative-director. Canon: `lore-bible.md` 3.4, 6.3, 10; `game-brief.md` First minute.

Osric Vale, "Old Candle", speaks as a remembered saying, never as a modern tutorial. Briefing lines are under 25 words.
Only features that exist now are taught: digging, zones, furniture, hiring, doors and walls, net trap, burglar,
Holding Cells, command bar. No wages, research or supply runs.

## Overview table

| Id | Teaches | Approx. minute |
|---|---|---|
| D01 | Digging (new system) | 0 |
| D02 | Zones and furniture: Bone Bunks and a bunk (new system) | 4 |
| D03 | Kitchen zone and hearth (reuse of D02) | 8 |
| D04 | Hoard zone and chest (reuse of D02) | 11 |
| D05 | Hiring at the Table: Runners and a Lookout (new system) | 14 |
| D06 | Doors and walls (new system) | 17 |
| D07 | Net trap (new system) | 21 |
| D08 | First burglar (safe test) | 25 |
| D09 | Command bar: select, move, guard, patrol (new system) | 33 |
| D10 | Holding Cells and capture (new system) | 42 |

Early on, a new system arrives about every 4 to 5 minutes (digging, zones, hiring, doors, net), then slows to about 8 to 10 minutes for the command bar and cells. D03 and D04 only reuse the zone and furniture pattern from D02.
Each directive waits for the previous one to complete; times are targets, never timers.

---

## D01. The Silt
- **Trigger:** game start, three Runners at the Table, sealed crypt.
- **Briefing:** "A candle is only lit by clearing away what hides it. Dig, and mind the silt."
- **Player does:** drags a dig area through the silt; Runners dig and break into the old guild cache.
- **Completion:** "Coin and a hidden door. The Under remembers its own."
- **Teaches:** dig areas; the cache gives the first coin and a hidden-door blueprint.

## D02. A Bed Is a Promise
- **Trigger:** D01 complete.
- **Briefing:** "Nobody goes hungry, nobody sleeps on stone. Give the crew a bed and they give you a day."
- **Player does:** paints a Bone Bunks zone on dug floor, then places a bunk from the furniture palette.
- **Completion:** "Slept in a dead man's bed again. Warmer than the last, mind."
- **Teaches:** zones give nothing alone; furniture inside a zone does the work; Runners build both.

## D03. The Hearth
- **Trigger:** first bunk built.
- **Briefing:** "A cold crew is a quiet crew, and a quiet crew is leaving. Light the hearth."
- **Player does:** paints a Kitchen zone and places a hearth.
- **Completion:** "Bread smells better down here. The damp makes it a kindness."
- **Teaches:** Kitchen zone; required furniture (hearth); the panel reason when a piece is missing.

## D04. The Chest
- **Trigger:** kitchen hearth built.
- **Briefing:** "Burn what you carry, not what you keep. A chest holds what is worth keeping."
- **Player does:** paints a Hoard zone and places a chest.
- **Completion:** "Coin in a chest is a promise, and promises want watching."
- **Teaches:** Hoard zone; the chest raises Supplies cap and adds a sorting station.

## D05. A Hand at the Table
- **Trigger:** chest built.
- **Briefing:** "Wicks learn quickest at the Table. Take on a Runner, and one who watches the dark."
- **Player does:** opens the Guildmaster's Table and hires one Runner and one Lookout.
- **Completion:** "A Lookout sees the Blue coming. That is worth a bed and a bowl."
- **Teaches:** hiring at the Table; the roles of Runners (build and carry) and Lookouts (sight).
- **Open:** do Lookouts cost a fee now? Wording avoids wages.

## D06. One Door, One Mouth
- **Trigger:** two hires on the roster.
- **Briefing:** "One door, one mouth. A wall keeps secrets cheaply, and a door keeps them cleanly."
- **Player does:** places a wall and one normal door across the corridor between the crypt and the entrance.
- **Completion:** "Shut is a kind of quiet. Mind who holds the key."
- **Teaches:** wall and door placement; Auto, Open, Locked and Sealed modes; the weakest-link tooltip.

## D07. The Net
- **Trigger:** door built.
- **Briefing:** "Take from the full, not the hungry. Hang a net where the greedy walk."
- **Player does:** places a net trap on a built corridor cell behind the door.
- **Completion:** "A good net holds a man and wrongs no one. Reset it when it springs."
- **Teaches:** traps go on corridor cells; crew are never harmed; a Runner resets a sprung net.

## D08. The Greedy Hand
- **Trigger:** net built and armed; a lone burglar arrives at least 3 minutes after that, never on a fixed clock.
- **Briefing:** "A thief comes down the stair. Let your layout do the talking. Watch, and learn what he does."
- **Player does:** watches the burglar walk the real map into the net; may pause and look.
- **Completion:** "No blood without need. The net did the work. Fetch him gently."
- **Teaches:** intruders walk your layout; the amber ping and event feed; the net holds him; the player learns by seeing.
- **Safe test:** one unarmed burglar, no weapons; the net is on his only route; the arrival is held until the net is armed
  and a Runner is free to reset it; the Table is never at risk; if he slips the net, he flees empty-handed and no one is hurt.

## D09. Say the Word
- **Trigger:** burglar netted (or D08 timeout).
- **Briefing:** "A crew follows an order and then goes back to its work. Pick one, point, and say it once."
- **Player does:** selects a unit, right-click moves it, sets a guard post by the door, queues a patrol.
- **Completion:** "Good. A guild is a household. A household minds its own door."
- **Teaches:** command bar: select, move, guard, patrol; orders override a job, then the unit returns to it.

## D10. Light the Way Home
- **Trigger:** burglar downed or netted and no cell free.
- **Briefing:** "Never leave a Candle behind, nor a stranger bleeding. Give him a cell and a kinder choice."
- **Player does:** paints a Holding Cells zone, places a cell door, then decides his fate.
- **Completion:** "He lives, the guild is fed, and the dark learns your name."
- **Teaches:** Holding Cells; capture stance versus kill stance; one decision per captive (ransom, recruit, release).

---

## Notes for Louis and narrative-director
- **Pacing (decided by Louis 2026-12-16):** the first test lands near minute 25, as the brief says, using one unarmed burglar rather than a two-man Watch probe. The cost is a faster early ramp than the one-new-system-per-10-minutes rule, so playtest for overload and slow D06 and D07 if it is too much.
- **Patrol:** `m45-intruders-and-command.md` section 7 lists Move, Attack, Capture, Seal and Guard but not Patrol.
  D09 assumes a Patrol exists as the brief and request say; verify before shipping the line.
- **Hiring:** the Table must be built (required map_table) and D05 assumes it is placed from the start.
- **Holding Cells** is a new zone type; D10 requires the cell door. The captive choice is a story-level moral beat.
- **Lines to review:** D02 repeats the "dead man's bed" sample from the lore bible section 10.2 (not original).
- Sayings use Candle's Law: D04 Law 7, D06 Law 5, D07 Law 2, D08 Law 6, D10 Law 1.
- "Blue" (Watch) appears only in D05. All other slang is the plain word.
