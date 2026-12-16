> **Status note (2026-12-15):** Louis decided that any unit can be ordered manually at any time and returns to its previous job (autopilot) after the order. This replaces the pass's 'muster' model and any 'player never steers a unit' or after-action wording below. Combat is simple real-time rolls. Where this file and `design/design-bible.md` differ, the bible wins.

# The Undercroft: Live Defence Pass

> **Current design lives in [the GDD](../GDD.md).** If this file disagrees with the GDD, the GDD wins. This file keeps the detail and the history.

Audience: Louis. Author: creative director. Status: proposal. It edits no other file.
Direction from Louis: the game is fully live. Intruders walk the real map in real time. There is no after-action report and no abstract result strip. You see intruders in your lair, select your own guards, lookouts and crew, and order them to capture or kill.
Sources read: `dungeon-builder-pass.md` (2.4 to 2.6, section 3), `systems-and-loops.md` sections 3 and 4, `design/m3-staff-and-jobs.md`, `production/milestones/m3-report.md`, and the principles and exclusions in `design/game-brief.md` and `design/design-bible.md`.

The core of this pass in one sentence: **you build the trap, and when something walks into it, you can send in your people to close it.**

This changes one rule and keeps another. **Work stays automatic:** digging, building and resetting traps still run on job priorities, with no orders to individuals. **Defence becomes commandable:** when an intruder is on the map, you can pick up your defenders and point them at it. The dungeon is still the main weapon. Your people are the hand that finishes the job.

---

## 1. The command model

### 1.1 Who you can command

| Unit | Commandable? | Notes |
|---|---|---|
| Lookouts and Guards (defender roles) | Always | Their whole job is defence. When they have no orders they stand their post. |
| Delver doorwarden | Yes, but leashed | Holds its door. You can move it up to 6 cells, then it returns. |
| Crew (Diggers, Tinkers, Runners) | Only after you **Muster** them | Muster pulls a worker off the job board and turns them into a weak defender until you Stand Down. |
| Guardians (dogs, rats, eels, bats, the Restless) | No | They act on their own. You can only **Release the dogs** or **Call them back** with a room button. |
| Crew away on a supply run | No | They are off the map. |

Muster is the important trade-off. Every Digger you pull into a fight is a Digger not digging, which is the same trade the supply runs already teach.

### 1.2 Selection

- **Click** a unit to select it. The M3 Select tool and info panel already do this for one worker.
- **Box-select:** drag with the Select tool to pick every commandable unit inside the box. Workers who are not mustered are skipped, so a box never picks up your diggers by accident.
- **Double-click** a unit to select every unit of that role on screen.
- **Groups:** Ctrl+1 to Ctrl+5 saves the current selection as a group, and 1 to 5 recalls it. Press the number twice to jump the camera to the group. (This works because game speed already moved to F1 to F3 in M3. The brief still says "1/2/3 for game speed", and that line needs to change to match.)
- **Selection card:** the info panel shows a small portrait strip with each unit's name, health and stance. Click a portrait to narrow the selection to that one person.

### 1.3 Orders

Right-click is the "smart order". It does whatever makes sense for what is under the cursor. Every order also has a button and a hotkey.

| Order | Smart right-click on | What happens |
|---|---|---|
| Move | Empty floor | Walk there. Fight only if attacked. |
| Guard point | A cell, with G held | Stand there and engage anything that comes within 4 cells, then return. |
| Attack | An intruder (Kill stance) | Chase and fight to kill. |
| Capture | An intruder (Capture stance) | Chase, subdue and carry them to a free cell. |
| Hold | H | Stay on this cell. On a one-tile corridor this **blocks** it: intruders must beat the holder to pass. |
| Retreat | R | Run to the rally point by the safest known route, ignoring enemies. |
| Seal door | A door | Walk to it, close and bar it. A crew-only hidden door can be sealed from either side. |
| Stand down | Esc twice | Mustered crew go back to the job board. Defenders go back to their posts. |

Orders can be **queued** with Shift: for example "seal this door, then hold here".

### 1.4 Stances

A stance is set on the unit and stays until you change it. It decides what happens when a fight starts without an order.

| Stance | When they meet an intruder | Default for |
|---|---|---|
| **Capture** | Fight with cudgels and nets, aiming to take them alive | Lookouts, mustered crew |
| **Kill** | Fight to kill | Guards |
| **Hold** | Fight only if the intruder comes to them, and never chase | The doorwarden, anyone on a chokepoint |

The default is Capture. Captives are worth more than bodies (section 4), and that fits a thieves' guild.

### 1.5 Rally points

Every defence room (the Watchers' Nook, the Guard post or a barracks) has one rally flag that you can drag to any cell. Mustered crew and any unit ordered to Retreat go there. A second flag, the **bolt-hole**, marks where everyone runs on Evacuate. This is the Back Door pattern from the builder pass, now with a real use.

### 1.6 Pause and order

Space already pauses the sim clock, and the camera and UI keep working (M3, 4.8). **Every order in this section works while paused.** Queued orders show as dotted lines and run when you unpause. Optional settings let the game auto-pause on the first sight of each raid, on a trap firing, or on a captive escaping. This lets a slow, thoughtful player play the whole defence as a puzzle.

### 1.7 Keeping micro light

This must stay a dungeon builder. These rules stop it turning into a tactics game:

1. **No abilities.** A unit has no skill buttons and no cooldowns. Its kit (cudgel, net, crossbow) works by itself.
2. **Units are useful without orders.** Defenders on Guard posts fight on their own. Orders make them better. They are not needed to stop the dungeon falling.
3. **Fights are small and short.** Most fights are 1 to 4 people a side and finish in seconds.
4. **The layout does most of the damage.** We tune so that a good layout with zero orders beats a typical raid, and a bad layout with perfect orders struggles. If playtests show orders mattering more than layout, we lower defender combat numbers rather than raise traps.
5. **No formations, cover or facing.**

```mermaid
stateDiagram-v2
    [*] --> Working: crew on job board
    Working --> Mustered: Muster
    Mustered --> Ordered: you give an order
    Ordered --> Engaged: meets intruder
    Engaged --> Ordered: intruder down or fled
    Ordered --> Mustered: order done
    Mustered --> Working: Stand down
```

---

## 2. Live intruder behaviour

### 2.1 What they want

Every intruder has one **goal** and one **fallback**. They use the same pathfinder as your crew, and they only know the cells they have seen or been told about (builder pass, 2.6).

| Intruder | Goal | Fallback when the goal fails | Leaves when |
|---|---|---|---|
| Spy | A Secret room, or a named person to contact (a planted turncoat) | Map as many cells as possible | It has seen its goal, or after 3 minutes. The map it carries is the prize. |
| Rival burglar | Loot in the Vault or Hoard | Any loose loot on the way | It has a full sack, or it is spotted and outnumbered |
| Search party | Hidden doors and entrances | Tap walls at junctions | It has found one, or its time runs out |
| Raid | The Guildmaster's Table | Wreck rooms, seize crew | All raiders are down or fled, or the Table falls |
| Rescue party (new) | One of their own held in your cells | Free any captive | They free them, or they break |

### 2.2 How they move and react

- **Pathing:** each intruder takes the shortest route it knows. At an unknown junction it stops and shows a "?". At a hidden door it must search, which takes time and might fail.
- **Detection:** an intruder is **seen** when it stands in the sight of a Lookout, a Nook, a lit cell or bats, or when it trips a trap. You can always see seen intruders. An unseen intruder shows only as a fading **last-known marker**. Not knowing exactly where the spy went is meant to be tense.
- **Alarm:** the first sighting, a bell trap or startled bats raises the **alarm**. Under alarm, Guards leave their posts to engage, and crew who are set to "Muster on alarm" (a per-role toggle, not per person) muster themselves.
- **Traps:** these use the builder pass catalogue. Harm traps take away Grit (health). Delay traps slow. Capture traps (false floor, net, sleeping smoke) leave the intruder Downed or Netted and ready to be collected. An intruder that sees a trap fire marks the cell and avoids it if another route exists. This is why a trap corridor needs both a chokepoint and a reason to enter it.
- **Guardians:** dogs chase and pin. Rats slow and frighten. Bats reveal. The Restless push nerve down until the intruder takes the wrong branch or flees. A frightened intruder is easier to capture.
- **Nerve:** each intruder has a Nerve value. It drops when they get hurt, when an ally goes down, when the Restless scare them and when they are outnumbered. At low Nerve they **flee** toward their entrance, or **surrender** if they are cornered.

### 2.3 The live timeline of a raid

```mermaid
flowchart TD
    A[Lookout on the surface spots the Watch muster] --> B[Warning window W seconds: alert ping, optional auto-pause]
    B --> C[You place units: hold the chokepoint, seal doors, muster crew, move the rally flag]
    C --> D[Raiders enter at the weakest known entrance]
    D --> E[Trap corridor: some hurt, some netted, Nerve falls]
    E --> F[First contact at your held chokepoint]
    F --> G{Raid breaks?}
    G -->|Yes| H[Survivors flee or surrender]
    G -->|No| I[Raiders push on: retreat, collapse a tunnel, evacuate]
    I --> F
    H --> J[Clean-up, still live: carry captives to cells, dispose of bodies, reset traps]
    J --> K[Back to building, with captives to decide on]
```

The warning formula from systems 3.5 stays: `W = 30 + 15 * nook_tier + 10 * lookouts_awake`. Raid force `F0` now turns into real bodies: `raiders = ceil(F0 / 20)`, with each raider's Grit and Fight scaled by `raid_count`. Trap damage numbers from 3.5 become damage to the raider who triggers the trap.

---

## 3. Capture versus kill

### 3.1 Health states

Every person, yours or theirs, has the same ladder: **Healthy → Hurt → Downed → (Captured, Dead or Recovered)**. A Downed person is out of the fight. After 60 seconds they either recover on their own (if no one tends them) or, if they were taken down by lethal damage, they bleed out. This gives you a short, readable window to act. Your own Downed crew can be carried to the Bunks and become Injured (systems 6.5).

### 3.2 Fight resolution (simple, live)

When two hostile units are next to each other, each one rolls once per second:

`hit_chance = clamp(50 + (my_fight - their_fight) / 2, 10, 90)` percent
`damage = weapon_damage` (cudgel 2, net 0 but Netted on hit, crossbow 3, sword 4)

Grit runs from 6 to 14, so a typical fight lasts 3 to 8 seconds. Each side's Fight score comes from skill, plus a bonus when the intruder is Hurt or frightened.

### 3.3 Who can capture

To capture, you need all three of these:
1. **A way to subdue alive:** a unit in Capture stance (its blows bring the target to Downed, never to Dead), or a capture trap.
2. **Hands to bind and carry:** one unit spends 3 seconds binding, then carries the captive at half speed. Two carriers move at full speed.
3. **Somewhere to put them:** a free cell in a **Holding room**. If no cell is free, the captive is tied up where they fell. Each hour they have a 10 percent chance to slip free, and the alert reads "No room in the cells".

Capture chance on a Downed target: Capture stance 90 percent alive, Kill stance 15 percent alive (some survive anyway), and capture traps 100 percent. A surrendering intruder is always taken alive if you have hands to take them.

### 3.4 What killing costs and gains

| | Kill | Capture |
|---|---|---|
| Speed | Faster: higher damage and no carrying | Slower: binding, carrying, holding |
| Suspicion | A dead Watchman: district +8, global +3. Dead spies and burglars: +2 | Missing Watchman: +2 per day while held |
| Body | A body is a **disposal job** (Ossuary niche or flood trench). An undisposed body found by the next search party: +10 | A captive needs food and one guard on duty |
| Loot | Drops their gear and any sack they carried | Same drop, plus whatever you get from them later |
| Factions | The victim's faction reputation drops (Watch -5, a rival guild -8) | Small drop, which turns into a gain if you ransom or release them |
| Your people | Idealist and Loyal-to-a-fault crew lose 2 Loyalty per killing they see | No cost |
| Future | Raid `raid_count` grows faster: the Watch comes back angrier | Raises the chance of a rescue party |

Tone note: the bible asks for no gore. Killing shows a fall and a dark shroud, never blood. "Kill" is a word on a button, not a spectacle.

---

## 4. What captives lead to

Captives sit in a Holding room. Click a cell to see who is in it and choose what happens to them. Only one choice applies per captive. Interrogation can come first and can then be followed by any other choice.

| Choice | Needs | Payoff | Risk |
|---|---|---|---|
| **Interrogate** (systems 4.6) | Fixer, 1 day | Faction secrets, a hidden entrance the Watch knows, the name of a planted spy in your crew, the route the next raid will take | Squeeze costs Loyalty with Idealists, and Beggars reputation drops |
| **Ransom** | The captive's faction is not at war with you | Coin, and their reputation is restored a little | They now know where your entrance is: Suspicion +4 |
| **Turn into a double agent** (4.5) | Spies only, Fixer | You feed false plans to their old boss | If their boss catches them, you lose the asset and get a raid tip |
| **Recruit** | Burglars and low-Loyalty Watchmen | A skilled new crew member | Starts at Loyalty 30, and the plant check (4.4) still applies |
| **Trade to a rival faction** | A faction that wants them | Reputation with the buyer, coin or a blueprint | Reputation drop with the captive's faction, and a grudge event |
| **Execute** | None | Ends the problem, and the guild gains a little fear (Gossip trait silenced for a week) | Suspicion +6, the faction is furious, Idealists -5 Loyalty |
| **Release as goodwill** | None | Their faction +6. Watchmen released unharmed lower district Suspicion by 4 | They know the route in: that entrance becomes Compromised |

**Holding over time:** each day a captive is held, a rescue party becomes more likely (`P_rescue = 5 + 3 * days_held` percent per day, with a cap of 40). This means captives are a clock, and you always have a reason to decide.

---

## 5. Replacing the after-action report

There is no report screen. Everything you need to learn is shown live, on the map, while it happens.

| Tool | What it does |
|---|---|
| **Event feed** | A short scrolling list in the corner: "Watchman netted at the Gauntlet", "Burglar reached the Vault door", "Tam is Downed". Click a line and the camera jumps there. |
| **Alert pings** | An amber ring pulses on the map at the spot. Red means "act now" (Table threatened, captive escaping). |
| **Jump to alert** | Press Tab to cycle the camera through active alerts. |
| **Intruder trails** (optional overlay) | Each intruder leaves a fading line showing its last 90 seconds of movement. Toggle it with T. You can pause and look at where the spy went. It is a view of what is happening now, not a summary. |
| **Heat marks** (optional overlay) | Cells where traps fired or fights happened glow for a few minutes. You can read your weak spots straight off the map. |
| **Room and trap tooltips** | Hover a trap to see "fired 3 times today, 2 intruders downed". The numbers live on the object, not in a report. |

The builder pass needs these edits: in 2.6, remove the "after-action map" bullet and the "only through buttons" bullet. In section 3, the session loop becomes "a test arrives, you defend it live, you rebuild". In the loop diagram, "After-action" becomes "Clean-up: captives, bodies, salvage". In the minute 26 to 30 step of the ramp, the lesson "Table only 9 steps from the door" moves to a live tooltip on the raid's trail.

---

## 6. Suspicion, the Watch, spies and turncoats

### 6.1 The response ladder, now live

| Rung | Before | Now |
|---|---|---|
| 0 to 3 | Numbers only | Unchanged. Patrols, checkpoints and informants happen in the city, off the map. |
| 4 Search party | A dice roll per entrance (3.4) | 2 to 4 Watchmen actually walk in through the entrance being tested. `P_found` becomes their chance to find each hidden door they search. You can let them leave empty-handed (best), capture them (they go missing, +2 per day) or kill them (+8 and a fast climb toward rung 5). |
| 5 Full raid | Race along a strip | A live raid as in 2.3. Repelled still gives district -15. |

The key new tension: **a search party is the one intruder you most want to leave peacefully.** Capturing them is tempting but feeds the next rung. That choice only exists because Louis made defence commandable.

### 6.2 Spies and turncoats

- **Spies arrive disguised** as visitors (fences, recruits). They look like any visitor until they are **unmasked**, which happens when a Lookout sees them leave the visitor route, when the Nook peephole check matches them, or when bats mark them. Until then you can order **Detain** on any visitor, but detaining an innocent costs reputation with their faction and Suspicion +3. Guessing has a price.
- **Turncoats are your own crew.** When the mole hunt (4.7) finds one, you can order them seized like an intruder. During a raid, a turncoat with Loyalty under 20 may act live: unbar a sealed door or run for an entrance. An alert pings, and you can order a chase.
- **Visible raiders** are the opposite of spies: loud, obvious and dangerous. Spies test your eyes. Raiders test your walls and your people.

---

## 7. Impact on M3 and the roadmap

M3 is built (302 tests passing, real-window playtest still pending). Nothing in it needs to be thrown away, and a few things from this pass are cheap to add while the code is fresh.

### 7.1 What M3 has or must leave room for

| Need | M3 today | What to add |
|---|---|---|
| Click selection | Yes, one worker | Box-select, group hotkeys, and a selection list in the data |
| Unit state | `idle`, `walking`, `working` | Add `mustered`, `ordered`, `engaged`, `downed`, `carrying`. Keep it plain data, so M8 saving needs no rewrite. |
| Orders | None (by design, A9) | A separate **order queue** per unit that takes priority over the job board. The job board itself stays unchanged. |
| Navigation | AStarGrid2D, 4-way, shared tiles | Door states, known-cell sets, per-agent costs (already asked for by the builder pass), repath to a **moving** target every 5 ticks, and a "held cell blocks hostiles" rule |
| Pause | Ticks stop, UI works | Orders accepted while paused (already allowed by the design) |
| Speed keys | F1 to F3 | Keep them there, so 1 to 5 are free for groups |

### 7.2 Roadmap changes

- **New milestone, "M4.5: Intruders and command",** placed after M4 (economy) and before research. It contains: one intruder type (the burglar), live sighting, select and order, stances, the fight roll, Downed and captured states, one Holding room, the event feed and alert pings. It is done when "a burglar walks your layout, you see it, box-select two Lookouts, and they net it and carry it to a cell".
- **Earlier:** doors and two traps (bell, net) move from M6 into M4.5, because capture is meaningless without them.
- **M6 shrinks** to the other intruder types, the Watch ladder rungs 4 and 5, spies and disguise, and the captive choices.
- **Risk:** this adds roughly one milestone. The M3 kill condition (is building fun on its own?) still comes first and must not wait for combat.

### 7.3 Exact edits to principle documents (for approval, not made here)

**`design/game-brief.md`, Out of scope.** Replace:
> direct possession or control of a single unit, tactical combat micro

with:
> possessing or steering a single unit directly (first-person or WASD control), tactical combat micro beyond select-and-order (no abilities, formations, cover or facing). Work stays automatic; defenders can be selected and ordered.

Also in the brief: Controls changes "1/2/3 for game speed" to "F1/F2/F3 for game speed, 1 to 5 for unit groups, right-click to order". Features adds "[ ] Live intruders and defender orders (M4.5)".

**`design/design-bible.md`, Pillar 2.** Replace:
> **Plan, then watch** — the player designs; staff carry it out on their own.

with:
> **Plan, then defend** — the player designs and staff run the base on their own; when intruders come, the player can step in and command defenders, but a good layout should win without them.

**Bible §8, last bullet.** Replace "Combat is simple and automatic: no unit control." with "Combat is simple and live: defenders fight on their own, and the player can select them and order move, hold, capture or attack." Update the §8 trade-off to read "commandable security (chosen) vs. tactical combat".
**Bible §13.** Replace "possessing or directly controlling a unit; tactical combat" with "possessing or steering a unit; tactical combat beyond select-and-order".
**Bible §5 trade-off and A9:** add "for work. Defence uses orders (see §8)."
**`m3-staff-and-jobs.md` §2:** add a note that "no unit selection" applies to work only, and that M4.5 adds orders for defence.

---

## 8. Two decisions for Louis

**Decision 1: How deep is combat?**
- **Auto-resolve on contact:** when units meet, one roll decides the result straight away. It is the cheapest option, but fights become invisible blips, and that undercuts "watch it live".
- **Simple real-time rolls** (Recommended): the once-per-second hit roll from 3.2, with Grit, Nerve and Downed states. Fights last a few seconds and can be read, and the player can still react (send a second Lookout, pull back). It costs about 3 to 4 stories in M4.5.
- **Full tactical:** abilities, cover and ranged lines of fire. It is a second game to design and balance, and it would pull attention away from the dungeon.

I recommend simple real-time rolls. It is the smallest version that makes capture-versus-kill a choice you watch happen. XCOM-style depth would break the "layout wins" rule in 1.7.

**Decision 2: Which units can be commanded?**
- **Defenders, plus crew only when mustered** (Recommended): Lookouts and Guards always, Diggers and Tinkers only after Muster. Work stays automatic, and pulling a digger into a fight is a visible cost.
- **Anyone, any time:** every named person can be ordered. It is maximum freedom, but players will micro-manage digging, and the job board and A9 become meaningless.
- **Defenders only:** crew can never fight. It is the cleanest option, but small early lairs with no Guards would have no defence besides traps.

I recommend defenders plus mustered crew. It honours your direction (select your own people and send them) while keeping the builder at the centre.

**We'll know this was right if** a playtester, after their first raid, says both "my net corridor caught two of them" and "I sent Tam and Brisk to drag the last one into the cells", and then goes straight back to rebuilding the corridor, not to the combat.
