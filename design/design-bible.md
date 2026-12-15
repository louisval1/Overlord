# Overlord — Design Bible (draft v0.1, for director review)

Status: **DRAFT — awaiting Louis's review.** The one-page summary is
[game-brief.md](game-brief.md); this file holds the reasoning. Every numbered
assumption (A1, A2…) is a guess for you to confirm or change. Numbers are
starting values for tuning, not promises; they move into data files
(`assets/data/`) when their milestone is built.

---

## 1. Vision and player experience

You are the Director of a secret organisation. Under a dull public front (the
Lower Meridian Water & Power Authority) you dig a hidden complex, staff it, and
use it to run covert operations around the world. *(A1: names and cover front are
placeholders.)*

The feeling we want: **"my clever machine is humming and nobody knows."** The
pleasure is in planning a layout, watching staff flow through it, and fixing the
bottlenecks you spot. Tension comes from secrecy (Heat), not from twitch skill.

Tone *(A2)*: playful retro-spy villainy, not grim. No gore. Staff are
employees with jobs, not monsters or slaves.

Pillars (used to settle arguments):
1. **Readable base** — you can see what every room and person is doing at a glance.
2. **Plan, then watch** — the player designs; staff carry it out on their own.
3. **Secrecy is the pressure** — growth makes noise; noise brings trouble.

## 2. Core gameplay loop

Minute to minute: designate digs and rooms → staff build and work them → watch
resource bars and fix shortages.
Session: earn funds and intel → research and unlock → expand → handle the
visitors and threats your Heat attracts.
Campaign: climb three facility tiers and finish the Grand Project.

**Tradeoff:** a sandbox with goals (chosen) vs. a level-by-level campaign. A
sandbox needs one map and no scripted levels, so it is far cheaper to build; the
cost is weaker story pacing, which "Directives" (short goal chains) partly fix.
*(A3: one hand-made starting map, sandbox with Directives.)*

## 3. Construction

- The world is a square tile grid shown in 2.5D: low-poly 3D blocks seen by an
  orthographic camera at an isometric angle (A4: 1 tile = 1 metre cube, map 64×64).
  Game rules work on a 2D grid of cells; the 3D scene only draws it (Godot `GridMap`
  for rock and floor). This keeps rules simple and testable.
- Tile kinds: **Soft rock** (diggable), **Hard rock** (diggable, 3× slower),
  **Bedrock** (never), **Floor** (dug), **Ore vein** (dig for Supplies).
- The player **designates** dig areas by dragging. Workers dig them. Digging
  costs time, not money.
- Walls are implied: any floor tile next to rock shows that rock's face. No manual
  wall building (saves art and code). Rock near the camera is cut away to a low
  stub so rooms are never hidden (a standard trick in 3D base builders).

**Tradeoff:** workers dig (chosen) vs. instant digging. Worker digging is the
fantasy, but it needs staff and jobs (Milestone 3). So in **Milestone 2 digging is
instant** and becomes a worker job in Milestone 3. Nothing is thrown away: the
same dig order is just executed by a worker instead of immediately.

## 4. Rooms

A room is a **rectangle you drag on dug floor** and give a type. Each type has a
minimum size, a cost per tile, and a capacity that grows with its area. Furniture
appears automatically inside (A5); hand-placing furniture is out of scope until
Milestone 9.

Validation rules (M2): all tiles must be dug floor, not already in a room, room
at least its minimum size, connected to the rest of the base by floor, and the
player can afford it. Removing a room refunds 50% (A6).

Starting room list (A7, kept small on purpose):

| Room | Does | Unlocked |
|---|---|---|
| Command Center | Heart of the base, one only; losing it = loss | Start |
| Barracks | Staff sleep (Rest need) | Start |
| Mess Hall | Staff eat (Food need), uses Supplies | Start |
| Generator Room | Produces Power | Start |
| Storage | Raises Supplies cap | Start |
| Laboratory | Scientists make Research | Tier 1 |
| Security Office | Guards base here; enables cameras | Tier 1 |
| Operations Room | Launches world operations | Tier 1 |
| Training Room | Turns Workers into specialists | Tier 2 |
| Cover Front lobby | The public surface; where visitors arrive | Start (fixed) |

**Tradeoff:** rectangle zones with auto-furniture (chosen) vs. freely furnished
rooms. Zones are quick to build and read clearly; they give less creative
decoration. Furniture placement can be added later without breaking zones.

## 5. Employees

Four roles (A8): **Worker** (dig, build, haul, clean), **Scientist** (research),
**Guard** (security), **Operative** (world operations). Hired from a recruitment
panel for a signing fee; each has a daily salary.

- Staff are **automated**: they pick the nearest, highest-priority job for their
  role. The player sets priorities per job type, not per person (A9).
- Three needs: **Rest**, **Food**, **Morale**. Low needs slow work; very low
  Morale makes them quit.
- Navigation: grid pathfinding (Godot `AStarGrid2D`).

**Tradeoff:** per-job priorities (chosen) vs. micromanaging individuals. Global
priorities scale to 50+ staff and match "plan, then watch"; you lose fine
control of one specific person, which few players miss in this genre.

## 6. Resources

| Resource | Source | Spent on | Stored? |
|---|---|---|---|
| Funds | Cover front income, operations | Rooms, hiring, salaries | Yes |
| Power | Generator Rooms | Every powered room | No: capacity vs. demand |
| Supplies | Ore veins, operations | Mess Hall food, some rooms | Yes, capped by Storage |
| Intel | Operations | Research boosts, better operations | Yes |
| Heat | Operations, visitor discoveries | (a threat meter, not spent) | 0–100, decays slowly |

Power rule: if demand > capacity, the lowest-priority rooms switch off (player
sets the order; default: Command Center last). This is simpler to read than a
battery and wires network.

## 7. Research

A small tree of ~18 projects in three branches (A10): **Engineering** (better
digging, bigger generators, tier unlocks), **Science** (lab speed, staff
upgrades), **Covert** (cameras, disguises, new operations). Scientists in
Laboratories produce Research Points; one project at a time, queued.
Data-driven: every project is one entry in a data file.

## 8. Visitors and security

Visitors come in through the Cover Front lobby. Types (A11): **Inspector**
(harmless if they only see the front), **Journalist** (wanders, raises Heat if
they see secret rooms), **Infiltrator** (sneaks to steal or sabotage), and late
**Raid Team** (fights toward the Command Center).

- Visitor arrival rate rises with Heat.
- A visitor who **sees** a secret room raises Heat. Doors and cameras control
  what can be seen.
- Guards spot, escort out or detain visitors. Combat is simple and automatic:
  no unit control.

**Tradeoff:** automatic security (chosen) vs. tactical combat. Tactics would be a
second game to design and balance; automatic security keeps the focus on layout
("where do I put the Security Office?").

## 9. World operations

An abstract world screen: **six regions** on a stylised map (A12). Pick an
operation, assign Operatives, wait a few in-game hours, get a result.
Each operation shows cost, duration, success chance, reward and Heat gain.
Examples: Acquire Funds, Gather Intel, Recruit Talent, Steal Technology.
Success chance improves with Operative skill and Intel spent.

**Tradeoff:** abstract menu operations (chosen) vs. moving agents on a live
map. The abstract version is a menu plus math, cheap to build and to test; it
is less visual, which a nicer world-map screen can fix in Milestone 9.

## 10. Progression

- **Three facility tiers.** Each tier unlocks rooms, research and operations.
- Tier-ups come from completing a Directive chain plus a research project.
- **Win:** build and power the Grand Project facility (Tier 3). *(A13)*
- **Lose:** Command Center reached by a raid, or funds below zero for 3 days.
- Expected first-win length: 4–6 hours *(A14)*.

## 11. User interface

- Top bar: Funds, Power (used/capacity), Supplies, Intel, Heat, clock and speed.
- Bottom bar: Dig, Build (room list), Staff, Research, Operations, Overlays.
- Right panel: details of whatever is selected (tile, room, person, visitor).
- Overlays: rooms, power, Heat visibility.
- Time: pause, 1×, 2×, 3×. Every alert can pause the game (option).
- Theme: charcoal panels, navy backgrounds, teal text and lines, amber buttons
  and warnings. Godot's built-in Control nodes and a single Theme resource.

## 12. Save and load

- Save to `user://saves/` as **JSON** with a `save_version` number.
- One manual slot per name plus an autosave every 5 in-game minutes.
- Saved: tiles, rooms, staff (role, position, needs, job), resources, research,
  visitors, operations, clock.

**Tradeoff:** JSON (chosen) vs. Godot's own Resource files. Resource files are
easier to write but can run code when loaded, so a downloaded save could be
unsafe; they also break when classes are renamed. JSON is safe, readable and
version-able, at the cost of writing the conversion code ourselves.

Built at Milestone 8, but every system from M2 keeps its state in plain data so
saving is not a rewrite.

## 13. Scope and exclusions

In: everything in sections 3–12, one map, Windows build, English only.
Out (for this project): multiplayer; free camera rotation or first-person view; possessing or
directly controlling a unit; tactical combat; story cutscenes and voice acting;
mod support; consoles and mobile; procedural maps; localisation; online
services of any kind.

## 14. Art direction (proposal)

Stylised retro-futurism: 1960s–70s "atomic-age" control rooms. Chunky
consoles, round screens, riveted bulkheads, cable runs.

| Role | Colour | Hex (starting point) |
|---|---|---|
| Rock, walls, UI panels | Charcoal | `#2B2D31` |
| Floors, backgrounds | Dark navy | `#16213A` |
| Light pools, info text, selection | Teal | `#2EC4B6` |
| Interactive, alerts, warmth | Amber | `#F2A541` |
| Danger (sparingly) | Signal red | `#D7263D` |

Rules: readable silhouettes first; one scale (1 tile = 1 m; a staff member is
about 1.8 m); teal = information, amber = act on this. Low-poly, flat or simple
gradient materials, emissive teal and amber lights. Early development uses
Godot primitive meshes (boxes, capsules) in these colours. Final models are
glTF (`.glb`) from Blender. Codex prepares final art from
requests in `design/asset-requests/`.

---

## Assumptions for your review

| # | Assumption | Why | Easy to change later? |
|---|---|---|---|
| A1 | Names: "Overlord", cover front "Lower Meridian Water & Power Authority" | Original placeholders | Yes |
| A2 | Playful tone, no gore | Wide audience, original identity | Yes |
| A3 | Sandbox + Directives, one hand-made map | Cheapest path to a full game | Hard after M7 |
| A4 | 1 m tiles, 64×64 map, 2.5D with orthographic camera and 90° rotation | Your pick; rules stay 2D-grid | Hard after M2 |
| A5 | Furniture auto-placed in rooms | Less art and UI work | Yes |
| A6 | 50% refund on removal | Mistakes cost something, not everything | Yes (data) |
| A7 | 10 room types | Enough variety, small art list | Yes (data) |
| A8 | Four staff roles | One per system | Medium |
| A9 | Job priorities per type, not per person | Scales, fits "plan then watch" | Medium |
| A10 | ~18 research projects, 3 branches | Fits 3 tiers | Yes (data) |
| A11 | Four visitor types | Covers harmless → hostile | Yes |
| A12 | Six abstract world regions | Small, menu-driven | Yes |
| A13 | Win = Grand Project, lose = Command Center raided or broke | Clear ending | Medium |
| A14 | 4–6 hour first win | Achievable content size | Yes |

## Decisions already made

- Godot 4.8 stable, GDScript, Windows first, free tools only.
- Minimal studio rigor; this bible + the brief replace per-system design docs.
- 2.5D presentation: low-poly 3D, orthographic isometric-angle camera (your pick).
  Tradeoff you accepted: free lighting, rotation and direct Blender assets, in
  exchange for more setup and 3D art work than flat sprites.
