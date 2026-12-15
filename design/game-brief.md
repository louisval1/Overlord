# Game Brief: Overlord (working title)

<!-- The one-page brief: the studio's design record at `minimal` rigor.
     The longer reasoning, tradeoffs and assumptions live in design/design-bible.md. -->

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

**Pitch:** Run a secret organisation from a hidden retro-futuristic complex dug beneath a dull municipal utility, and grow it from one cave into a humming underground HQ without the outside world finding out. *(provisional)*

**Genre:** Base-building management sim (strategy/management).

**Controls:** Mouse to select, drag to designate and place; WASD or screen-edge to pan, mouse wheel to zoom, Q/E to rotate the view 90°; Space to pause, 1/2/3 for game speed; Esc to cancel.

**Question:** Is designing and running the base (digging, room layout, staff flowing through it) satisfying on its own before any threat arrives?

**Hooks:** The base sits under a boring public cover front; every visitor is a test of how well the secret is hidden. Heat (outside suspicion) is the pressure that ties world operations to base security. *(provisional)*

## Look and references
- Look: stylised retro-futurism, 1960s–70s "atomic-age" control-room tech: chunky consoles, round porthole screens, riveted bulkheads. Charcoal rock and dark-navy floors, teal light pools from fixtures, warm amber for interactive things and alerts. Bold, readable silhouettes. Placeholder flat shapes first. *(provisional)*
- References: broad inspiration only from base-builder management games; nothing copied.
- View: 2.5D (low-poly 3D) · Camera: orthographic at an isometric angle, pan, zoom and 90° rotation steps.

## First minute
The player starts with a small entry cavern under the cover building, a Command Center and three workers. A directive asks them to dig out space and build a Barracks; they drag a dig area, watch workers carve it, drag a room rectangle, and see staff move in.

## Challenge
Early trouble is economic: funds run low and power demand outgrows the generator (about minute 10). Visitors arrive once Heat rises (about minute 20); a visitor who sees secret rooms raises Heat further. Late game: raids and failed operations.

## Core loop
- Dig and build rooms → staff work them → resources and research come in
- Spend on more rooms, staff and world operations → operations earn funds and intel but raise Heat
- Heat brings visitors and threats → build security → unlock bigger facilities

## Goal & fail state
- Win: complete the organisation's Grand Project (final tier facility). *(provisional)*
- Lose: the base is exposed (Heat hits 100 and a raid reaches the Command Center) or funds stay negative for too long. *(provisional)*

## Features
- [ ] Isometric map with camera and grid selection (M1)
- [ ] Dig, place, validate and remove rooms with costs (M2)
- [ ] Employees with navigation and jobs (M3)
- [ ] Funds, power, supplies and staff needs (M4)
- [ ] Research tree and unlocks (M5)
- [ ] Visitors, Heat and security (M6)
- [ ] Abstract world operations (M7)

## Your systems
- Excavation · in the slice
- Rooms · in the slice
- Employees and jobs · in the slice
- Resources and power · thin stand-in
- Research · later
- Visitors and security · later
- World operations · later
- Progression and unlocks · later

## Keep
-

## Avoid
- Copying characters, artwork, dialogue, maps, branding or distinctive assets from existing games
- Paid APIs, services or commercial assets without approval

## Out of scope
- Multiplayer, free camera rotation or first-person view, direct possession or control of a single unit, tactical combat micro, story cutscenes, mod support, consoles, mobile, procedural world map

## Build order
1. Map, camera, grid selection (prove it reads well)
2. Dig and rooms (prove building is fun)
3. Staff, navigation, jobs
4. Resources, power, needs
5. Research → 6. Visitors and security → 7. World operations → 8. Save/load and export → 9. Polish

---
**Kill condition:** If digging and placing rooms with staff moving in isn't fun by the end of Milestone 3, rethink construction before adding more systems.

**Who it's for / what they feel:** Players who enjoy planning a base and watching it run; the feeling of a clever, secret empire humming under everyone's feet.

**Games you love / don't:** Dungeon Keeper and Evil Genius (the broad base-building management idea; nothing copied).
