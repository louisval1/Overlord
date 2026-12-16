# Milestone 4.5 spec: intruders and command

> **Current design lives in [the GDD](GDD.md).** If this file disagrees with the GDD, the GDD wins. This file keeps the detail and the history.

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

**Full design: `design/walls-and-doors.md` (canonical; this section is only a summary and the file wins on any difference).**

- **What ships:** hand-placed barriers on cell edges, stored in a `BarrierRegistry` (not cell fittings). Five door tiers (normal, secure, vault, double, hidden), four built wall tiers (timber partition, brick, reinforced stone, vault wall) plus natural rock, and the states closed, open, locked, sealed, damaged, broken, rubble, hidden, found and foundation.
- **Per-door controls (Louis, 2026-12-15):** four modes per door, Auto (opens for allowed crew, closes after 2 s), Open (stay open), Locked, Sealed (barred), plus a per-door list of roles that may pass. Tier defaults: normal, double and hidden Auto; secure and vault Locked. Keys are roles, not items.
- **Breach:** intruders weigh pick, bash, ram, bribe, tailgate or another route and take the cheapest under their give-up limit. The tier values, the per-type table and the intruder-by-tier breach table (moved out of this spec) are in walls-and-doors sections 2 and 4, with data in `defences.json` (keys in its section 6).
- **Placement:** barriers sit between two dug floor cells; zones never own or remove barriers; upgrade pays the difference; double doors are a two-edge drag (walls-and-doors section 5).
- **Weakest link:** a layout is as strong as its cheapest piece on the cheapest route; the placement tooltip names it.
- **Art:** AR-048 is the single request (AR-046 and AR-047 are superseded).
- **Stories:** M45-S03 to S03f in `production/milestones/m45-stories.md`.
- **Open decisions for Louis** (crew unbarring when trapped, keys as roles or items, Auto lock strength, portcullis in or out) are listed in walls-and-doors section 8.

## 6. Sight, alerts, event feed (no report)

An intruder is **seen** when within 6 cells of an awake Lookout, within 3 cells of any other crew, standing on a lit room cell, or when a trap fires on it. Seen intruders are always drawn; an unseen one leaves a **last-known marker** that fades over 30 s. First sighting of each intruder raises an **amber ping** (ring on the map); a breach noise heard by crew (walls-and-doors section 4.2) also raises an amber ping at the barrier, without showing the intruder; red pings: Table cell threatened, captive escaping, no free cell for a captive.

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

Everything else (barriers, traps, units, orders, combat, feed, prisoner screen) is independent of zones. If M4.5 starts before zones land, S10 is scheduled last in its lane. Trap placement uses the existing place-tool pattern; barrier placement is an edge-snapping variant of it (S03a), not the furniture tool. Barriers are owned by the map, so zone removal never touches them (walls-and-doors section 5) and the zones work needs no change; the AR-025 zone walls stay as decoration.

## 12. Estimate, risks, cut list

Size: 35 stories (after the producer split; barrier work in S03a to S03k; design in `design/walls-and-doors.md`) in `production/milestones/m45-stories.md`, sized XS to L (relative effort, not calendar time). Claude builds a story in hours, so the real limit is playtest and tuning rounds, not typing. The roadmap said "roughly one milestone".

**Risks:** (1) orders mattering more than layout: tune defender combat numbers down first, not traps. (2) Input conflicts: `1` to `4` are tool keys today and right-click is bound to `cancel` and room removal; groups need `1` to `5`. (3) `StaffController` is single-class and grows: keep orders and fights in new classes called from `_step`, do not inline. (4) First-time overload: ship burglar first (S05 order), unlock spy and Watch behind the schedule. (5) Pathing cost with moving targets: budget mean tick under 2 ms with 20 crew and 10 intruders (logged, as in M4-S08). (6) Art lag: placeholders (capsules, coloured slabs) until AR-027, AR-029, AR-030 (doors), AR-048 (door and wall tiers), AR-031 and AR-040 to AR-044 land. (7) Barrier balance: if one wall tier stops every burglar, nothing else matters; tune `give_up_breach_seconds` and wall HP first, and check that a layout of only timber and normal doors still loses to a determined burglar. (8) Edge picking in the isometric view is fiddly: snap to the nearest edge, highlight it before the click, and test at all 4 rotations. (9) Weakest-link surprise: players will put a vault door in a timber wall; the placement warning and the breach tooltip must name the weakest piece on the route. (10) Turtling (walls-and-doors section 3.5) is accepted for M4.5 and revisited with M6 Suspicion.

**Cut list, in order (cuts roughly a quarter of the work):** (a) Gilt-Hands spy and the bribe method (M); (b) hidden door and search (M); (c) vault wall tier, ram method and the double door (S; data rows stay, nothing places or uses them); (d) upgrade in place (replace by remove and place) and bribe (XS); (e) Shift-queue and Guard order (S); (f) last-known marker and Tab cycling (XS); (g) Recruit outcome (S); (h) box-select kept, groups cut (S); (i) Watch patrol of 3 reduced to 1 Watchman (XS). Never cut: normal, secure and vault doors, timber, brick and reinforced walls, pick and bash, the breach table, repair jobs (they are the point of Louis's barrier decision). **Cut-in if time:** Execute (XS).

## 13. Tests and evidence

Unit tests for formulas and states in `tests/unit/combat/`, `tests/unit/command/`, `tests/unit/defences/`; integration in `tests/integration/intruders/` using `staff_world.gd` as the fixture base. UI stories keep retained screenshots in `production/qa/evidence/m45-*/` (selection card with 3 stances; box-select in progress; event feed with 4 entries; red and amber pings; prisoner screen with 3 buttons; holding cell zone with furniture; trap, door and unit states). Random rolls take an injected RNG seeded from `combat.json.rng_seed` so tests are deterministic.

**Barrier acceptance criteria and tests: canonical list in `design/walls-and-doors.md` sections 4 and 6 (the bullets below were written first and stay valid; the breach table now lives there; add door-mode, role-list and tailgate tests from that file).**
- Unit (`tests/unit/defences/`): pick chance gives 90 / 60 / 70 / 80 for a skill-40 picker on normal / secure / double / Found hidden, 95 / 65 / 75 / 85 for skill 50, 0 when sealed or vault or skill 0, and clamps at 5 and 95; bash and ram times match the walls-and-doors 4.3 table within 0.1 s; `HP_effective` adds the seal bonus; the method chooser picks the lowest `T + noise_weight * radius` and returns "give up" over the limit; path cost routes a burglar round a vault wall through a normal door; upgrade pays the difference, replace refunds 50 percent; crew pass broken and rubble but not sealed or intact; removing a zone leaves its barriers; double door acts on both leaves; picked-open party passes then door recloses; heard ping fires only with crew inside the radius; a data file with a missing tier falls back with an error.
- Integration (`tests/integration/intruders/`): a burglar needs about 3 s for a normal door and gives up at a barred secure door with no other route; a Watch patrol rams a vault door in about 17 s; a spy bribes a barred door only with crew within 6 cells; a Lookout in noise radius gets one amber ping per bash; bashed door becomes broken, a Runner repairs it, and it blocks again; crew sealed inside get a "Trapped" alert after 10 s; an intruder cannot path through an unseen door (fog); mean tick under 2 ms with 30 barriers, 10 intruders, 20 crew (logged).
- Experiential (playtest): can a first-time player tell a normal, secure and vault door apart at a glance and say why one costs more; after one burglar, do they understand "it picked the lock, quietly"; does a vault door make them want to protect something behind it.
- Evidence screenshots in `production/qa/evidence/m45-barriers/`: palette with all tiers and values; green and red edge ghosts; each door tier closed, open, sealed and broken; each wall tier and rubble; double door with one leaf broken; weakest-link warning; amber ping from a bash.
