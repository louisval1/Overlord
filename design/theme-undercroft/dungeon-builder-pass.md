> **Status note (2026-12-15):** Louis decided that any unit can be ordered manually at any time and returns to its previous job (autopilot) after the order. This replaces the pass's 'muster' model and any 'player never steers a unit' or after-action wording below. Combat is simple real-time rolls. Where this file and `design/design-bible.md` differ, the bible wins.

# The Undercroft: Dungeon-Builder Pass

> **Current design lives in [the GDD](../GDD.md).** If this file disagrees with the GDD, the GDD wins. This file keeps the detail and the history.

Audience: Louis. Author: creative director. Status: proposal. It edits no other file.
Prompt: "Let us not forget that the primary game is a dungeon builder."
Sources read: `systems-and-loops.md` sections 1, 3, 7, 13 and 15; the headings of `lore-bible.md` plus its sections 1.3, 1.4, 2 and 8; `design/game-brief.md`.

The core of this pass in one sentence: **the dungeon is the toy. Everything else either feeds it or tests it.**

---

## 1. Honest audit: where the docs drift

The game brief sets the original intent: dig, build rooms, designate space, handle security, and run *abstract* world operations. Its one design question is "is designing and running the base satisfying on its own?" The Undercroft draft has strong building ideas, but they sit in a supporting role.

| Where | What it says | Why it pulls away from building |
|---|---|---|
| 1.3 Session loop | One session is one **heist cycle**. Building is a single step: "spend coin on rooms". | The hour-long loop is about the heist, and the dungeon is just where the money gets spent. |
| 1.4 Campaign loop | Progress means taking districts through heists and ends with the Crown Ledger heist. | The dungeon never "grows up" as the campaign's spine. |
| 1.5 Loop table | The base hands up "a stable base", which feeds heists. | The arrows run the wrong way: the base serves the heists. |
| Page weight | Heists, loyalty, economy, staff depth, visitors and factions (sections 2, 4, 5, 6, 9, 10) take about 700 of roughly 1,200 lines. Base-building (section 7) takes about 100. | Where design effort goes, production effort follows. |
| 7.6 Adjacency | Half the bonuses boost heist odds, fence prices or crew travel. | Clever layouts get paid in heist currency, not dungeon power. |
| 7.7 Room tiers | The Table and Long Table upgrade into "more heists at once". | Upgrades make you a better heister, not a better builder. |
| Room roster | 8 rooms, and only the Watchers' Nook defends. Traps are 5 fittings. There are no false rooms, vaults, kennels or maze pieces. | The builder's toolbox is thin. |
| 3.5 Raids | "The layout is the weapon", which is the right idea, but the raid plays out on a separate strip instead of in the tunnels. There is one intruder type, and it takes the shortest path. | The player never *watches* the dungeon work, which is the core payoff of the genre. |
| 13.1 Ramp | You dig at minute 0. Hunger, wages, oil, fences, heists, Suspicion, loyalty, recruits and research all arrive before the first trap or raid at minute 60. Flooding, collapse and tiers arrive in "Session 4 and on". | The building toys come last, and people-management fills the first hour. |
| 13.2 MVP | M6 gets "one trap type". The entrance tile stays inert in M2. | The minimum game is a heist game with a base attached. |
| 14.2 Win | The final goal is a five-stage heist. Only one stage involves digging. | The finale does not use the dungeon. |
| 15.5 Decisions | The open questions are about heist crews, districts and palette. None is about the dungeon. | The dungeon never got questioned, so it never got designed deeply. |

**What is already good, and is kept:** hidden entrances and Secrecy (7.1), the sight rule for visitors (7.2), the tunnel puzzles (7.3), flooding and collapse (7.4), the search party test (3.4), the raid force maths (3.5), and the four-layer history of the catacombs (lore 1.4). That lore history is the best dungeon gift in the whole package, and no system uses it yet.

---

## 2. The rebalanced design

### 2.1 The rule

- **Build** is the main verb. Most of the player's attention sits on the map.
- **Feeders** bring the means to build: supply runs (the old heists), digging finds and research.
- **Tests** check the build: visitors, spies, search parties, raids and rival burglars all walk *through your layout*.
- The player never steers a unit. They design, then watch.

### 2.2 Heists become supply runs

A supply run is a card, not a minigame. You pick a target, pick how many crew to send (named crew is fine), and read one risk number. The crew leave the map for a few minutes and come back with goods or bad news.

| A run brings back | Used for |
|---|---|
| Coin | Wages and build costs |
| Materials: timber, cut stone, iron, lamp oil, reagents | Doors, traps, shoring, room upgrades |
| **Blueprints** | New traps, doors, guardians and room types. This is the main reason to run. |
| Recruits | Diggers, Tinkers and Lookouts |
| Intel | A forecast of the next test: who is coming, and which entrance they know |

The trade-off is plain: **crew who are out are not digging.** Section 2.2's ten targets survive as material sources. For example, the silk barge gives coin and the Delver quarry gives stone and a door blueprint. The deep heist rules (5 slots, 3 approaches, the risk formula) move to "later, only if playtests ask for them".

### 2.3 The layout as a puzzle

| Tool | What it does | The puzzle it creates |
|---|---|---|
| Corridors | A one-tile corridor is a chokepoint. Wider ones are faster for your crew. | Speed for your people against safety from intruders. |
| Chokepoints | Every intruder squeezes through. This is the best place for traps. | Too few and you are open. Too many and your crew crawl. |
| Hidden doors | Intruders cannot see them until they find them, and better tiers are harder to find. | Hide the core behind a door, but every door slows your own crew too. |
| False rooms | They look like a Hoard or Table to anyone who sees them. | Spies report the fake, so the next raid aims at it. |
| Trap rooms | A short corridor or small room packed with fittings. | Which traps to chain, and in what order. |
| Mazes | Loops, dead ends and turning walls. | Search parties lose time, but your crew also need a clear route. |
| Flooding | Wet cells near water, plus sluices. | A moat that also threatens your own rooms. |
| Collapse | Wide spans risk a cave-in. A pull-pin collapse is a one-shot that cuts a route. | Big halls against safety, and a last-ditch button. |
| Vaults | A secure room that holds loot, with a vault door. | Rival burglars and raids aim here, so it is the bait and the prize. |
| Secret passages | A crew-only back route that intruders do not know about. | Escape routes and fast reset paths for your trappers. |
| Multi-level depth | Deeper layers are safer, slower to dig and farther from your entrances. | Shallow means fast and exposed. Deep means safe and remote. |

### 2.4 Trap catalogue (12)

These are grounded in the lore: pulleys, locks, water, stone and alchemy. There are no spells and no machines. Each trap has a **job** so the player can read it: Harm, Delay, Alarm, Reroute or Capture.

| # | Trap | Job | Note |
|---|---|---|---|
| 1 | Tripwire and bell | Alarm | Cheap. Adds warning time. Your first trap. |
| 2 | Spiked pit | Harm | Resets in a day. |
| 3 | Dart wall | Harm | Needs reagents to reload. |
| 4 | Deadfall stone | Harm | A heavy block on a rope. Delver-built. |
| 5 | Caltrop floor | Delay | Slows everyone, crew included, unless your crew know the safe line. |
| 6 | Drop gate | Delay | An iron grate falls and splits an intruder group. |
| 7 | Turning wall | Reroute | A pivoting niche that changes which way a junction leads. This is the heart of mazes. |
| 8 | False floor | Capture or Reroute | Drops the intruder to the level below, into a holding cell. |
| 9 | Net and cage | Capture | Takes them alive, so you can question them (ties to 4.6). |
| 10 | Flood sluice | Delay and Harm | Floods a wet stretch. One use, 3-day reset. |
| 11 | Sleeping smoke | Capture | Needs Alchemy. Non-lethal, which fits a thieves' guild. |
| 12 | Pull-pin collapse | Reroute | Brings the ceiling down. Permanent until it is dug out again. |

### 2.5 Guardian catalogue (6)

The lore allows rats, eels, bats, dogs and the dead. Ghosts can frighten and mislead, but they cannot harm. Guardians live in a room or fitting and act on their own.

| Guardian | Home | Behaviour | Best against |
|---|---|---|---|
| Cellar mastiffs | Kennel room | Pick up a scent and chase within their range. They will not cross water. | Spies, burglars |
| Rat nest | Nest fitting | A swarm that slows and frightens. It eats Supplies if it is not fed. | Search parties |
| Canal eels | Flooded trench | Hurt and slow anyone who wades. They turn flooding into a defence. | Raids |
| Belfry bats | Roost in a high chamber | Startle when someone passes, which raises the alarm and marks the intruder on the map. | Spies |
| The Restless | An ossuary niche, bound by an accord with the Drowned Court | Misleads intruders down the wrong branch or scares them into fleeing. Never harms. | Search parties, spies |
| Delver doorwarden | A staffed post at a door | A hired stonemason who holds a door and bars it. This is the only human guardian. | Raids |

### 2.6 How intruders path, and how you watch it work

Every intruder uses the **same pathfinder as your crew**, with two extra rules. First, they only know the cells they have seen or been told about. Second, each type wants a different thing.

| Intruder | Goal | How it moves | What it tests |
|---|---|---|---|
| Visitor (a fence or recruit) | Their destination room | Shortest known route. Sees 3 cells (7.2). | Whether your public route stays secret |
| Spy | Any Secret room | Prefers dark, unguarded cells. False rooms fool it. Leaves to report. | Misdirection |
| Search party | Hidden entrances and doors | Explores unknown junctions and taps the walls, with a chance to find each hidden door. | Concealment and mazes |
| Rival burglar | The vault | Uses intel to head for the loot. | Vault design |
| Raid | The Guildmaster's Table | Shortest path through what it knows. It must search at hidden doors. Uses the 3.5 force maths. | Defence in depth |

**Readable simulation (no unit control):**

- A **path forecast overlay** draws, while you build, the route each intruder type would take right now. This makes the puzzle solvable before the test arrives.
- Intruders show simple marks: "?" at a junction, "!" when they spot something, a lantern colour per type.
- Time slows briefly when a trap fires. A short event ticker shows the force numbers.
- An **after-action map** shows each intruder's trail, where they lost force, and what they saw.
- The player acts only through buttons: seal, collapse, open the sluice, release the dogs, evacuate.

The raid strip in 3.5 keeps its maths, but the action plays out on the map itself.

### 2.7 Adjacency and design patterns

Adjacency bonuses should mostly pay out in dungeon power:

- A Watchers' Nook that overlooks a corridor reveals intruders there and adds warning time.
- A Tinker's workshop near a trap corridor resets traps faster.
- A Lamp Cistern within range runs door mechanisms for free (the lore already says this).
- A kennel beside an entrance gives the dogs a head start.
- The Restless need ossuary cells next to them.

**Named patterns.** When the game recognises a pattern you built, it names it and grants a small bonus. This teaches without a tutorial:

- **The Gauntlet:** a chokepoint, then three or more traps, with a Nook overlooking them.
- **The Onion:** a public ring, a private ring and a vault ring, each behind a door.
- **The Decoy Vault:** a false Hoard near the entrance, guarded by traps.
- **The Drowned Moat:** wet cells, a sluice and eels around the core.
- **The Labyrinth:** turning walls and dead ends on the search party's path.
- **The Back Door:** a secret passage from the Table to a second exit, which makes evacuation work.

### 2.8 How the dungeon grows: four layers under six districts

The lore's four historical layers become **depth tiers**. Districts stay as the horizontal map: which part of the city sits above you sets your entrances and how hard the Watch looks.

| Layer (from the top) | Rock | Finds | Hazard | Unlocks |
|---|---|---|---|---|
| 1 The Drains | Brick and silt: fast to dig, wet | Lost goods, sewer grates (new entrances) | Flooding, being near the Watch | Basic rooms and traps |
| 2 Merchants' Vaults | Cut stone | Ready-made vaults, old secret doors you can claim | Owners' records, so higher Secrecy risk | Vaults, hidden doors tier 2 |
| 3 The Ossuary | Bone fill and niches | Relic fragments, the Restless | Temple anger if you disturb the dead | Ghost guardians, false floors |
| 4 Delver Galleries | Dry-laid stone and black granite: slow, strong | Pieces of the old guild map | Gas pockets, huge spans | The deep core, and the route to the Counting House Vault |

### 2.9 Making digging fun

- **Rock types** set dig speed and risk. Clay seals water out. Gravel lets water in. Granite needs a research node before you can cut it.
- **Finds** are surprises in the rock: old guild caches, blueprints, map fragments, ready-made rooms and bones. Bones come with a choice: leave them, or take them and anger the Temple.
- **Hazards** are readable before they happen: a damp patch warns of water, a hiss warns of gas, cracks warn of collapse. Breaking into a sewer or cellar opens a new entrance, which is useful but raises Suspicion.
- A **survey tool**, unlocked by Lookouts or a research node, reveals the rock 3 cells ahead. Learning to read the rock is part of mastering the game.

---

## 3. Revised loop stack

| Loop | What the player does |
|---|---|
| Moment (seconds) | Dig, place a room, set a door or trap, and see the result straight away. |
| Minute (a few minutes) | Read the overlays (sight, path forecast, flood, support), fix weak spots, keep the crew busy, send a supply run. |
| Session (about an hour) | Build, then test, then rebuild. Push toward a new layer or landmark. A test arrives, you watch it, you read the after-action map, you improve. |
| Campaign (many hours) | Go down through four layers and spread under six districts. The finale is digging to the Counting House Vault while surviving the Lord-Marshal's great raid. |

```mermaid
flowchart TD
    B[BUILD AND SHAPE THE DUNGEON]
    D[Dig: rock, finds, hazards] --> B
    R[Supply runs: coin, materials, blueprints, recruits] --> B
    X[Research] --> B
    B --> S[Suspicion rises from size, traffic and runs]
    S --> T[Tests: visitors, spies, search parties, raids]
    T --> W[Watch the layout work]
    W --> L[After-action: lessons, captives, salvage]
    L --> B
    B --> U[Deeper layers and new districts]
    U --> D
```

---

## 4. Revised complexity ramp: the first 30 minutes

The rule from 13.1 stays: one new idea at a time, and the first instance is always safe. What changes is that **building toys come first**, and people-management waits.

| Minute | What happens | What it teaches |
|---|---|---|
| 0 to 3 | You enter by the Merrow door, dig through silt, and find an old guild cache (coin and a hidden-door blueprint). You place the Table. | Dig, finds, rooms |
| 3 to 7 | You dig the Bunks. Brick goes fast and Delver stone goes slow. A bone niche asks for a choice. | Rock types, small moral choices |
| 7 to 11 | You put a hidden door on the entrance. A fence visits, and you watch his sight cone sweep your corridor. | The route matters |
| 11 to 15 | **First supply run.** You send two Runners to a salvage yard and keep digging with the rest. They return with timber and a tripwire and pit blueprint. | Runs feed building, and crew out means fewer diggers |
| 15 to 20 | You build a short trap corridor. A harmless rat-catcher snoops, and the path forecast shows his route. | Forecast and traps |
| 20 to 26 | **First test:** a two-man Watch probe that cannot win. You watch them walk your layout, hit the chokepoint and get netted. | Watching the dungeon work |
| 26 to 30 | The after-action map reports, for example, "Table only 9 steps from the door". Layer 2 opens, and a false-room blueprint arrives. | Hook into the next session |

Moved later: wages at minute 30 and onward, hunger and oil around minute 35, loyalty after the first hour, and factions, debts and the mole hunt in session 2 and beyond.

---

## 5. Docs that need edits, and the impact on M2 and M3

**`systems-and-loops.md`:**
- Header, "How to read", 1.1 to 1.5: replace with section 3 of this pass.
- 2: cut down to supply runs. Keep 2.2 as material sources. Move 2.3 to 2.5 to "later".
- 3.3 to 3.5: raids play out on the map. Add the intruder types from 2.6.
- 4, 6: defer traits, the mole hunt and skill trees. Keep a simple loyalty value.
- 5.1, 5.7: add materials and blueprints.
- 7: make it the lead section. Add 2.3 to 2.9 from this pass.
- 7.6, 7.7: re-aim bonuses and tiers at dungeon power.
- 8: shift the Craft branch toward doors, traps and the survey tool.
- 9: tag each visitor with a pathing behaviour.
- 11: districts sit over the dungeon's layers.
- 12: add dig-find and hazard events.
- 13: replace 13.1 with section 4 of this pass, and rework 13.2.
- 14: the Ledger finale becomes a dig plus a raid.
- 15.3 to 15.5: update to match the lists below.

**`lore-bible.md`:**
- 1.4: the four layers become depth tiers.
- 2.1 and 2.2: confirm the guardian list. Ghosts mislead but never harm.
- 6.5: catacomb secrets are found by digging.
- 7: tag the visitor catalogue with pathing behaviours.
- 8: add lore for traps, guardians and false rooms.
- 9.1: tie each act to a depth layer.
- Appendix: add the guardian and Restless questions.

**M2 (dig and rooms): becomes the most important milestone.**
- More central: digging, rock types, corridors as real pieces (one-tile corridors are valid), and connectivity checks.
- Leave room for these (as data, unused for now):
  - Per-cell fields: `rock`, `wet`, `support`, `level`, `hidden`, `find_id`.
  - A **fittings layer** on cells for doors and traps.
  - A door state set: open, closed, locked, hidden.
  - A path cost per cell.
  - A room flag for "false".

**M3 (staff and jobs): navigation becomes central.**
- The same pathfinder must later run intruders. Build it to support:
  - door states,
  - "who knows this cell" sets,
  - per-agent route costs (crew avoid their own traps),
  - path previews, which the forecast overlay needs.
- New job types: build fitting, reset trap, shore, survey.
- A crew member on a supply run is simply off the map. Personality depth can wait.

---

## 6. Three decisions for Louis

**Decision 1: How deep are heists in the first version?**
- **Supply-run cards** (Recommended): pick a target, a crew size and a risk. Cheap, and it keeps attention on the map.
- **Full heist planner** (section 2 as written): rich, but it competes with building for the player's hour and for production time.
- **No runs; income from the dungeon itself**: the purest builder, but it loses the guild fantasy and the blueprint faucet.

I recommend the cards. They keep the guild fantasy while serving the builder. You can add depth later if playtesters ask for it.

**Decision 2: Do tests play out on the map?**
- **On the map** (Recommended): intruders walk your tunnels, with a forecast overlay and an after-action map. This is the payoff of a dungeon builder. It reuses M3 navigation, and that adds work in M3.
- **Abstract strip** (3.5 as written): cheaper, but you never see the layout work.
- **Hybrid**: a strip in the MVP and the map later. This risks testing the core loop without its payoff.

I recommend the map. "Watching the dungeon work" is the answer to the brief's own question, so it should be proven early, not bolted on.

**Decision 3: How are multiple levels built?**
- **Depth bands on one plane**: layers are zones farther from the entrance. Cheap, but less vertical drama.
- **Real stacked levels from M2**: the best fantasy, but camera, pathing and UI costs land in your riskiest milestone.
- **One plane now, stacked later** (Recommended): ship depth bands, but put a `level` field on every cell in M2 so a second floor can be added after M9 without a rewrite.

I recommend one plane now and stacked levels later. It protects the M3 kill condition and keeps the door open.

**We'll know this pass was right if** a playtester, by minute 30, talks about their layout ("I put the pit after the turning wall") more than about money or crew, and asks to dig deeper before asking to run another job.
