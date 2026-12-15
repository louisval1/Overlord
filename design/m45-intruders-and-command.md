# Milestone 4.5 spec: intruders and command

Status: DRAFT for Louis. FROZEN until Louis signs the playtest gate (`design/playtest-gate.md` section 3); written so work can start the day he does. Rigor minimal: this page replaces a GDD. Sources: `design/theme-undercroft/live-defence-pass.md` (sections 1 to 5, 7; the status note there wins over its muster model), `dungeon-builder-pass.md` 2.4 to 2.6, roadmap row 4.5, `design/m4-economy-and-needs.md`, `design/m3-staff-and-jobs.md`, zones draft (`/tmp/ref/zones-and-furniture.md`, pending after the gate). Every number below is a starting value in data, never in code. Time: 10 ticks per second, 1 day = 6000 ticks (`sim.json`).

**Done when:** a burglar walks your layout, you see it, you box-select two Lookouts, they net or cudgel it and carry it to a cell, you pick Ransom on the prisoner screen, and both Lookouts walk back to their jobs on their own. A layout with traps and zero orders should still stop a lone burglar most of the time.

## 1. Louis's decisions (final, restated)

Fully live; intruders walk the real tunnels; no after-action report; any unit can be selected and ordered (move, attack, capture, guard, seal door), then reverts to its previous job and autopilot; stances capture/kill/hold; combat is simple real-time rolls; capture needs a holding cell zone; one plane with a `level` field per cell; supply runs are M7.

## 2. Scope

**In (M4.5):** 3 intruder types (rival burglar, Gilt-Hands spy, Watch patrol of 3); 2 traps (bell tripwire, net trap); hand-placed **barriers** on cell edges: 5 door tiers (normal, secure, vault, double, hidden) with the sealed ("barred") state, and 4 built wall tiers plus natural rock (section 5a); a breach rules table (pick, bash, ram, bribe, bypass) per intruder type; selection (click, box, Ctrl+1 to 5 groups) and 5 orders; stances; combat rolls; Downed, bound, carried and captive states; Holding Cells zone; prisoner screen with 3 outcomes; alerts and event feed; the Lookout role goes live.

**Intruder knowledge (Louis, 2026-12-15): fog.** Intruders know only cells they have seen. They start knowing the entrance cell and their goal's room (burglar: where loot is; spy: the Table; Watch: where a hidden door may be), see a radius of `intruders.json.sight_radius` cells with line of sight, remember what they saw, and explore toward the nearest unseen frontier when their route is unknown. Mazes, dead ends and false rooms now work as defence. Cost: one medium story (M45-S05b: known-cell map, frontier exploration, tests).

**Out:** after-action report; Suspicion (M6; M4.5 only logs the deltas, section 9); arrivals driven by Suspicion and the Door Book (M6; M4.5 uses a fixed schedule); interrogation, double agent, trade, execute, rescue parties; guardians; more than 2 traps; supply-run cards (M7); stacked levels.

**Prisoner outcomes, first version: Ransom, Recruit, Release.** Ransom is the first real coin faucet (M4 has none) and proves captive to economy. Recruit proves captive to roster (a prisoner becomes a hired Runner). Release is the free exit that stops full cells from deadlocking the player, and it feeds the later Suspicion rule. Execute is trivial but depends on Suspicion to mean anything, so it is the first cut-in (XS, section 12). Interrogation needs the Fixer (not live); double agent needs spies plus the Fixer; trade needs factions: all M6.

## 3. Units and states

Everyone (crew and intruders) is a **Combatant** with: `grit` (health), `fight` (skill), `nerve` (intruders only), `health_state`. Health ladder: Healthy, Hurt (Grit at or under 50 percent), Downed (Grit 0), then Captured, Dead (intruders only) or Recovered. Defenders are never killed in M4.5 (tone, scope): Downed defenders recover after `downed_recover_seconds` with 50 percent Grit and go back to autopilot.

**Unit modes** (plain data on `StaffMember`, in addition to idle, walking, working, seeking): `ordered`, `engaged`, `carrying`, `downed`. Intruder modes: `entering`, `seeking_goal`, `searching`, `fleeing`, `leaving`, `downed`, `bound`, `captive`, `dead`.

**Defender stats** (`staff.json.roles.<id>.combat`): Runner grit 6, fight 30, weapon cudgel 2, default stance hold. Lookout grit 10, fight 55, cudgel 2, default stance capture; Lookout becomes `live: true`, wage 6 (already set), hired from the Table like Runners. Tinker, Cutpurse, Fixer stay off.

**Intruders** (`intruders.json.types`):

| Type | Grit | Fight | Nerve | Speed (cells/s) | Goal (fallback) | Leaves when | Ransom | Recruit |
|---|---|---|---|---|---|---|---|---|
| Rival burglar | 8 | 40 | 40 | 2.0 | Nearest Fence's Hoard cell (any loose room cell) | Full sack after 10 s at the goal, Nerve under 20, or Downed and unbound | 60 Coin | yes, Loyalty 30 |
| Gilt-Hands spy | 6 | 35 | 50 | 2.4 | Guildmaster's Table cell (visit 5 s), then leave | Goal done, 180 s, or Nerve under 20 | 120 Coin | no |
| Watch patrol (3 Watchmen) | 10 | 55 | 60 | 1.8 | Nearest hidden door cell; search it (section 5); else the Table | Found a door, 240 s, or the whole patrol Downed or fled | none (at war) | yes, Loyalty 30 |

Intruders use a **second `NavGrid`** over an `IntruderWalkability` (the crew `Walkability` plus barrier states and breach costs, section 5a), so one A* grid per faction and no per-agent costs. Repath to a moving target every 5 ticks. Everything is level 0; any record carrying `level` asserts 0 (one plane, field reserved).

## 4. Combat (simple real-time rolls)

Two hostile combatants within Manhattan distance 1 each roll once per second (`combat.roll_interval_seconds`, 1):

`hit_chance = clamp(50 + (my_fight - their_fight) / 2, 10, 90)` percent; on a hit, `their_grit -= weapon_damage` (cudgel 2, knife 2, Watch sword 3).

Worked example: Lookout (55) vs burglar (L): Lookout hits 57.5 percent for 2, so the burglar (Grit 8) lasts about 7 s alone, about 3.5 s against two Lookouts. The burglar hits the Lookout 42.5 percent for 2: a Lookout (Grit 10) lasts about 12 s. Two Runners (30) vs the burglar: Runners hit 45 percent; the burglar wins a 1v1 against a Runner, which is the intended "send Lookouts, not diggers".

**What Downed does** (rolled once, at Grit 0, by the stance of the finishing blow):
- Capture stance: 90 percent Downed alive, else Dead. Kill stance: 15 percent alive. Net trap: 100 percent alive (Netted). `combat.alive_chance` per source.
- A Downed intruder not bound within `downed_recover_seconds` (60) stands up with Grit 3 and Nerve 10 and flees.

**Nerve** (intruders): start per type; -15 on first becoming Hurt, -10 when an ally is Downed, -10 when a trap fires on it, -5 per extra hostile within 3 cells. At Nerve 20 or less: `fleeing` toward the entrance, ignoring goals (a fleeing intruder still fights if cornered, i.e. no free path). Escape via the entrance removes it; event "escaped".

**Bind and carry:** an adjacent defender in capture stance spends `bind_seconds` (3) on a Downed intruder, who becomes `bound`; the defender then carries it to the nearest free cell slot at `carry_speed_mult` (0.5) of move speed; two carriers (both selected on the same capture order) move at 1.0. Placing a captive in a slot sets `captive`. The carrier then returns to its job.

## 5. Traps, doors, entrance

**Traps** are placed on a built **corridor cell** (not inside a room) with a new tool; stored in the cell's existing `fittings` field (M4-S02) plus runtime state in `TrapRegistry`. **Doors and walls are not cell fittings any more:** they live on cell edges in a `BarrierRegistry` and have their own tool and tiers (section 5a). Crew are never harmed by traps (they know the safe line).

| Piece | Cost | Behaviour | Reset |
|---|---|---|---|
| Bell tripwire | 15 Coin + 1 Supplies | First intruder crossing raises an amber alert and marks the intruder seen for 30 s | none (rings every time; 10 s re-arm) |
| Net trap | 40 Coin + 2 Supplies | First intruder to enter is Netted: cannot move for 8 s, 100 percent alive if Downed while netted, Nerve -10; intruders that see it fire avoid the cell if another route exists | A Runner `reset_trap` job, 5 s, priority below building |
| Barred door (now the **sealed state**, not a tier) | no own cost | Any sealable door can be barred by a unit's `seal` order (3 s): intruders cannot pick it, only bash or bribe through; unseal 1 s | Crew unseal with a click |
| Hidden door (now the **hidden tier**) | 40 Coin + 3 Supplies | Intruder navgrid treats it as wall until Found. Search: 8 s adjacent, `p_found` 60 percent per attempt, Watch patrol searches doors on purpose. Once Found it is a plain exposed door (lock 20, 25 HP) | n/a |

Removal refunds as for rooms (100 percent unbuilt, 50 percent built). Ghost is placed up front and built by a Runner job like a room tile. Reconciliation with the old spec: the "barred door" row became the sealed state of the normal door (25 Coin + 2 Supplies is now the normal door at 12 + 1, because the seal no longer needs its own piece); the old "intruders open it in 2 s" is now the pick roll in section 5a; the old "bash a sealed door for 12 s" is now the HP formula (a sealed normal door is 22 HP).

**Entrance and arrivals:** the map has one `entrance_cell` (new key in the map data, fallback the walkable cell farthest by path from the Table). `intruders.json.schedule` is a fixed list (day, hour, type, count): burglar day 2 hour 8, spy day 3 hour 14, Watch patrol day 5 hour 10. Debug keys F5 to F7 spawn each type for playtests. M6 replaces the schedule.

## 5a. Walls, doors and breaching (Louis, 2026-12-15)

**The idea in plain words.** You, not the game, decide where walls and doors go. Each piece comes in tiers: a better tier costs more and takes longer to build, but it holds longer against a burglar, is harder to pick, and may make less (or more) noise when someone breaks it. Intruders do not just walk through a door: they weigh their options (pick the lock, smash it, ram it, bribe someone, or go round another way) and take the cheapest one they can manage. So your layout decides how long a thief needs, how loud it is, and whether a Lookout hears it in time.

### 5a.1 Where pieces go

- A **barrier** sits on a **cell edge**: the line between two neighbouring floor cells (art is edge-based: AR-030 doors span one 1 m edge). Stored in a new `BarrierRegistry` as `{cell_a, cell_b, kind (wall or door), tier, state, hp}` (plain records, M8-saveable). Doors are not cell `fittings` any more and the old cell `hidden` flag is retired; hidden is a door tier.
- **Natural rock** is not a barrier you place: it is any cell you have not dug (soft rock, hard rock, bedrock from AR-026). M2 digging stays as it is. Intruders never dig, so natural rock is a perfect wall to them; only crew open it.
- A barrier may only go on an edge where **both cells are dug floor** (built or not). An edge with rock on one side is already a wall: the tool shows a red ghost with the reason "Already rock".
- **Zones are not walls.** Painting a zone gives floor and furniture space, no blocking edge. The AR-025 zone walls become decoration only where you place a wall (see AR-045). Removing a zone **never removes barriers** and never refunds them; they belong to the map, not the zone. Barriers on the zone edge simply keep working, and you remove them with the remove tool (100 percent refund unbuilt, 50 percent built).
- **Build:** pay up front, ghost appears, a Runner builds it as a `build` job of `build_seconds` from the adjacent cell. A ghost does not block anyone until built. An edge you cannot reach (fully enclosed) shows "No route for a builder" and waits.
- **Upgrade or replace in place:** placing a different tier on an existing barrier pays `new_cost - old_cost` when it is a higher tier of the same kind, and pays full new cost with a 50 percent refund of the old when it is lower or a different kind (wall to door). The old piece keeps working until the new one is built, so there is never an open gap during an upgrade.
- **Double door:** a drag across two parallel edges in a line (a 2-wide opening). Both edges must be free or hold a wall. It is one piece with two **leaves**; each leaf has its own HP and lock.
- **Hidden door:** goes on an edge between floor cells; to an intruder it is a wall until Found. It is visible to you with a faint marker (never hidden from the player).
- A placement that would cut crew off from the Table or a built zone (counting open doors as passable) shows a **warning** but is allowed.

### 5a.2 The tiers (starting values, all in `defences.json`)

Seconds at 10 ticks per second. Noise is a **radius in cells** (how far the sound carries). `blocks` is what the closed piece stops: M move, S sight, N noise (a piece that blocks noise halves the radius of sounds made on the far side; only vault and reinforced pieces do).

**Doors** (`defences.json.doors.<tier>`):

| Tier | What it is | Cost (Coin + Supplies) | Build s | HP | Lock | Pickable | Noise pick / bash | Visible to intruders | Sealable | Crew speed | Blocks |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `normal` | Plain timber door; the cheap default (the old "barred door", whose bar is now the sealed state) | 12 + 1 | 4 | 12 | 10 | yes | 1 / 6 | yes | yes | 1.0 | M, S |
| `secure` | Iron-banded door with a good lock | 30 + 3 | 8 | 30 | 40 | yes | 2 / 8 | yes | yes | 0.8 | M, S |
| `vault` | Riveted iron slab with bolts; cannot be picked, only smashed or rammed. Announces "something valuable is behind here" | 90 + 8 | 16 | 90 | 100 | no | n/a / 12 | yes (and a bait, see 5a.6) | no | 0.5 | M, S, N |
| `double` | Two-leaf door in a 2-wide opening; two lanes of traffic, each leaf separate | 40 + 4 | 8 | 20 per leaf | 30 per leaf | yes | 1 / 7 | yes | yes (both leaves) | 1.0, 2 lanes | M, S |
| `hidden` | A wall to anyone who has not Found it (the old hidden door) | 40 + 3 | 6 | 25 | 20 once Found | yes once Found | 1 / 6 | **no** until Found | no | 0.7 | M, S |

**Walls** (`defences.json.walls.<tier>`):

| Tier | Built by | Cost (Coin + Supplies) per edge | Build s | HP | Bash noise | Intruder can breach | Blocks |
|---|---|---|---|---|---|---|---|
| `rough_rock` | Nature (undug rock) | n/a | n/a | not breakable by intruders | n/a | never | M, S, N |
| `timber_partition` | Player | 4 + 1 | 2 | 15 | 7 | bash | M, S |
| `brick_wall` | Player | 10 + 1 | 4 | 40 | 9 | bash | M, S |
| `reinforced_stone` | Player | 25 + 3 | 8 | 100 | 11 | bash, ram | M, S, N |
| `vault_wall` | Player | 60 + 6 | 14 | 250 | 14 | ram only in practice | M, S, N |

Shared door values (`defences.json.seal` and `.states`): seal 3 s, unseal 1 s, a barred door gains `seal_bonus_hp` 10 and **cannot be picked**; broken door passes everyone at speed 1.0; rubble wall passes everyone at speed 0.5; repair jobs in 5a.5.

**Weakest link rule:** a layout is only as strong as its cheapest piece on the cheapest route. A vault door in a timber wall is a timber wall.

### 5a.3 Who can do what (per intruder type, `defences.json.breach.types.<type_id>`)

| Type | `pick_skill` | `bash_power` (HP/s per attacker) | `ram_power` per unit | `ram_min_units` | `max_attackers` | Bribe | `give_up_breach_seconds` | `noise_weight` (s per radius cell) |
|---|---|---|---|---|---|---|---|---|
| Rival burglar | 40 | 0.8 | 0 | n/a | 1 | no | 45 | 1.5 (hates noise) |
| Gilt-Hands spy | 50 | 0 (never smashes) | 0 | n/a | 1 | yes (sealed doors only) | 60 | 3.0 |
| Watch patrol (3) | 0 | 1.5 | 4 | 2 | 2 | no | 120 | 0 (does not care) |

Everyone else (crew, captives) is in 5a.7. Crew pass every closed door and every wall tier's gap (rubble); crew do **not** pass a sealed door or an intact wall.

### 5a.4 Formulas

Variables: `L` = lock rating, `HP` = current barrier HP, `skill` = `pick_skill`, `P` = pick chance, `T_a` = `pick_attempt_seconds` (3).

- **Pick chance per attempt** (percent): `P = clamp(100 - L + (skill - 40) * 0.5, 5, 95)`; 0 if not pickable, sealed, or `skill` is 0. Each attempt takes `T_a` seconds. Expected time: `T_pick = T_a / (P / 100)`. A failed attempt makes a rattle of radius `pick_fail_noise_radius` (2).
- **Bash time:** `T_bash = HP_effective / (bash_power * min(units_present, max_attackers))`, where `HP_effective = HP + seal_bonus_hp` if barred. Bashing damages the barrier as it goes (HP drops live; damage stays if the intruder is driven off).
- **Ram time:** needs `ram_min_units` adjacent: `T_ram = ram_setup_seconds (6) + HP_effective / (ram_power * min(units_present, max_attackers))`. Ram noise radius = bash noise + 4.
- **Bribe:** only on a sealed door, needs a crew member within `bribe_needs_crew_within` (6) cells of the door on the far side; `bribe_attempt_seconds` 4, chance `bribe_chance_by_tier` (normal 30, secure 20, double 20 percent), up to `bribe_attempts` (2). Success unseals the door, no noise, event feed "A door was unbarred" (amber, no position of the spy); the bribed crew member loses `bribe_loyalty_hit` (2) Loyalty. Failure: amber alert and the spy is marked seen for 30 s.
- **Method choice:** for each allowed method the intruder computes `cost = T_method + noise_weight * noise_radius`. It uses the lowest `cost` whose `T_method` is at most `give_up_breach_seconds`. A route's path cost (seconds) adds the cost of every barrier on it to the walk time, so **bypass** is simply "another route with a lower total cost". If every route to the goal exceeds the limit the intruder **gives up** and leaves (event "gave up"), which stops a total wall-off from deadlocking a scheduled arrival.
- **Heard:** at the moment a bash, ram or failed pick starts, and every 5 s while it continues, any awake crew within the noise radius (Manhattan) triggers an amber ping at that cell. Nobody in range: silence (and the intruder is not shown; fog still applies). Picking raises a ping only if crew are within radius 1 (or 2 on a fail).
- **Damage and states:** `hp` shown 0 to max. Under 50 percent: `damaged` (tint). At 0: door `broken`, wall `rubble`.

### 5a.5 Breach rules table (starting values)

Time is seconds for the whole breach at the starting numbers above; "chance" is per attempt; "alert" says whether a crew member in radius gets a ping. Rows marked **give up** are over that type's limit and the intruder tries another route or leaves.

| Barrier | Rival burglar | Gilt-Hands spy | Watch patrol (3) |
|---|---|---|---|
| Normal door | pick, 3.3 s, 90 percent, noise 1, alert only if crew adjacent | pick, 3.2 s, 95 percent, noise 1, no alert | bash, 4.0 s, 100 percent, noise 6, alert |
| Secure door | pick, 5.0 s, 60 percent, noise 2, alert only if crew within 2 | pick, 4.6 s, 65 percent, noise 2, no alert | bash, 10.0 s, noise 8, alert |
| Vault door | give up (bash 112 s) | bypass or give up | ram, 17.3 s, noise 16, alert |
| Double door (one leaf) | pick, 4.3 s, 70 percent, noise 1, alert only if adjacent | pick, 4.0 s, 75 percent, noise 1, no alert | bash, 6.7 s, noise 7, alert |
| Hidden door, unfound | wall: bypass | wall: bypass | search 8 s adjacent, 60 percent, then see exposed row |
| Hidden door, Found | pick, 3.8 s, 80 percent, noise 1 | pick, 3.5 s, 85 percent, noise 1, no alert | bash, 8.3 s, noise 6, alert |
| Barred normal door (22 HP) | bash, 27.5 s, noise 6, alert | bribe, 4 s per try, 30 percent, silent unless it fails | bash, 7.3 s, noise 6, alert |
| Barred secure door (40 HP) | give up (bash 50 s) | bribe, 4 s per try, 20 percent | bash, 13.3 s, noise 8, alert |
| Barred double door (30 HP per leaf) | bash, 37.5 s, noise 7, alert | bribe, 4 s per try, 20 percent | bash, 10.0 s, noise 7, alert |
| Timber partition | bash, 18.8 s, noise 7, alert | bypass | bash, 5.0 s, noise 7, alert |
| Brick wall | give up (bash 50 s) | bypass | bash, 13.3 s, noise 9, alert |
| Reinforced stone | give up | bypass | ram, 18.5 s, noise 15, alert |
| Vault wall | give up | bypass | ram, 37.3 s, noise 18, alert |
| Natural rock | never | never | never |

Read it as design guidance: a normal door costs a burglar about 3 seconds and nobody hears it, so doors alone are a speed bump; a **secure door** is mainly a time tax; the **vault door** shuts out thieves entirely and only a Watch patrol with enough people gets in, loudly. Your response time (a Lookout noticing and walking over, about 10 to 15 s in a compact layout) is what the tiers are tuned against.

**Repair jobs:** broken doors and rubble walls make a `repair_barrier` job for a Runner (below build priority, `repair_seconds` 6 for doors and 8 for walls, `repair_cost_fraction` 0.4 of the tier cost, Supplies first). A damaged (not broken) barrier regains HP only through the same job (6 s, 0.2 of cost). Unrepaired broken pieces keep passing everyone.

### 5a.6 Fog, bait and layout design

- **Intruders must see a door to try it.** A barrier joins an intruder's known cells only when it falls inside the intruder's sight radius with line of sight (S03b/S05b). A closed door blocks sight, so an intruder sees the face of a door but never what is behind it. A hidden door looks like wall until Found. Natural rock is "known wall" the moment it is seen, so it is never tried.
- **Vault doors are bait.** The first time a burglar sees a vault door, the room behind it becomes a **probable goal** (`vault_hint` in `intruders.json`), so it tries that room before exploring elsewhere. A spy ignores the hint unless the Table location is unknown. Use a vault door to draw a thief into a long, trapped approach, or accept that it will give up (burglar limit 45 s) after a noisy look.
- **How this shapes a dungeon:** (1) **Chokepoints:** put a door where all routes meet and the breach time is your reaction window. (2) **Layers:** normal door, then secure door, then vault door multiplies the time (a burglar who gives up on layer two never reaches layer three). (3) **Weakest link:** a vault door set in a timber partition is a decoy, and also a trap for your own planning, so the placement warning shows the weakest piece on the route. (4) **Double doors** for corridors that crew use a lot (two lanes, speed 1.0) at the cost of lower HP per leaf. (5) **Hidden doors** make secret loops and shortcuts only crew know; the Watch searches for them on purpose.
- **Noise needs ears:** Lookouts and crew near a barrier are what turn a bash into a ping; a vault wall in an empty corner is silent. That is what makes placing a Lookout post next to your best door a real decision.

### 5a.7 Crew, captives and edge cases

- **Crew passage:** all roles pass every door tier and the gap in rubble, at the tier's `crew_speed_mult`; carried captives move at the carrier's speed times the multiplier. Keys and roles are not used in M4.5 (`doors.<tier>.crew_roles` exists in data, default all, for a later key or clearance rule). **Crew cannot pass a sealed door or an intact wall.**
- **Locked-in crew:** if a seal leaves crew with no route to their job, after `stuck_seconds` (10) they release the job and an amber "Trapped" alert shows; you unseal with one click (1 s). Crew never unseal on their own in M4.5 (open question 1).
- **A captive escaping** (holding cell escape roll) becomes a fleeing intruder on the intruder grid with `pick_skill` 0 and half `bash_power` (tools confiscated), so a loose captive meets your doors as an intruder does; red "escaping" alert as already in section 8. The `cell_door` furniture is separate from these tiers.
- **Double door:** one leaf opened or broken gives a lane (one unit abreast); the other leaf stays closed until it too is picked or broken. Seal, unseal, remove, upgrade and repair act on both leaves; sealing is refused while a leaf is broken ("Repair first").
- **Broken and rubble:** a bashed door becomes `broken` (open, no lock, no seal); a broken wall becomes `rubble` (walkable at half speed, blocks sight no more). Both stay until repaired. Fire is not in M4.5, so there is no burned state; the art keeps no burned variant.
- **Seal while an intruder is mid-pick:** the pick fails ("barred" interrupts it); the intruder re-plans.
- **Two intruders at one door:** `max_attackers` caps combined bash; pickers queue one at a time; the first to pick opens it for the whole party (a door picked open stays open for the party walking through, then closes behind them).
- **Blocking every route to the entrance:** intruders give up after `give_up_breach_seconds`; this is **degenerate** (a full vault-wall ring costs a lot but stops all burglars) and is accepted for M4.5 because the cost scales with perimeter and the Watch rams in. M6 Suspicion escalation is the real answer.
- **Digging next to barriers** is unaffected; digging a cell removes rock edges, so a wall you placed beside it simply stays an edge.
- **Remove a barrier under an intruder:** the intruder keeps its cell and continues; no special case.

**Open questions for Louis:** (1) should crew auto-unseal when trapped (default no); (2) keep the double door and vault wall in the first pass or cut them (cut list); (3) do zone edges auto-get a free thin wall (default no: only hand-placed blocks).

## 6. Sight, alerts, event feed (no report)

An intruder is **seen** when within 6 cells of an awake Lookout, within 3 cells of any other crew, standing on a lit room cell, or when a trap fires on it. Seen intruders are always drawn; an unseen one leaves a **last-known marker** that fades over 30 s. First sighting of each intruder raises an **amber ping** (ring on the map); a breach noise heard by crew (section 5a.4) also raises an amber ping at the barrier, without showing the intruder; red pings: Table cell threatened, captive escaping, no free cell for a captive.

**Event feed:** a corner list, newest first, max 6 visible, 12 s fade (`command.json.feed`); click a line to jump the camera to its cell; Tab cycles active alerts. Entries are plain records `{tick, kind, cell, text}` (M8-saveable). Optional auto-pause on first sight (default off). No report screen.

## 7. Selection and orders

- **Selection:** click; drag box with the Select tool (picks all crew units inside, any role, plus nothing else); Ctrl+1 to 5 saves a group, 1 to 5 recalls it, a second press jumps the camera. Selection max 40.
- **Right-click** with a selection is the smart order: empty floor = Move; intruder = Attack (kill) or Capture (by the unit's stance); door = Seal or Unseal; Guard is a button or G plus click (stand there, engage within `engage_radius` 4, leash 8). Orders queue with Shift. Every order works while paused.
- **Order rule:** the unit releases its job (remembering it as `resume_job_id`), executes the queue, then, if the job is still open, reclaims it; otherwise normal selection. Orders override need seeking; needs resume afterwards (existing retry). Crew on an order do not get hungry-stalled (needs keep decaying).
- **Stances** (Capture, Kill, Hold) are per unit, set with 3 buttons on the selection card. Hold fights only adjacent attackers; Capture and Kill chase within the engage radius and leash.

## 8. Holding cells and prisoners

**Holding Cells is a zone type** (rooms.json, `holding_cells`, min 2x2, 5 Coin per tile per the zones draft), furniture from `furniture.json`:

| Piece | Size | Cost | Adds |
|---|---|---|---|
| `cell_door` (required, 1) | 1x1 | 20 + 2 | the zone works; captives cannot leave |
| `cot` | 1x2 | 20 + 2 | +1 slot, 0 percent escape |
| `shackle_post` | 1x1 | 10 + 1 | +1 slot, 10 percent escape per hour |
| `interrogation_chair` | 1x1 | 5 + 0 | looks only (M6 hook) |

Captives in a cell with no free slot are tied where they fell and slip free at 10 percent per hour with a red alert. Slot count is derived from built furniture, the same way beds will be.

**Prisoner screen:** click a Holding Cells zone: list of captives (portrait frame, type, Grit, days held). Buttons are enabled from the type table: Ransom pays coin and removes the captive (faction-at-war types have none); Recruit (Loyalty 30, needs a free roster slot and Table built; hire fee not charged); Release (leaves via the entrance, no payoff). One decision per captive, no timer in M4.5 (rescue parties are M6).

## 9. Suspicion and Loyalty links

Suspicion does not exist before M6. M4.5 writes each event's intended delta into a plain `suspicion_log` (kind, amount, tick) from `command.json.suspicion_deltas` (Watch killed +8 and capture +2 per day held, burglar or spy killed +2, ransom +4, release of a Watchman -4) and does nothing with it; M6 consumes it. Loyalty is live: a Runner or Lookout within 6 cells of a kill gets `-1` (`loyalty.json` addition `kill_witness`); Recruit starts the new hire at 30.

## 10. Data files (all new unless marked)

`combat.json` (roll interval, hit-chance base and clamp, damage per weapon, alive chances, downed recover, bind and carry values, nerve deltas and thresholds, engage radius, leash). `intruders.json` (types table above, schedule, entrance fallback, sight values). `defences.json` (traps, plus barriers: `doors.<tier>` and `walls.<tier>` with `cost_coin`, `cost_supplies`, `build_seconds`, `hp`, `lock_rating`, `pickable`, `noise_pick_radius`, `noise_bash_radius`, `hidden`, `sealable`, `crew_speed_mult`, `lanes`, `blocks`, `crew_roles`, `model_path` per state; `seal` {`seconds`, `unseal_seconds`, `bonus_hp`}; `search` {`seconds`, `p_found`}; `breach` {`pick_attempt_seconds`, `pick_chance_base`, `pick_skill_slope`, `pick_chance_min`, `pick_chance_max`, `pick_fail_noise_radius`, `ram_setup_seconds`, `ram_noise_bonus`, `bribe_attempt_seconds`, `bribe_attempts`, `bribe_needs_crew_within`, `bribe_loyalty_hit`, `bribe_chance_by_tier`, `heard_repeat_seconds`, `stuck_seconds`, `repair_seconds_door`, `repair_seconds_wall`, `repair_cost_fraction`, `rubble_speed_mult`, `types.<type_id>` {`pick_skill`, `bash_power`, `ram_power`, `ram_min_units`, `max_attackers`, `can_bribe`, `give_up_breach_seconds`, `noise_weight`}); `intruders.json` adds `vault_hint`). `holding.json` (zone id, slot sources, escape rates, outcomes: ransom amounts, recruit loyalty). `command.json` (selection max, group count, feed size and fade, ping colours, suspicion_deltas, order texts). Extend `staff.json` (combat block per role, Lookout live), `rooms.json` (holding_cells), `hud.json` (labels), `InputSetup` (see risk 2). Each file gets a `_doc` string like the existing ones, and a loader class with fallback on error (`DataFile` pattern).

## 11. Dependencies on the zones work

| Needs zones first | Fallback if zones slips |
|---|---|
| Holding Cells as a zone with furniture, capacity from built cots and posts, `cell_door` required, furniture palette and panel UI (zones stories 1 to 3 and 7) | Add `holding_cells` as a fixed room type with `tiles_per_slot` 2 like Bone Bunks (slots = floor(tiles / 2)), no furniture. Story S10 shrinks one size step, plus a later rewrite onto furniture (S). Art stays valid: the floor and furniture assets are pre-built for the zone. |

Everything else (barriers, traps, units, orders, combat, feed, prisoner screen) is independent of zones. If M4.5 starts before zones land, S10 is scheduled last in its lane. Trap placement uses the existing place-tool pattern; barrier placement is an edge-snapping variant of it (S03a), not the furniture tool. Barriers are owned by the map, so zone removal never touches them (section 5a.1) and the zones work needs no change; the AR-025 zone walls stay as decoration.

## 12. Estimate, risks, cut list

Size: 19 stories (the barrier work added S03a, S03b and S03c) in `production/milestones/m45-stories.md`, sized XS to L (relative effort, not calendar time). Claude builds a story in hours, so the real limit is playtest and tuning rounds, not typing. The roadmap said "roughly one milestone".

**Risks:** (1) orders mattering more than layout: tune defender combat numbers down first, not traps. (2) Input conflicts: `1` to `4` are tool keys today and right-click is bound to `cancel` and room removal; groups need `1` to `5`. (3) `StaffController` is single-class and grows: keep orders and fights in new classes called from `_step`, do not inline. (4) First-time overload: ship burglar first (S05 order), unlock spy and Watch behind the schedule. (5) Pathing cost with moving targets: budget mean tick under 2 ms with 20 crew and 10 intruders (logged, as in M4-S08). (6) Art lag: placeholders (capsules, coloured slabs) until AR-027, AR-029, AR-030 (doors), AR-045 (door and wall tiers), AR-031 and AR-040 to AR-044 land. (7) Barrier balance: if one wall tier stops every burglar, nothing else matters; tune `give_up_breach_seconds` and wall HP first, and check that a layout of only timber and normal doors still loses to a determined burglar. (8) Edge picking in the isometric view is fiddly: snap to the nearest edge, highlight it before the click, and test at all 4 rotations. (9) Weakest-link surprise: players will put a vault door in a timber wall; the placement warning and the breach tooltip must name the weakest piece on the route. (10) Turtling (section 5a.7) is accepted for M4.5 and revisited with M6 Suspicion.

**Cut list, in order (cuts roughly a quarter of the work):** (a) Gilt-Hands spy and the bribe method (M); (b) hidden door and search (M); (c) vault wall tier, ram method and the double door (S; data rows stay, nothing places or uses them); (d) upgrade in place (replace by remove and place) and bribe (XS); (e) Shift-queue and Guard order (S); (f) last-known marker and Tab cycling (XS); (g) Recruit outcome (S); (h) box-select kept, groups cut (S); (i) Watch patrol of 3 reduced to 1 Watchman (XS). Never cut: normal, secure and vault doors, timber, brick and reinforced walls, pick and bash, the breach table, repair jobs (they are the point of Louis's barrier decision). **Cut-in if time:** Execute (XS).

## 13. Tests and evidence

Unit tests for formulas and states in `tests/unit/combat/`, `tests/unit/command/`, `tests/unit/defences/`; integration in `tests/integration/intruders/` using `staff_world.gd` as the fixture base. UI stories keep retained screenshots in `production/qa/evidence/m45-*/` (selection card with 3 stances; box-select in progress; event feed with 4 entries; red and amber pings; prisoner screen with 3 buttons; holding cell zone with furniture; trap, door and unit states). Random rolls take an injected RNG seeded from `combat.json.rng_seed` so tests are deterministic.

**Barrier acceptance criteria and tests (section 5a).**
- Unit (`tests/unit/defences/`): pick chance gives 90 / 60 / 70 / 80 for a skill-40 picker on normal / secure / double / Found hidden, 95 / 65 / 75 / 85 for skill 50, 0 when sealed or vault or skill 0, and clamps at 5 and 95; bash and ram times match the 5a.5 table within 0.1 s; `HP_effective` adds the seal bonus; the method chooser picks the lowest `T + noise_weight * radius` and returns "give up" over the limit; path cost routes a burglar round a vault wall through a normal door; upgrade pays the difference, replace refunds 50 percent; crew pass broken and rubble but not sealed or intact; removing a zone leaves its barriers; double door acts on both leaves; picked-open party passes then door recloses; heard ping fires only with crew inside the radius; a data file with a missing tier falls back with an error.
- Integration (`tests/integration/intruders/`): a burglar needs about 3 s for a normal door and gives up at a barred secure door with no other route; a Watch patrol rams a vault door in about 17 s; a spy bribes a barred door only with crew within 6 cells; a Lookout in noise radius gets one amber ping per bash; bashed door becomes broken, a Runner repairs it, and it blocks again; crew sealed inside get a "Trapped" alert after 10 s; an intruder cannot path through an unseen door (fog); mean tick under 2 ms with 30 barriers, 10 intruders, 20 crew (logged).
- Experiential (playtest): can a first-time player tell a normal, secure and vault door apart at a glance and say why one costs more; after one burglar, do they understand "it picked the lock, quietly"; does a vault door make them want to protect something behind it.
- Evidence screenshots in `production/qa/evidence/m45-barriers/`: palette with all tiers and values; green and red edge ghosts; each door tier closed, open, sealed and broken; each wall tier and rubble; double door with one leaf broken; weakest-link warning; amber ping from a bash.
