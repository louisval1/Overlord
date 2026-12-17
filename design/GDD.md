# Overlord: The Undercroft. Game Design Document

**This is the one current design document.** If another design file disagrees with this one, this one wins. The older files still hold the long reasoning, tables and catalogues (listed in section 17), and each now points back here.

Status: v1.0, written 2026-12-16 from the brief, design bible v0.2, the Undercroft lore and systems docs, the roadmap, the milestone reports (to PR 85) and Louis's decisions up to 2026-12-16. Louis's later decisions beat older text. Every number is a **starting value** that lives in `assets/data/*.json`, never in code.

How to read it: each section says what the idea is, then **Built** (playable now), **Designed** (decided, not built yet) or **Later** (planned, not designed in detail).

---

## 1. The game in one page

**Pitch.** You are the new Guildmaster of a broken thieves' guild. You rebuild it in the forgotten catacombs under Varrow, a canal city run by the debt-lending Counting House. You dig, shape and trap a hidden lair. Your crew runs it on their own. When the Watch, spies and rival thieves come down, they walk your real tunnels live, and you can step in and command any unit.

**Genre.** Dungeon builder (a base-building management game) with live, light defence. Inspired by the broad ideas of Dungeon Keeper and Evil Genius. Nothing is copied.

**The core question.** Is designing and running the lair fun on its own, before any threat arrives, and does watching intruders walk it pay that off?

**The feeling.** "My clever lair is humming, nobody upstairs knows, and when they come looking, it catches them."

**Pillars** (used to settle arguments):
1. **Readable lair.** You can see what every room, trap and person is doing at a glance.
2. **Plan, then defend.** You design and the crew works on its own. When intruders come you can command any unit, but a good layout should win without you.
3. **Suspicion is the pressure.** Growth makes noise and noise brings the Watch.

**Tone.** Sly, warm, wry. No gore: a kill is a fall and a dark shroud. Crew are people with names and jobs.

**Platform and tools.** Godot 4.8, GDScript, Windows first, a web build for playtests, free tools only. 2.5D: low-poly 3D, orthographic camera at an isometric angle, pan, zoom and 90-degree rotation. Rules run on a 2D grid; the 3D scene only draws it.

---

## 2. Louis's decisions (these win over older text)

| Decision | Where it lands |
|---|---|
| The core genre is a **dungeon builder**. Base building is the centre; heists and lore support it. | Sections 1, 3 |
| Everything is **live**. No after-action report or abstract resolution. Intruders walk the real map. | Section 9 |
| You can order **any unit** at any time. When the order is done it goes back to its previous job and autopilot. | Section 9 |
| Combat is **simple real-time rolls**. | Section 9 |
| **Rooms are rooms.** Paint a room of a type and size, then place furniture inside it. Only furniture adds capacity or function. Rooms cost Supplies (from digging) and Runners build them. | Section 5 |
| **Lamp oil and dark rooms are gone.** Lamps are furniture with no upkeep. | Sections 5, 6 |
| Clicking a room shows a **breakdown** of each item and what it adds. | Section 5 |
| **Walls and doors are hand-placed** and come in **tiers** (normal, secure, vault, double, hidden) whose values decide whether intruders can breach. | Section 8 |
| **Loyalty is the single happiness stat.** Rest, food, recreation, pay, comfort and decor all feed it. There is no separate morale or mood. | Section 7 |
| **Recreation** is in (Louis asked for it). A third need that feeds Loyalty, with The Crown and Rat and the Rat Pit. **Runners train into Thugs in the Rat Pit.** | Sections 6, 7 |
| Crew roles come from **retraining** Runners or **hiring** specialists at a higher wage. | Section 6 |
| **Command bar** (Move, Attack, Guard, Patrol, Hold, Capture/Kill), map-painted guard posts and numbered patrol waypoints, and a **tabbed toolbar** (Dig, Rooms, Defence, Crew). | Section 9, 12 |
| **Phase gates.** Pause feature work at testable points and get Louis's playtest sign-off before building much more. | Section 14 |
| **No human-day estimates.** Sizes are XS to L or real build minutes. | Section 14 |
| **The first burglar arrives around minute 25** of a first session. | Section 13 |
| The game has a **public devlog**; every milestone gets a post. | Section 14 |

---

## 3. The game loop

- **Seconds:** dig, paint a room, place a piece, set a door or trap, see the result.
- **Minutes:** read the map, fix weak spots, keep the crew busy and fed, watch for alerts.
- **A session (about an hour):** build, then a test arrives and walks your layout live. You defend, take captives, clear up and rebuild.
- **The campaign:** go down four depth bands under the city and finish with the Crown Ledger.

```mermaid
flowchart TD
    D[Dig rock, finds] --> B[BUILD AND SHAPE THE LAIR]
    R[Supply runs and fences] --> B
    X[Research] --> B
    B --> S[Watch Suspicion rises with size and noise]
    S --> T[Visitors and intruders walk the real map, live]
    T --> W[The layout works; you may order units]
    W --> C[Captives, repairs, lessons]
    C --> B
```

**First-version rule.** Build what the current milestone needs, nothing more (roadmap, section 14). Dig, rooms, crew and the first live raid come first; research, Suspicion, supply runs and the finale come after Louis has played the core.

---

## 4. The map and digging

**Built.**
- A square grid shown in 2.5D. One tile is a 1 m cube. First map is 64 by 64 (assumption A4).
- Every cell carries a **`level` field** (0 for now), so stacked floors can be added after M9 without a rewrite. For now there is one plane with **depth bands**: the four historical layers (Drains, Merchants' Vaults, Ossuary, Delver Galleries) lie farther from the entrance.
- **Rock types** set dig speed. Brick and silt are fast, cut stone is normal, bone fill is a small choice, Delver granite is slow and needs research. **Finds** in the rock give caches, blueprints and map fragments.
- You drag a dig area with the Dig tool. **Runners dig it**, one cell at a time, picking the nearest open job. Marked rock shows an amber overlay.
- Rock near the camera is cut away so rooms are never hidden. A **top-down view** is an option.

**Designed.** Hazards (damp, gas, cracks), flooding and collapse, hidden cells and a `support` value are reserved in data but nothing reads them yet.

**Layout tools** (what makes a good layout): one-tile corridors that make chokepoints, doors, hidden doors, false rooms, trap corridors and mazes. Named layout patterns that earn small bonuses are **Later**.

---

## 5. Rooms, furniture and floors

### 5.1 Rooms (Built)

A **room** is a rectangle you paint on dug floor and give a type. **A room gives nothing by itself.** It only gives space. Runners build the floor over a few seconds; until it is built the room does nothing. The room must connect by floor to the Guildmaster's Office.

- Minimum size 2 by 2 (Table and Kitchen 3 by 3). No maximum.
- Cost per tile: **5 Coin** (Table 10, Hallway 3). No Supplies for the paint itself.
- You can **expand, shrink and delete** a room. Placing pays up front; unbuilt rooms refund 100 percent, built rooms 50 percent.

| Room | What it is for | Status |
|---|---|---|
| **Guildmaster's Office** | The heart of the guild. One only. Hiring and wages work only once its map table is built. A raid reaching it means you lose. | Built |
| **Bone Bunks** | Crew sleep (Rest). | Built |
| **Cellar Kitchen** | Crew eat (Food); uses Supplies. | Built |
| **Fence's Hoard** | Stores Supplies and loot; has sorting stations. The vault that burglars aim for. | Built |
| **Holding Cells** | One captive per cell. Capture needs a free cell. | Built |
| **Hallway** | Gives a corridor a floor and decor (lights, benches, banners). | Designed |
| **The Crown and Rat** | Recreation: dice, darts, ale, the Rat Pit, puppets, stories. | **Decided (Louis).** Designed; the build switch `recreation_enabled` is still false until it is built |
| Cartographer's Crypt | Tinkers make research points. | Later (M5) |
| Watchers' Nook | Thugs see farther and give early warning. | Later |
| The Long Table | Sends supply runs. | Later (M7) |
| Entrances (hidden doors) | Where everyone comes in. The Merrow Door is fixed at the start. | Built |

The **Lamp Cistern is retired**. Lamp oil, oil capacity and dark rooms no longer exist.

### 5.2 Furniture (Built)

Click a room and a **furniture menu** opens with only that room's pieces, their costs and what each adds. Rotate with R. A red ghost means "not allowed", with the reason. Placing pays Coin and Supplies up front and leaves a ghost; a Runner builds it as one job. Remove refunds 100 percent unbuilt, 50 percent built. A bed or seat in use cannot be removed until its user leaves.

Each room has a **required** piece. Without it the room does nothing and the panel says why ("No hearth: place one").

| Room | Piece | Size | Cost (Coin + Supplies) | Adds |
|---|---|---|---|---|
| Table | Map table (required, one) | 2x1 | 0 + 0 | Hiring and wages work |
| Table | Chair, wall map, portrait | 1x1 | 5 + 0 | Looks only |
| Bunks | Bunk (required) | 1x2 | 20 + 2 | **2 beds** (a double-decker) |
| Bunks | Footlocker, candle shelf | 1x1 | 5 + 0 | Looks only |
| Kitchen | Hearth (required, one) | 2x1 | 30 + 3 | Kitchen can serve meals |
| Kitchen | Trestle table | 2x1 | 15 + 2 | +2 seats |
| Kitchen | Bench | 2x1 | 10 + 1 | +2 seats; must touch a table |
| Hoard | Chest (required) | 1x1 | 15 + 1 | +50 Supplies cap, +1 sorting station |
| Hoard | Crate and sacks | 1x1 | 10 + 1 | +25 Supplies cap |
| Hoard | Appraisal cage | 2x1 | 25 + 2 | +1 sorting station; needs a chest |
| Any room | **Lamp** | 1x1 | small | A speed bonus for work, eating and sleeping in that room, capped; **no upkeep, nothing to run out** |

Furniture is walkable in this version (no path rework). State art such as an occupied bunk, an open chest and coin heaps shows what is happening.

### 5.3 The room breakdown panel (Built)

Clicking a room shows its purpose, its state (`Building 4/9`, `Working`, or the missing piece in red), a line per item with what it adds ("Bunks: 5 pieces, 10 beds, 7 in use"), space used, and rates computed from data. The top bar tooltips for Coin and Supplies list what comes in and what goes out.

### 5.4 Floors and hallways (Floors built, Hallway V1 built)

**Built (Floors V1):** the **Floor tool** (Dig tab, key O) with a floor picker; drag a rectangle starting on a finished room. Only the tiles that change are charged (Coin and Supplies, Supplies rounded up per paint), the room's default floor is free, no refund when a floor is replaced, and some rooms refuse some floors (`blocked_floors` in `rooms.json`). Barge plank in Bunks gives 1.10x rest. Floors are saved per tile. Paid tiles show a ghost until a Runner finishes a `repaint_floor` job (chunks of 6 tiles, Low priority, below building); the old floor works meanwhile and the real floor art tiles show once painted. **Step noise** works: awake crew hear an intruder on a noisy floor from 2 cells per point of noise (cobble 6 cells, plank and slate 4, earth none), farther than their plain sight of 3.

Seven floor types (dug flagstone, packed earth, barge plank, herringbone brick, wet slate, chequer tile, bone-chip cobble) can be painted per cell with a floor brush (key O). A room's default floor is free; others cost Coin and Supplies per tile and a Runner repaints them. Effects are small: barge plank in Bunks speeds rest by 10 percent. Floors also set **step noise** (0 to 3): an intruder walking a noisy floor is *heard* by awake crew nearby, so a quiet earth corridor is cheap but gives no warning and a bone-cobble corridor is an alarm floor. Hallway decor (lights, benches, banners) adds light and a little Loyalty.

**Hallway V1 (built):** a **Hallway** room (3 Coin a tile, 1 wide or more, any shape) with nine pieces: Wall Sconce, Hanging Lantern and Brazier (light radius 2, 3, 4: a lit hallway cell shows intruders to everyone), Bench, Banner, Guild Banner and Statue Niche (decor Loyalty points 1, 1, 1 and 3; one niche per room), Rug Runner (hushes the floor by 1 step noise) and Crate Stack (+10 Supplies cap). Every 4 decor points give each crew member +1 Loyalty at day change, at most +1 a day. In V1 every piece sits on a floor tile and is walkable. **Later:** wall and overhead mounts, light blocked by doors, the Trap Mount, Guard Post and Signal Bell, and rug crew speed. See `design/floors-and-hallways.md`.

---

## 6. Crew

**Roles.** **Runner** (digs, builds, hauls, tends the Hoard, resets traps, repairs), **Thug** (patrols, guards, sees and defends), **Tinker** (research, Later), **Cutpurse** (leads supply runs, Later), **Fixer** (visitors, vetting, interrogation, declared in data and switched on later). Only Runner and Thug are live.

**Rename (Louis, 2026-12-16):** the defender role is now called **Thug**; it was Lookout. Code, data files and older docs still say Lookout until a rename pass lands.

**Getting roles.** Every hiring candidate arrives with **one fixed role** (Runner or Thug): the candidate row shows a single Hire button for that role, with no "hire as" choice (Louis, 2026-12-16). **Most candidates are Runners; Thugs are rare** (about 1 in 10, `offer_weight` in `staff.json`: Runner 9, Thug 1), so **retraining** a Runner into a Thug (built; a few minutes off the job and a small fee) stays the normal route, and a lucky Thug candidate is a bonus at a higher wage. The toolbar button is **Hire & Jobs** (panel title Crew). **Runners train into Thugs in the Rat Pit** (Louis): a built Rat Pit in a finished Crown and Rat is the training site (4 minutes); two trainees together learn 1.5 times faster, and a Pit-trained Thug gets +3 Fight. Without a pit, a hallway guard post still works, 1.5 times slower and with no Fight bonus. The earlier guard-post retraining stays until the Crown and Rat is built.

**Furniture and walking (Louis, 2026-12-16).** Each furniture piece is **solid** or **usable** (`solid` in `furniture.json`). Built solid pieces (tables, chests, crates, the hearth) block movement and crew route around them; a crew member standing on a piece when it finishes steps to the nearest free tile. Usable pieces (bunks, cots, benches, chairs) stay walkable so crew can lie down or sit. An unbuilt foundation can be stood on, so builders can work it. Tables stay solid: a table's seats are the free tiles beside it (crew stand or sit there, with benches and stools), and a piece cannot be removed while someone is using it.

**Furniture and walking (Louis, 2026-12-16).** Each furniture piece is **solid** or **usable** (`solid` in `furniture.json`). Built solid pieces (tables, chests, crates, the hearth) block movement and crew route around them; a crew member standing on a piece when it finishes steps to the nearest free tile. Usable pieces (bunks, cots, benches, chairs) stay walkable so crew can lie down or sit. An unbuilt foundation can be stood on, so builders can work it. Tables stay solid: a table's seats are the free tiles beside it (crew stand or sit there, with benches and stools), and a piece cannot be removed while someone is using it.

**Work is automatic.** Crew take the nearest, highest-priority open job for their role. You set **priorities per job type** (High, Normal, Low, Off), not per person. Idle Runners tend the Hoard so they are never just standing. Thugs patrol rooms and man guard posts on their own. Crew on a supply run are off the map and not working.

**Hiring.** The Table's map table must be built. Three candidates at a time, refreshed each in-game day; each has a name and a skill from 0.8 to 1.2. Roster cap 30. Wage per day per role: Runner 4, Tinker 6, Thug 6, Cutpurse 8, Fixer 10.

**Names and voices.** Crew are named people with a short voice sheet and a few barks (`design/theme-undercroft/crew-voices.md`). The betrayer in the story is **Gaspar Linn**, a Fixer.

---

## 7. Needs, Loyalty and the economy

### 7.1 Resources (Built, thin)

| Resource | Comes from | Spent on |
|---|---|---|
| **Coin** | Digging (see 7.4), ransom, later fences and supply runs | Rooms, furniture, doors, traps, hiring, wages |
| **Supplies** | Digging rock and mining ore veins, sorting the Hoard | Furniture, doors, food (1 per meal) |
| **Materials** | Supply runs, digging | Later: upgrades |
| **Blueprints** | Finds, research, runs | Later: unlock traps, doors, rooms |
| **Suspicion** | Lair size, traffic, runs, killings | Not spent; a 0 to 100 threat meter. Later (M6). |

There is **no lamp oil** and no power. Supplies are capped by Hoard furniture (50 plus what you place).

### 7.2 Needs (Built; Recreation Designed)

Each crew member has needs from 0 to 100 that fall over time: **Food** (eat at the Kitchen, 1 Supply), **Rest** (sleep in a bed) and, **Recreation**. A hungry or tired person leaves their job to fix it, and works slower if they cannot (Rest under 30 is 80 percent speed; Food at 0 is 50 percent). The status icon over each Runner shows what they are doing (asleep, eating, hungry, building, digging, tending, walking, idle).

### 7.3 Loyalty: the one happiness stat

Loyalty runs 0 to 100, starts at 50, and moves once a day:

- **Pay:** paid on time +1; late pay costs -2, -4, then -6 as days pass.
- **Care:** fed and rested +1; hungry -2, tired -1; **no bed or no meal found** costs extra.
- **Recreation (Louis's decision):** bored (Recreation under 35) -1; nowhere to unwind -1; a social break +1.
- **Comfort:** hallway decor and benches add a little.

Loyalty is shown only when low (under 40). Under 15 a person may **inform on you** (become a turncoat). The informer flag exists in data; its effect arrives with Suspicion (M6).

### 7.4 The coin trickle (temporary)

Until supply runs exist (M7) there is no real income, so the game gives a **temporary trickle**: **+3 Coin per cell a Runner digs** and **+4 Coin per in-game hour** (the guild tithe). These two numbers are playtest stand-ins, marked TEMPORARY in `economy.json`, and are removed when M7 lands. On top of that, **a fence visits a finished Fence's Hoard at 10:00 and 18:00 and pays 30 Coin** (`economy.json` `fence_visit`, with a line in the feed): a small timed income Louis chose on 2026-12-16 so that M4 to M6 do not run dry. The first-session schedule in `intruders.json` follows section 13: one burglar at minute 25 (day 3, 20:00) and a second at minute 40 (day 5, 08:00); spies and Watch wait in `schedule_later`. The Door tool offers one tier (Normal) and the Trap tool one trap (Net) until the thin slice has been played (`placeable: false` in data). One in-game day is 10 minutes at 1x speed.

### 7.5 Recreation (Built, first version: Crown and Rat, breaks, Loyalty; Rat Pit training and per-piece rates still to come)

A third need, **Recreation**, decays 40 per awake day, with no effect before day 3. Crew take breaks at **The Crown and Rat**: a dice table, the Rat Pit (2 fighters, 6 watchers; also Thug training), a dart lane, an ale barrel (1 Supply per drink, can leave the drinker Tipsy), a puppet booth, a story circle, a mending bench, a quiet lamp niche, and string lanterns. Roles have favourite pieces (a Thug likes the Rat Pit and darts). Using the same piece repeatedly pays less, so crews spread out. The data switch `staff.json.needs.recreation_enabled` is now **on** and the room is unlocked. A bored Runner (under 35, or under 70 when idle) walks to a free place, recovers about 1 point a second until 90, and a break shared with a mate earns the social Loyalty bonus; with no room, the day costs Loyalty (`recreation.md` section 2). Each piece has its own rate (`recreation_per_minute` in `furniture.json`, 40 to 100 a minute), so the ale barrel is the fastest and a lamp niche the slowest. Favourite pieces and the pay-less-for-repeats rule are **Later**. Details: `design/recreation.md`.

---

## 8. Walls, doors and traps

### 8.1 Walls and doors (Built)

You place walls and doors by hand on the **edge** between two cells. Everything has a **tier**, and the tier is the whole story: more cost, more health, more lock, more noise when attacked.

**Doors** (Coin + Supplies, health, lock rating):

| Tier | Cost | Health | Lock | Notes |
|---|---|---|---|---|
| Normal | 12 + 1 | 12 | 10 | Cheap default; pickable |
| Secure | 30 + 3 | 30 | 40 | A time tax; pickable |
| Vault | 90 + 8 | 90 | 100 | Cannot be picked; bait and prize; cannot be sealed |
| Double | 40 + 4 | 20 per leaf | 30 per leaf | Two lanes of traffic |
| Hidden | 40 + 3 | 25 | 20 once found | Invisible to intruders until found; the Watch searches for these |

**Walls** (cost per edge): timber partition 4 + 1 (health 15), brick 10 + 1 (40), reinforced stone 25 + 3 (100), vault wall 60 + 6 (250). Natural rock cannot be broken by intruders.

**Door modes** (per door, with copy and paste): **Auto** (opens for crew, shuts behind), **Open**, **Locked** (crew need a key role) and **Sealed** (barred; nobody uses it until you unseal). A door panel shows tier art, health bar and badges, and a **weakest-link line** tells you the cheapest way an intruder could get through.

**Breaching.** An intruder weighs picking the lock, smashing, ramming, bribing a crew member, slipping in behind your crew, or going round, and takes the cheapest way it can manage. Each way makes noise. A Thug who hears it gets a warning. Runners repair broken walls and doors from the panel.

### 8.2 Traps (Built: bell and net; the rest Designed)

- **Bell tripwire** (alarm) and **net trap** (captures) are built. Traps sit on corridor cells; crew are never harmed. A Runner resets a sprung trap.
- **Designed catalogue:** 12 traps in five groups (Harm, Delay, Alarm, Reroute, Capture) and 6 guardians (mastiffs, rats, eels, bats, the Restless, a Delver doorwarden). Only the first two ship for now.

---

## 9. Intruders, command and combat (Built: first playable raid slice)

### 9.1 Who comes down

Everyone comes through an entrance and walks the **real map in real time** with the same pathfinding as your crew. They only know cells they have seen (**fog of knowledge**): they start knowing the entrance and where their goal is, and explore toward unseen cells. Mazes, dead ends and false rooms work as defence.

| Intruder | Goal | Status |
|---|---|---|
| **Rival burglar** (Gilt Hands) | The Hoard | Built |
| **Gilt-Hands spy** | Maps your layout; goes for the Table; may bribe a sealed door | Built |
| **Watch patrol** of 3 | Searches for hidden doors | Built |
| Search parties and raids | The Table | Designed (M6), come as Suspicion rises |
| Rescue parties | Free captives | Designed (M6) |
| **Visitors** (fences, recruits, informants) | Business with you; they must only see your public route | Designed (M6) |

Every visitor has an in-world reason to come down. There is **no public front.**

### 9.2 Seeing

An intruder is seen in the sight of a Thug, when it trips a trap, or when noisy floors or doors give it away. Unseen ones leave a fading last-known marker. The **event feed**, map pings and the Tab key to jump between alerts replace any report. There is no after-action report: you learn by watching.

### 9.3 Commanding units

- **Select** any unit: click, box-drag with the Select tool, double-click a portrait to select by type, or recall a saved group (Ctrl+1 to 5 saves, 1 to 5 recalls). Up to 40 at once.
- **Right-click** is the smart order: empty floor = Move; an intruder = Attack or Capture (by stance); a door = Seal or Unseal.
- **The command bar** at the bottom shows Move (M), Attack, Guard (G), Patrol (P), Hold (H) and Capture/Kill (C), with a portrait strip showing each unit's Grit and what it is doing (Guarding, Returning). Armed orders show a label and Esc cancels.
- **Guard posts** (flags painted on the map) and **numbered patrol waypoints** (Enter ends a patrol). Idle Thugs man posts on their own. A post stays until you change it and inherits the unit's stance.
- **Any order is temporary.** The unit remembers its job, does the order, then goes back to the job and autopilot. Esc or Auto releases a unit to autopilot at once. Orders work while paused and can be queued with Shift.

### 9.4 Stances and combat

Stances: **Capture** (default: subdue and bind), **Kill** (finish), **Hold** (never chase; blocks a one-tile corridor).

Combat is simple and live. Adjacent enemies roll once a second:
`hit chance = clamp(50 + (my_fight - their_fight) / 2, 10, 90)`, with Grit around 6 to 14, so fights last seconds. Health goes Healthy, Hurt, Downed, then Captured, Dead or Recovered. Intruders have **Nerve** and flee or surrender when it breaks. **Crew are never killed in this version**; a Downed defender recovers on its own. No abilities, formations, cover or facing.

**Balance rule:** a good layout with **zero orders** should beat a typical raid. If orders matter more than layout, lower the defenders' combat numbers, not the traps.

### 9.5 Captives (Built: Ransom, Release; Recruit disabled for now)

A captive needs a Downed intruder, hands to bind and carry, and a free Holding cell. The **prisoner screen** offers Ransom (the first real coin faucet), Recruit (a prisoner becomes a Runner) and Release (stops full cells from deadlocking you). **Designed for M6:** interrogation, double agents, trade, execution, and a rising chance of a rescue party each day someone is held.

---

## 10. Research (Built, first version)

About 18 projects in three branches: **Arcane Lore** (omens, sealed doors, the Saint's secrets, the Restless), **Alchemy** (reagents, sleeping smoke, fire, water) and **Craft** (tools, locks, doors, traps, the survey tool, granite cutting). Tinkers in the Cartographer's Crypt make research points; one project at a time. Each project is one entry in a data file (`assets/data/research.json`) and unlocks rooms, traps, upgrades or tier changes.

**What is playable now.** Build a Cartographer's Crypt (25 Coin a tile), place a Survey Desk in it, train a Runner as a Tinker, open the **Research window** (top bar, or J) and press Start on a project. A Tinker at the desk makes 8 points per 20-second shift while a project runs; costs run from 30 to 220 points. **Live effects:** Echo Listening opens the Watchers' Nook, Forged Papers opens the Long Table, Better Picks and Shoring Frames each make digging 10 percent faster, Lamp Oil Blends makes lamps 25 percent stronger. Three defence projects are now live too: Salves and Poultices (downed crew stand up 50 percent sooner), Trap Engineering (Runners reset traps in half the time) and Master Locks (doors are 25 percent harder to pick). The other projects show what they will do and arrive with their systems (supply runs, Suspicion, new traps, hidden doors).

---

## 11. Watch Suspicion, supply runs and the Ledger

**Suspicion (Designed, M6).** One global 0 to 100 meter (per-district is Later). It rises with lair size, traffic, supply runs and killings, and slowly falls when you lie low. A ladder of Watch responses runs from patrols to search parties to a great raid. Suspicion replaces the old "Heat".

**Supply runs (Designed, M7).** Heists are **cards, not a minigame**: pick a target in one of three districts (six later), pick crew, read one risk number. The crew leave the map for a few minutes and return with coin, materials, blueprints, recruits or bad news. Runs raise Suspicion. A full heist planner is Later and only if playtests ask for it. Fences buy loot at a price formula.

**Progression and the end.**
- Room and furniture upgrades, four depth bands, blueprints and research unlock content.
- **Win:** steal the Crown Ledger. The first version is a three-stage finale: dig to the Counting House Vault and survive the Watch's great raid.
- **Lose:** a raid reaches the Guildmaster's Office, or Coin stays below zero too long and the crew walk out.
- A first win is expected to take 6 to 10 hours.

---

## 12. Interface

- **Top bar:** Coin and Supplies (hover for what comes in and goes out), the clock and speed. Suspicion appears with M6.
- **Tabbed toolbar (Louis, 2026-12-16, menu option C):** tabs by task: **Dig, Rooms, Defence, Crew**. **Select and Remove** sit at the left of the bar for every tab. Selecting a room opens its **furniture menu** (any tool but Dig), with Resize and Delete room beside it. Defence holds Wall, Door and Trap only; **Guard post and Patrol route are Thug commands** on the command bar. The Crew tab opens **Hire & Jobs**, which closes on Esc, on a tab switch and when crew are selected. **Top-down** and **Menu** sit in the top bar; **Esc** cancels the armed tool, then closes the Crew window, then opens the game menu (Resume, Save, Load), which pauses the game. Buttons take keyboard focus with a visible outline. When units are selected, the bar switches to the **command bar** (section 9.3), showing only the commands the selected roles can use.
- **Settings in the game menu (option C):** Menu > Settings holds volume, pan speed, **text size** (0.8x to 1.5x), fullscreen and **key remapping** for the camera, every tool and every crew order (Move, Attack, Guard, Patrol, Hold, Stance), with a Reset keys button. Choices are saved. **Delete room** asks for a second press and shows the refund. The Crew window is narrower (460 px) and keeps the side panels visible on windows 1500 px or wider.
- **Right panel:** whatever is selected: a room breakdown, a door panel, a crew card with Food, Rest, Loyalty and stances, or the prisoner screen.
- **Alerts:** a corner event feed, pings on the map, Tab cycles alerts.
- **Time:** pause (Space), 1x, 2x, 3x (F1 to F3). Auto-pause options are Designed.
- **Keys:** Z select, X dig, T room, F furniture, B wall, N door, I trap, G resize, Del remove, R rotate, F5 spawn a test burglar (testing). WASD or screen edge to pan, wheel to zoom, Q/E to rotate the view, Esc to cancel.
- **Look:** slate panels, soot backgrounds, candle-gold buttons (act on this), verdigris for information, and Watch blue-white **only** for the Watch.
- **Placeholders first.** Icons and models start as placeholder shapes and are replaced by Codex art (section 14).

---

## 13. Pacing: one timeline for the first session

Early systems arrive about every 4 to 5 minutes (digging, rooms, hiring, doors, net), slowing to 8 to 10 minutes later, and **the first instance of anything is safe** (a burglar who cannot win). Times are targets measured in a first session, never timers; each Directive waits for the one before it. **Louis settled the first burglar at about minute 25.**

| Minute | Directive | What the player learns | Notes |
|---|---|---|---|
| 0 | D01 The Silt | Dig an area; the cache gives the first coin and a hidden-door blueprint | New system |
| 4 | D02 A Bed Is a Promise | Paint a Bone Bunks room, place a bunk | New system (rooms, furniture) |
| 8 | D03 The Hearth | Kitchen room and hearth | Reuses D02 |
| 11 | D04 The Chest | Hoard room and chest | Reuses D02 |
| 14 | D05 A Hand at the Table | Hire a Runner and a Thug | New system |
| 17 | D06 One Door, One Mouth | Walls, one door, door modes | New system |
| 21 | D07 The Net | Place a net trap on the burglar's only route | New system |
| **25** | **D08 The Greedy Hand** | **First burglar**: one unarmed thief walks your layout into the net. The Table is never at risk; if he slips the net he flees empty-handed. | Arrives only after the net is armed and a Runner is free to reset it |
| 33 | D09 Say the Word | Select, move, guard, patrol | New system |
| 42 | D10 Light the Way Home | Holding Cells, then choose his fate | New system |
| 50 and later | Open play | Recreation (decided), floors and hallways, then M5 research | One new system per 10 minutes |

Wages and the first payday land at the end of the first in-game day (about minute 10 at 1x). Loyalty icons show only when someone is under 40.

**What this changes.** The earlier Directive sheet put the burglar at minute 47 and the brief put a Watch probe at minute 20 to 26. This table is now the one timeline. The Directive sheet carries the same times (`design/theme-undercroft/opening-directives.md`). Two consequences to watch in playtests: the early systems come fast (a new one every 3 to 4 minutes up to the net), and D05 hires a Thug before the player has seen why it matters. If the pace feels rushed, the fix is to hire the Thug in D09 instead, not to push the burglar later.

**Later content in time order.** Visitors and Suspicion (first fence about minute 45 in a longer session, M6), research (M5), the first supply run (M7), the first search party and a small raid with a safe margin (about minute 60 and after), then debts, factions, the mole hunt, events and the finale.

---

## 14. Plan, status and how we work

### 14.1 Where we are

| Milestone | Goal | Status |
|---|---|---|
| M0 | Studio and Godot set up | Done |
| M1 | Map, camera, selection | Done |
| M2 | Dig and rooms | Done |
| M3 | Crew, pathfinding, jobs | Done |
| M4 | Coin, Supplies, wages, needs, Loyalty | Done (lamp oil since removed) |
| Gate tuning | Rooms and furniture, crew work loop, readability fixes | Done; gate passed after the rooms retest |
| **M4.5** | Intruders and command: burglar, spy, Watch patrol, barriers, traps, Thugs, orders, stances, Holding Cells, command bar | **All 35 stories merged** (PRs 62 to 85). **Louis's raid retest is still open.** |
| M5 | Research | Next, after the retest |
| M6 | Visitors, Suspicion, raids, captive choices | Designed |
| M7 | Supply runs, fences (removes the coin trickle) | Designed |
| M8 | Save and load (JSON, versioned), settings, Windows export | **Save/Load v1 built** (Save and Load buttons): saves the map, rooms with build progress, furniture, walls and doors, dig marks, Coin and Supplies, the clock and crew with their needs. Not yet saved: other jobs in progress, intruders (saving is refused during a raid), orders and training. Settings and the Windows export are next. |
| M9 | Final art, sound, polish, tutorial Directives, six events, the finale | Later |

### 14.2 How we work

- **Louis is the game director.** Claude Code Game Studios runs the work: the creative director holds vision, the technical director holds engine and architecture, the producer holds scope and schedule, and specialists are called only when needed.
- **Phase gates.** Stop at testable points and get Louis's playtest sign-off (KEEP, TUNE or CHANGE) before building far past an untested idea. Combat must never be used to rescue a building loop that is not fun.
- **Art comes from Codex ("Jarvis")** through the `design/asset-requests/` queue. Claude writes code, data and grey placeholder shapes. Art is requested ahead of the code that needs it.
- **Estimates** are shown as relative size (XS to L) or real build minutes, never human-team days.
- **Pull requests** merge automatically once checks pass, unless they add paid services, delete significant work or change the studio framework's rules.
- **Public devlog:** https://louisval1.github.io/Overlord/devlog/. Every playable milestone or notable feature gets a friendly post with pictures, and no personal details, costs or token counts.
- **Polish backlog:** simple item animations (the kitchen hearth fire, a bubbling cauldron) in a later polish pass with an art review.
- **Free tools only.** No paid service without Louis's approval.

### 14.3 Risks

Scope growth is the top risk (M6 and M7 are large and may be split). Next: first-time player overload (one new system per 10 minutes), orders mattering more than layout, wall cut-away readability in 3D, and pathfinding cost with many crew plus intruders.

---

## 15. World and story in brief

Full canon is `design/theme-undercroft/lore-bible.md`. The short version:

- **Varrow** is a canal city where almost everyone owes someone. Its real product is credit. The **Counting House** (seven merchant families) owns the debt, pays the **City Watch** and keeps the **Crown Ledger**. Every cellar has a door nobody remembers building.
- **You** are the Guildmaster, a former child runner of the old guild of **Osric Vale, "Old Candle"**, hanged with most of the guild in the Hanging Winter twenty years ago. You carry a debt and a promise: a candle stub to keep burning until somebody comes back. The Undercroft is that candle.
- **Candle's Law** (Osric's sayings) is the voice of the briefings.
- **Factions:** the Counting House, the City Watch, the **Gilt Hands** (rival young thieves; leader Sabine "Goldfinch" Lorne), the Beggars' Brotherhood, the Smugglers' League, the Temple of the Quiet Lamp, the Collegium of Alchemists, the Drowned Court and the Embassy of Ostrel.
- **Reputation.** You choose by action: the Open Hand (mercy) or the Shut Fist (ruthless). Neither is wrong. It is story-level only and must never become a third bar the player reads.
- **Words to avoid:** modern or futuristic words (heat, HQ, power grid, cameras, intel, tech). Say Suspicion, the lair, the Table, Coin.

## 16. Art direction in brief

Fantasy catacombs: damp vaulted brick, bone niches, dripping wax, rope, canvas, rough timber, small warm candle pools in the dark. Palette: wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive), and Watch light `#CFE3F0` reserved for the Watch so a raid reads at a glance. Crew are low, hooded and rounded; the Watch are tall and straight with plumed helmets and pikes. One scale: a tile is 1 m and a person about 1.8 m. Final models are glTF (`.glb`). The first retro-futuristic room art is obsolete. Details: `design/design-bible.md` section 14 and `design/floor-types-art.md`.

---

## 17. Conflicts, open questions and where the detail lives

### 17.1 Conflicts found and how this document settled them

| Conflict | Settled as |
|---|---|
| `game-brief.md` and `design-bible.md` still list **lamp oil, the Lamp Cistern and dark rooms** | Removed (Louis, 2026-12-16). Lamps are upkeep-free furniture. `m4-economy-and-needs.md` section 5 is history. |
| Bible section 4 says furniture is **auto-placed** and rooms grow with area | Replaced by rooms with hand-placed furniture. |
| Bible and brief say **"Rooms"**, brief lists the Cistern among start rooms | Rooms; start rooms are Table, Bunks, Kitchen, Hoard. |
| Bible section 5 lists **Morale** or a separate mood | **Loyalty is the single happiness stat.** |
| Bible says **doors are cell fittings** and the roadmap names a "hidden" cell flag | Doors and walls are edge **barriers** with tiers; hidden is a door tier (`walls-and-doors.md`). |
| Brief puts the first test at **minute 20 to 26** (a two-man Watch probe) and the Directive sheet at **minute 47** | **Minute 25, one unarmed burglar** (Louis). Section 13. |
| Brief and roadmap describe M3 as "no unit control" and bible A9 says defence is by one-off orders only | Any unit can be ordered at any time and reverts after (Louis). |
| Roadmap M4.5 lists "three intruders, 2 traps, one Holding Cells room" | Built as listed; the roadmap row stays correct. |
| Brief "Features" list still shows M4 and M4.5 unchecked | Out of date; section 14.1 is current. |

### 17.2 Open questions (decide at a card or at the retest)

1. ~~Recreation on or off?~~ **Decided: on.** Louis asked for it.
2. ~~Separate Guard role?~~ **Decided: no.** Thugs (formerly Lookouts) are the only defender role (Louis).
3. **Pacing check at minute 17 to 25.** Louis chose to keep it as is (a new system every 3 to 4 minutes up to the net, burglar at minute 25). Still open until his playtest shows whether it feels rushed.
4. ~~Name clash~~ **Settled:** Corin Teague was renamed **Corin Mabry** (PR 85), so it no longer clashes with Teague Ashby.
5. ~~Thug training place~~ **Decided: the Rat Pit.**
6. **Does the Hallway room block or help the weakest-link line?** Not decided.

### 17.3 Where the detail lives (these now defer to this document)

| File | Holds |
|---|---|
| `design/game-brief.md` | One-page pitch and Louis's original words |
| `design/design-bible.md` | Reasoning, assumptions A1 to A16, tradeoffs |
| `design/theme-undercroft/lore-bible.md` | World, factions, cast, slang, tone |
| `design/theme-undercroft/systems-and-loops.md` | Full formulas, 10 loot tiers, heist and Suspicion maths (Later content) |
| `design/theme-undercroft/dungeon-builder-pass.md`, `live-defence-pass.md` | Traps, guardians, layers, captives |
| `design/theme-undercroft/opening-directives.md`, `crew-voices.md` | The ten Directives, voice sheets and barks |
| `design/zones-and-furniture.md`, `walls-and-doors.md`, `floors-and-hallways.md`, `recreation.md` | Per-feature detail and data keys |
| `design/m3-staff-and-jobs.md`, `m4-economy-and-needs.md`, `m45-intruders-and-command.md`, `gate-tuning.md`, `playtest-gate.md` | Milestone specs and the gate record |
| `production/roadmap.md`, `production/milestones/` | Milestone table, reports and stories |
| `design/theme-options.md` | The five pitches, kept for history only |

**Keeping this document true.** When a decision changes, edit this file first, then the detail file. The designers' rule: if two files disagree, fix the other file.
