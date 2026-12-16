# Game Brief: Overlord (working title) — The Undercroft

> **Current design lives in [the GDD](GDD.md).** If this file disagrees with the GDD, the GDD wins. This file keeps the detail and the history.

<!-- The one-page brief: the studio's design record at `minimal` rigor.
     The longer reasoning, tradeoffs and assumptions live in design/design-bible.md.
     Canonical depth (world, factions, names, numbers): design/theme-undercroft/. -->

## In your words

> I want to create an original strategy management game inspired by the broad gameplay concepts of Dungeon Keeper and Evil Genius.
>
> The player builds and manages an underground headquarters.
>
> The player should be able to:
> - Excavate or designate underground space
> - Build specialized rooms
> - Recruit and manage employees
> - Assign and automate work
> - Manage resources and power
> - Research fictional technology
> - Handle visitors and base security
> - Conduct abstract world operations
> - Progress through unlockable technology and facilities
>
> The game should have an original identity. Do not copy characters, artwork, dialogue, maps, branding or distinctive assets from existing games.
>
> Propose an original stylized retro-futuristic underground headquarters aesthetic. Initial palette: Charcoal, Dark navy, Teal lighting, Warm amber accents. Prioritize readable silhouettes and consistent isometric scale. Use simple placeholder graphics during early development.

*Theme note (2026-12-15): the quote above is kept word for word. The theme is now
**The Undercroft** (fantasy). Read "fictional technology" as **arcane lore, alchemy
and craft**; "power" as **lamp oil**; "abstract world operations" as **supply runs**.
The retro-futuristic look and palette in the quote are replaced by "Look and
references" below.*

**Pitch:** Rebuild a broken thieves' guild in the forgotten catacombs under the canal city of Varrow. Dig, shape and trap a hidden lair, feed it with supply runs, and defend it live when the Watch, spies and rivals come down. *(provisional)*

**Genre:** Dungeon builder (base-building management sim) with live, light-touch defence.

**Controls:** Mouse to select, drag to designate and place, drag with the Select tool to box-select; right-click to order the selected units; WASD or screen-edge to pan, mouse wheel to zoom, Q/E to rotate the view 90°; Space to pause (orders still work while paused), F1/F2/F3 for game speed; Ctrl+1–5 to save a unit group, 1–5 to recall it; Esc to cancel.

**Question:** Is designing and running the lair (digging, room layout, crew flowing through it) satisfying on its own before any threat arrives, and does watching intruders walk it pay that off?

**Hooks:** Building is the main verb: everything else feeds the lair or tests it. There is no public front. The lair is reached through hidden doors in cellars, sewers and crypts, and everyone who comes down has an in-world reason (fences, recruits, informants, rival spies, Watch search parties and raids). You build the trap; when something walks into it, you can send your people to close it. Two pressures: **Watch Suspicion** and crew **Loyalty**. *(provisional)*

## Look and references
- Look: fantasy catacombs. Damp vaulted brick, bone niches, dripping wax, rope, canvas and rough timber; small warm candle pools in the dark. Palette: wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E`, verdigris `#4F8A7B`, candle gold `#E0A84A` (interactive items), and Watch light blue-white `#CFE3F0` reserved for the Watch, so a raid reads at a glance. Crew are low, hooded, rounded shapes; the Watch are tall and straight with plumed helmets and pikes. Placeholder flat shapes first. *(provisional)*
- References: Codex concept art in `/mnt/project-files/undercroft/art/` and the theme plates (`design/asset-requests/AR-009`, `AR-013` to `AR-018`), reference only. Broad inspiration from base-builder management games; nothing copied.
- View: 2.5D (low-poly 3D) · Camera: orthographic at an isometric angle, pan, zoom and 90° rotation steps.

## First minute
You come in by the Merrow Door into a single sealed crypt under the drowned chapel, with the Guildmaster's Table and three Runners. A Directive asks you to dig through the silt; you drag a dig area, watch Runners carve it and break into an old guild cache (coin and a hidden-door blueprint), then drag out the Bone Bunks and see the crew move in.

## Challenge
Early trouble is the rock and the route: brick digs fast, Delver stone slow, and bone niches ask small choices. About minute 11–15 the first supply run teaches that crew who are out are not digging. About minute 25 the first test, one unarmed burglar who cannot win, walks your real layout into a net (Louis, 2026-12-16). Wages, hunger and lamp oil follow from minute 30; Loyalty after the first hour. Later: Watch Suspicion brings search parties and raids, rival burglars go for your Hoard, disguised spies map your tunnels, and low Loyalty creates turncoats.

## Core loop
- Dig and build (rooms, corridors, doors, traps) → crew work the lair on their own
- Digging finds, supply runs and research bring coin, materials and blueprints → build more
- Size, traffic and runs raise Watch Suspicion → visitors, spies, search parties and raids walk the real map, live
- Defend live (the layout does most of the work; you can order any unit) → captives, salvage, lessons → rebuild

## Goal & fail state
- Win: steal the Crown Ledger. The finale is a dig to the Counting House Vault while surviving the Watch's great raid (first version: a 3-stage finale). *(provisional)*
- Lose: a raid reaches the Guildmaster's Table, or coin stays below zero for too long and the crew walk out. *(provisional)*

## Features
- [x] Isometric map with camera and grid selection (M1)
- [x] Dig, place, validate and remove rooms with costs (M2, theme-neutral)
- [x] Crew with navigation and jobs (M3, theme-neutral; real-window playtest pending)
- [ ] Coin, lamp oil, supplies, wages, needs and Loyalty (M4)
- [ ] Live intruders and unit orders: select, order, stances, capture to a Holding cell, doors, bell and net traps (M4.5)
- [ ] Research: Arcane Lore, Alchemy, Craft (M5)
- [ ] Visitors, spies, Watch Suspicion, search parties and raids, captive choices, more traps and guardians (M6)
- [ ] Supply runs (cards: target, crew, risk) and fences (M7)

## Your systems
- Excavation (rock types, finds, hazards) · in the slice
- Rooms, doors and traps · in the slice (rooms now; doors and traps from M4.5)
- Crew and jobs · in the slice
- Coin, lamp oil and Loyalty · thin stand-in
- Intruders and command · M4.5
- Research · later
- Visitors, Suspicion and raids · later
- Supply runs · later
- Progression, depth bands and the Ledger finale · later

## Keep
- One plane with depth bands now; a `level` field on every cell so stacked floors can come later.

## Avoid
- Copying characters, artwork, dialogue, maps, branding or distinctive assets from existing games
- Paid APIs, services or commercial assets without approval
- A public front or cover business; any visitor without an in-world reason to come down
- Modern or futuristic words and things (Heat, HQ, power grid, cameras, intel, tech); see `design/theme-undercroft/lore-bible.md` §11
- Combat that matters more than the layout; gore (a kill is a fall and a dark shroud)

## Out of scope
- Multiplayer, free camera rotation or first-person view, possessing or steering a single unit directly (first-person or WASD control), tactical combat micro beyond select-and-order (no abilities, formations, cover or facing), a full heist planner (supply-run cards only), real stacked levels (later), story cutscenes, mod support, consoles, mobile, procedural world map. Work stays automatic; any unit can be given a one-off order and then goes back to its job.

## Build order
1. Map, camera, grid selection (prove it reads well)
2. Dig and rooms (prove building is fun)
3. Crew, navigation, jobs
4. Coin, lamp oil, needs, Loyalty → 4.5 Intruders and command
5. Research → 6. Visitors, Suspicion, raids, captives → 7. Supply runs and fences → 8. Save/load and export → 9. Polish and the Ledger finale

---
**Kill condition:** If digging and placing rooms with crew moving in isn't fun by the end of Milestone 3, rethink construction before adding more systems. Combat (M4.5) must not be used to rescue a building loop that isn't fun.

**Who it's for / what they feel:** Players who enjoy planning a lair and watching it run; the feeling of a clever, secret empire humming under everyone's feet.

**Games you love / don't:** Dungeon Keeper and Evil Genius (the broad base-building management idea; nothing copied).
