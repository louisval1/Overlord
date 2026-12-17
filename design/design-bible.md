# Overlord — Design Bible: The Undercroft (draft v0.2, for director review)

> **Current design lives in [the GDD](GDD.md).** If this file disagrees with the GDD, the GDD wins. This file keeps the detail and the history.

Status: **DRAFT — theme and direction approved by Louis on 2026-12-15; numbers
and A-items still open.** The one-page summary is [game-brief.md](game-brief.md);
this file holds the reasoning. Every numbered assumption (A1, A2…) is a guess for
you to confirm or change. Numbers are starting values for tuning, not promises;
they move into data files (`assets/data/`) when their milestone is built.

**Canonical depth** lives in [design/theme-undercroft/](theme-undercroft/):
[lore-bible.md](theme-undercroft/lore-bible.md) (world, factions, names, tone) and
[systems-and-loops.md](theme-undercroft/systems-and-loops.md) (formulas, catalogues).
Two later passes refine them: the **dungeon-builder pass** (building first; traps,
guardians, layers) and the **live-defence pass** (orders, capture, captives). Where
the depth docs still describe heists as the main loop, a raid "strip" or an
after-action report, **this bible and the two passes win**.

---

## 1. Vision and player experience

You are the new Guildmaster of a broken thieves' guild, rebuilding it in the
forgotten catacombs under Varrow, a canal city run by the debt-lending Counting
House. The old guild was crushed by the City Watch twenty years ago; you were its
last child runner. There is **no public front**: the secret is the tunnels
themselves, entered through hidden doors in cellars, sewers and crypts. *(A1)*

**The primary game is a dungeon builder.** The lair is the toy; everything else
either feeds it (digging finds, supply runs, research) or tests it (visitors,
spies, search parties, rival burglars, raids).

The feeling we want: **"my clever lair is humming, nobody upstairs knows, and when
they come looking, it catches them."** The pleasure is in planning a layout,
watching crew flow through it, and watching intruders walk into what you built.

Tone *(A2)*: sly, warm, wry. No gore: a kill is a fall and a dark shroud. Crew are
people with names and jobs, not monsters or slaves.

Pillars (used to settle arguments):
1. **Readable lair** — you can see what every room, trap and person is doing at a glance.
2. **Plan, then defend** — the player designs and crew run the lair on their own;
   when intruders come, the player can step in and command any unit, but a good
   layout should win without them.
3. **Suspicion is the pressure** — growth makes noise; noise brings the Watch.

## 2. Core gameplay loop

- Moment (seconds): dig, place a room, set a door or trap, see the result.
- Minute: read the overlays (sight, path forecast, flood), fix weak spots, keep
  crew busy, send a supply run.
- Session (about an hour): build, then a test arrives and walks your layout
  **live**; you defend, take captives, clear up, rebuild. Push to a deeper band.
- Campaign: go down four depth bands under the city and finish with the Crown
  Ledger: a dig to the Counting House Vault while surviving the great raid.

```mermaid
flowchart TD
    D[Dig: rock, finds, hazards] --> B[BUILD AND SHAPE THE LAIR]
    R[Supply runs: coin, materials, blueprints, recruits] --> B
    X[Research] --> B
    B --> S[Watch Suspicion rises from size, traffic and runs]
    S --> T[Tests walk the real map, live]
    T --> W[Layout works; you may order units]
    W --> C[Clean-up: captives, bodies, salvage]
    C --> B
```

**Tradeoff:** a sandbox with goals (chosen) vs. a level-by-level campaign. One
hand-made map is far cheaper; Directives (short goal chains) give pacing. *(A3)*

## 3. Construction

- Square tile grid shown in 2.5D: low-poly 3D blocks, orthographic camera at an
  isometric angle (A4: 1 tile = 1 m cube, map 64×64). Rules work on a 2D grid of
  cells; the 3D scene only draws it.
- **One plane with depth bands** *(A15)*: the four historical layers (Drains,
  Merchants' Vaults, Ossuary, Delver Galleries) are bands farther from the
  entrance. Every cell carries a **`level` field** (0 for now) so stacked floors
  can be added after M9 without a rewrite.
- Rock types set dig speed and risk (brick and silt fast; cut stone; bone fill;
  Delver granite slow, needs research). **Finds** in the rock (caches, blueprints,
  map fragments, bones) and readable **hazards** (damp = water, hiss = gas,
  cracks = collapse) make digging a choice, not a chore.
- Cells also reserve data for `wet`, `support`, `hidden` and a **fittings layer**
  (doors, traps). Door states: open, closed, locked, hidden.
- The player **designates** dig areas by dragging; Runners dig them. Walls are
  implied; rock near the camera is cut away so rooms are never hidden.
- Layout tools: one-tile corridors (chokepoints), hidden doors, false rooms,
  trap corridors, mazes, flooding, pull-pin collapse, vaults, secret passages.
  Named patterns (the Gauntlet, the Onion, the Back Door…) earn small bonuses.

**Tradeoff:** worker digging (chosen) vs. instant. M2 shipped instant digging; M3
made it a worker job with the same dig order.

## 4. Rooms

A room is a **rectangle you drag on dug floor** and give a type. Minimum size,
cost per tile, capacity grows with area. Furniture is auto-placed (A5).
Validation: all tiles dug floor, not already a room, at least minimum size,
connected by floor to the Guildmaster's Table, affordable. Removal refunds 50% (A6).

| Room | Does | Unlocked |
|---|---|---|
| Guildmaster's Table | Heart of the guild, one only; a raid reaching it = loss | Start |
| Bone Bunks | Crew sleep (Rest) | Start |
| Cellar Kitchen | Crew eat (Food), uses Supplies | Start |
| Lamp Cistern | Lamp oil: lights rooms, runs hidden-door mechanisms | Start |
| Fence's Hoard | Holds loot and materials; the vault burglars and raids aim for | Start |
| The Crown and Rat | Crew unwind: Crowns and Rats, darts, ale, the Rat Pit (also where Lookouts train), puppets, stories (Recreation); see `design/recreation.md` | After the gate (KEEP) |
| Holding Cells | One captive per cell; capture needs a free cell | M4.5 |
| Cartographer's Crypt | Tinkers make research | Tier 1 |
| Watchers' Nook | Lookouts see intruders, add warning time, hold a rally flag | Tier 1 |
| The Long Table | Sends supply runs | Tier 1 |
| Entrances (hidden doors) | Where everyone comes in; the Merrow Door is fixed at start | Start |

Plus **fittings** on cells: doors, 12 traps (Harm, Delay, Alarm, Reroute,
Capture) and 6 guardians (mastiffs, rats, eels, bats, the Restless, a Delver
doorwarden). Catalogues: dungeon-builder pass §2.4–2.5. Room upgrade tiers 1–3
pay out in lair power, not heist odds. *(A7)*

**Tradeoff:** rectangle zones with auto-furniture (chosen) vs. freely furnished
rooms. Zones are quick to build and read clearly.

## 5. Crew

Four roles (A8): **Runner** (dig, build, haul, clean, reset traps), **Tinker**
(research, craft), **Lookout** (watch, guard doors, defend), **Cutpurse** (leads
supply runs). A fifth, the **Fixer** (visitors, vetting, interrogation), is
declared in data and switched on later. Everyone can start as a Runner and
**retrain** in a job room (Lookout at a guard post or drill area, Tinker in the
Cartographer's Crypt, Cutpurse at the Long Table, Fixer at the Guildmaster's Table):
a few minutes of game time, a Coin and Supplies fee, off their job meanwhile. You can
also **hire a specialist** straight from the candidate list or a recruit visitor at a
higher wage, so money buys speed and training is the slow, cheap path (Louis,
2026-12-16). Each has a daily wage.

- **Work is automated:** crew pick the nearest, highest-priority job for their
  role. Priorities are set per job type, not per person (A9). Crew on a supply
  run are off the map.
- Needs: **Rest**, **Food**, **Recreation** (a mental break at The Crown and Rat; feeds Loyalty; see `design/recreation.md`), **Loyalty**. **Loyalty is the single happiness stat**
  (Louis, 2026-12-16): there is no separate morale or mood. Pay, food, rest, comfort
  and hallway decor all feed Loyalty. It is the old Morale need renamed, with one extra rule: very low Loyalty means a person may **inform on you**
  (become a turncoat), not only quit. Shown only when low.
- Navigation: grid pathfinding (`AStarGrid2D`), shared with intruders later
  (door states, known-cell sets, per-agent costs).

**Tradeoff:** per-job priorities (chosen) for **work**; defence uses one-off
orders (see §8). Global priorities scale to 30+ crew and keep the builder central.

## 6. Resources

| Resource | Source | Spent on | Stored? |
|---|---|---|---|
| Coin | Fences, supply runs, finds | Rooms, hiring, wages | Yes |
| Lamp oil | Lamp Cistern (supplied by runs) | Lit rooms, door mechanisms | Capacity vs. demand |
| Supplies | Ore and finds, runs | Cellar Kitchen food, some rooms | Yes, capped by the Hoard |
| Materials | Supply runs, digging | Doors, traps, shoring, upgrades | Yes |
| Blueprints | Runs, finds, research | Unlock traps, doors, guardians, rooms | Yes (unlocks) |
| Suspicion | Lair size, traffic, runs, killings | (a threat meter, not spent) | 0–100, decays slowly |

Oil rule: if demand > supply, the lowest-priority rooms go dark first (player sets
the order; the Table last). Suspicion is global in the first version;
per-district Suspicion is later. *(A16)*

## 7. Research

About 18 projects in three branches (A10): **Arcane Lore** (omens, sealed doors,
the Saint's secrets, the Restless), **Alchemy** (reagents, sleeping smoke, fire,
water), **Craft** (tools, locks, doors, traps, the survey tool, granite cutting).
Tinkers in the Cartographer's Crypt make research points; one project at a time.
One data-file entry per project.

## 8. Visitors, intruders and defence

Everyone comes in through an entrance and walks the **real map in real time**,
with the same pathfinder as the crew. They only know cells they have seen or been
told about. *(A11)*

- **Visitors:** fences, recruits, informants. They should only see your public
  route; a visitor who learns too much raises Suspicion.
- **Intruders:** disguised spies (map your lair), rival burglars (go for the
  Hoard), Watch search parties (hunt hidden doors), raids (go for the Table),
  rescue parties (free captives).
- **Seeing:** an intruder is seen in the sight of a Lookout, the Nook, a lit cell
  or bats, or when it trips a trap. Unseen ones show a fading last-known marker.
  A path-forecast overlay shows likely routes while you build.
- **Command:** you can select **any unit** (click, box-select, groups 1–5) and
  give it an order: move, attack, capture, guard, hold, seal door, retreat. When
  the order is done, the unit **returns to its previous job and autopilot**.
  Guardians act on their own (room buttons only). Orders work while paused.
- **Stances** on defenders decide unordered fights: **Capture** (default),
  **Kill**, **Hold** (never chase; blocks a one-tile corridor).
- **Combat is simple and live:** adjacent hostiles roll once per second
  (`hit_chance = clamp(50 + (my_fight - their_fight) / 2, 10, 90)`), Grit 6–14,
  so fights last seconds. States: Healthy → Hurt → Downed → Captured, Dead or
  Recovered. Intruders have Nerve and flee or surrender when it breaks.
- **Capture** needs a subdue (Capture stance or capture trap), hands to bind and
  carry, and a free Holding cell. Captives lead to **interrogation, ransom,
  double agents, recruitment, trade, execution or release**; each day held raises
  the chance of a rescue party.
- **No after-action report.** Learning happens live: event feed, alert pings, Tab
  to jump to alerts, optional intruder trails and fight marks, trap tooltips.

Micro stays light: no abilities, formations, cover or facing; tuned so a good
layout with zero orders beats a typical raid.

**Tradeoff:** commandable security with simple live rolls (chosen) vs. tactical
combat or auto-resolve. Tactics would be a second game; auto-resolve would hide
the payoff of watching the layout work.

## 9. Supply runs

Heists are **supply runs**: a card, not a minigame. Pick a target, pick crew (by
name is fine), read one risk number. The crew leave the map for a few minutes and
come back with coin, materials, **blueprints**, recruits or a forecast of the next
test, or with bad news. Crew who are out are not digging. Targets sit in
**six districts** of Varrow (A12). Runs raise Suspicion.

**Tradeoff:** cards (chosen) vs. the full heist planner (5 slots, 3 approaches),
which moves to "later, only if playtests ask for it".

## 10. Progression

- Room upgrade tiers 1–3 and four depth bands; blueprints and research unlock
  traps, doors, guardians and rooms.
- **Win:** steal the Crown Ledger: dig to the Counting House Vault and survive the
  great raid (first version: 3 stages). *(A13)*
- **Lose:** a raid reaches the Guildmaster's Table, or coin below zero for 3 days
  and the crew walk out.
- Expected first-win length: 6–10 hours *(A14, rechecked: the Undercroft is bigger)*.

## 11. User interface

- Top bar: Coin, Lamp oil (used/capacity), Supplies, Materials, Suspicion
  (thermometer with rung ticks), clock and speed.
- Bottom bar (max 6 buttons, grouped tabs): Dig, Build (rooms, doors, traps),
  Crew, Research, Runs, Overlays.
- Right panel: whatever is selected; a portrait strip for multi-selection with
  name, health and stance.
- Corner event feed with alert pings; Tab cycles alerts.
- Overlays: rooms, oil, sight (what visitors can see), path forecast, flood,
  intruder trails.
- Time: pause, 1×, 2×, 3× on F1–F3; auto-pause options (first sight of a raid,
  trap fired, captive escaping).
- Theme: slate panels, soot backgrounds, candle gold buttons, verdigris for
  information, Watch blue-white only for the Watch. One Godot Theme resource.

## 12. Save and load

- Save to `user://saves/` as **JSON** with a `save_version` number.
- One manual slot per name plus an autosave every 5 in-game minutes.
- Saved: cells (including `level` and fittings), rooms, crew (role, position,
  needs, job, order queue, stance), resources, research, intruders and captives,
  runs in flight, clock.

**Tradeoff:** JSON (chosen) vs. Godot Resource files, which can run code when
loaded and break on renamed classes. JSON is safe, readable and version-able.

Built at Milestone 8, but every system keeps its state in plain data from M2 on.

## 13. Scope and exclusions

In: everything in sections 3–12, one map, Windows build, English only.
Out (for this project): multiplayer; free camera rotation or first-person view;
possessing or steering a unit; tactical combat beyond select-and-order;
a full heist planner; real stacked levels (later, after M9); story cutscenes and
voice acting; mod support; consoles and mobile; procedural maps; localisation;
online services of any kind.

## 14. Art direction

**Style S2, stylised painted (chosen 2026-12-17, supersedes style D)** is the
look for the whole game (`design/unit-styles/directions/`): exaggerated shapes,
soft hand-painted colour, saturated, strong rim light, bold silhouettes. It
replaces the low-poly, flat-material rule below.

Fantasy catacombs: damp vaulted brick, bone niches, dripping wax, rope, canvas,
rough timber. Small warm candle pools in the dark; when the Watch comes, cold
blue-white light sweeps the tunnels.

| Role | Colour | Hex (starting point) |
|---|---|---|
| Rock, walls, UI panels | Wet slate | `#2A2F36` |
| Floors, backgrounds, shadow | Soot black | `#1A1A1F` |
| Brickwork, danger (sparingly) | Brick red | `#8A3B2E` |
| Information, selection, a touch of teal | Verdigris | `#4F8A7B` |
| Interactive items, light pools | Candle gold | `#E0A84A` |
| The Watch only (lanterns, raids) | Watch light | `#CFE3F0` |

Rules: readable silhouettes first; one scale (1 tile = 1 m; a person is about
1.8 m); verdigris = information, candle gold = act on this, blue-white = the
Watch is here. Crew are low, hooded, rounded; the Watch tall and straight with
plumed helmets and pikes. Low-poly, flat or simple gradient materials. Early
development uses Godot primitives in these colours; final models are glTF
(`.glb`). Codex concept art (`/mnt/project-files/undercroft/art/`) and the theme
plates are reference only; final art comes from requests in
`design/asset-requests/`.

---

## Assumptions for your review

| # | Assumption | Why | Easy to change later? |
|---|---|---|---|
| A1 | Names: "Overlord" (working title), The Undercroft, Varrow; no public front | Original; lore-bible is canon for names | Yes |
| A2 | Sly, warm tone, no gore | Wide audience, original identity | Yes |
| A3 | Sandbox + Directives, one hand-made map | Cheapest path to a full game | Hard after M7 |
| A4 | 1 m tiles, 64×64 map, 2.5D with orthographic camera and 90° rotation | Rules stay 2D-grid | Hard after M2 |
| A5 | Furniture auto-placed in rooms | Less art and UI work | Yes |
| A6 | 50% refund on removal | Mistakes cost something, not everything | Yes (data) |
| A7 | 9 room types + entrances, 12 traps, 6 guardians | A builder's toolbox, small art list | Yes (data) |
| A8 | Four crew roles (Fixer later) | One per system | Medium |
| A9 | Work priorities per job type, not per person; defence by one-off orders | Scales; keeps the builder central | Medium |
| A10 | ~18 research projects, 3 branches | Fits 3 tiers | Yes (data) |
| A11 | Visitors and five intruder types walk the real map | The payoff of a dungeon builder | Medium |
| A12 | Six districts as supply-run sources | Small, menu-driven | Yes |
| A13 | Win = Crown Ledger, lose = Table raided or broke | Clear ending | Medium |
| A14 | 6–10 hour first win | Bigger than the old design | Yes |
| A15 | One plane with depth bands; `level` field on every cell | Protects M2–M3; stacked floors later | Medium |
| A16 | Global Suspicion first, per-district later | Biggest data addition deferred | Yes |

## Decisions already made

- Godot 4.8 stable, GDScript, Windows first, free tools only.
- Minimal studio rigor; this bible + the brief replace per-system design docs.
- 2.5D presentation: low-poly 3D, orthographic isometric-angle camera.
- 2026-12-15 (Louis): theme is The Undercroft; no public front; every entrant has
  an in-world reason.
- 2026-12-15 (Louis): the primary game is a dungeon builder; heists are
  supply-run cards that feed building; tests walk the layout.
- 2026-12-15 (Louis): fully live defence; any unit can be ordered and returns to
  its job after; stances; simple real-time rolls; capture needs a Holding cell;
  no after-action report.
- 2026-12-15 (Louis): Watch Suspicion replaces Heat; Loyalty replaces Morale.
- 2026-12-16 (Louis): Loyalty is the one happiness stat (no separate morale or mood).
- 2026-12-16 (Louis): crew roles come from retraining Runners in job rooms or hiring specialists at a higher wage.
- 2026-12-15 (Louis): one plane with depth bands now; stacked floors later.

**Superseded text (for the record):** v0.1 had a retro-futuristic HQ under a
public "cover front" (the Lower Meridian Water & Power Authority), Heat, power
generators, cameras, world operations in six regions, a Grand Project win, and
"no unit control" with automatic combat. The dungeon-builder pass said "the
player never steers a unit"; the live-defence pass recommended ordering only
defenders and mustered crew. Louis chose any unit, any time, with auto-return to
the job. All of that old text is replaced above.
