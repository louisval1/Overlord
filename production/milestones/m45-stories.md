# Milestone 4.5 story breakdown: intruders and command

Spec: [design/m45-intruders-and-command.md](../../design/m45-intruders-and-command.md). Rigor: minimal (tests are written with the code; evidence screenshots are required for visual and UI stories, in `production/qa/evidence/m45-*/`). Code root `src/`, tests in `tests/unit/` and `tests/integration/`.

Start condition: **Louis signs the playtest gate** (`design/playtest-gate.md` section 3) with verdict KEEP. Zones work (`/tmp/ref/zones-and-furniture.md`, 8 stories) should land first; only S10 needs it (fallback in the spec, section 11). Nothing here touches the M4 economy rules; S01 adds files and one role flip only.

## Dependency graph

```text
A  S01 data files + loaders --> S02 combat core --> S08 stances, bind, carry
B  S01 --> S03 barrier registry + intruder nav --> S03b breach rules --> S05 intruder AI + schedule --> S06 sight, alerts, feed model
   S03 --> S03a barrier placement tool --> S03c barrier palette UI
   S01 --> S04 traps + place tool  ----^
C  S02, S06 --> S07 order queue --> S08
   S07 --> S09 selection + input rebind
D  S08, S06 --> S10 holding cells + captives (needs zones, or fallback) --> S11 prisoner screen + outcomes
E  S09 --> S12 selection card, order markers, stance UI
   S06 --> S13 event feed + ping UI
   S03, S03b, S04, S05 --> S14 views: units, traps, barriers (placeholders first, art as it lands)
   all --> S15 real-window playtest + report
```

After S01: S02, S03, S04 are parallel-safe (S03a and S03b follow S03; S03a, S03b and S04 share the place-tool pattern, so agree the tool interface first) (separate files). S07 and S09 touch `staff_controller.gd` and `input_setup.gd`: do S07 before S09 and keep orders in new classes, not inline.

## Stories

| ID | Batch | Story | Type | Size | Depends on | Acceptance (what proves it) |
|---|---|---|---|---|---|---|
| M45-S01 | A | **Data files and loaders.** New `combat.json`, `intruders.json`, `defences.json`, `holding.json`, `command.json` with `_doc` strings; loader classes with fallback and error log (`DataFile` pattern, like `economy_config.gd`). `staff.json`: `roles.<id>.combat` block, Lookout `live: true`; hiring a Lookout works from the Table. | Config/Data | S | gate signed | Unit: every spec section 3 to 8 and 5a value loads (all door and wall tiers, `seal`, `breach`, per-type breach block); a missing key falls back with an error; a broken file does not crash; roster test hires a Lookout; all M4 tests still pass. Smoke check file in `production/qa/smoke-*.md`. |
| M45-S02 | A | **Combat core.** `combatant.gd` (grit, fight, nerve, health state), `combat_resolver.gd` (once-per-second roll, hit chance, damage, Downed alive roll by source, Nerve deltas), injected RNG. | Logic | M | S01 | Unit: hit chance 57.5 at 55 v 40, clamps at 10 and 90; cudgel damage 2; Grit 0 gives Downed; alive roll 90 / 15 / 100 percent over 2000 seeded samples within 3 points; Nerve drops by each rule; Hurt at 50 percent Grit; same seed same fight. |
| M45-S03 | B | **Barrier registry and intruder nav.** `barrier_registry.gd` (edge records for walls and doors from `defences.json` tiers: normal, secure, vault, double, hidden; walls timber, brick, reinforced, vault; states intact, damaged, sealed, broken, rubble, found; replaces the cell `fittings` and `hidden` idea for doors), `intruder_walkability.gd` + second `NavGrid` for intruders with per-edge breach cost, crew `Walkability` from barrier states (crew pass all but sealed or intact walls), `seal` and `unseal`, hidden search roll. | Logic + Integration | L | S01 | Unit: sealed door is solid for both grids (crew too); broken and rubble pass everyone; hidden door solid for intruders until found; search 60 percent over 1000 seeded tries within 4 points; natural rock never passable to intruders; double door two leaves with separate HP. Integration: intruder path routes round a sealed door; with no other route it bashes it. |
| M45-S03a | B | **Barrier placement tool.** Edge-snapping place tool (nearest-edge highlight, 4 rotations), double-door drag, hidden door, ghost and `build` job per piece (`build_seconds`), refund 100 / 50 percent, upgrade or replace in place (pay difference or refund 50 percent, old piece works until the new is built), validator ("Already rock", no route, warning when crew would be cut off), zone removal leaves barriers. | Logic + Integration | M | S03 | Unit: upgrade pays `new - old`; replace refunds 50 percent; edge next to rock refused; double door needs two free edges; zone removal keeps barriers. Integration: a Runner builds a ghost door, it blocks only when built; a fully enclosed edge shows "No route for a builder". |
| M45-S03b | B | **Breach rules.** `breach_resolver.gd`: methods pick, bash, ram, bribe, bypass; pick chance, bash and ram times, seal bonus, method choice by cost with `noise_weight`, give-up limit, path cost with breach seconds, noise radius and amber "heard" ping, damage over time, `repair_barrier` job (doors and rubble), per-type block `defences.json.breach.types`. | Logic + Integration | L | S03 | Unit: every row of spec section 5a.5 within 0.1 s; chance clamps 5 and 95; skill 0 cannot pick; barred door cannot be picked; vault door never picked; give-up over the limit; ram needs 2 units. Integration: burglar picks a normal door in about 3 s, gives up at a barred secure door with no other route; Watch rams a vault door in about 17 s; spy bribe needs crew within 6 cells; a bashed door breaks and a Runner repairs it. |
| M45-S03c | B | **Barrier palette and panel UI.** Palette of tiers with cost, build time, HP, lock, noise, sealable, crew speed (plain words, icons from AR-045 as they land); click-a-barrier panel (tier, HP bar, state, Seal and Repair buttons); breach tooltip naming the weakest piece on the route; red and green edge ghosts. | UI | M | S03a | Screenshots in `production/qa/evidence/m45-barriers/`: palette; green and red ghost; selected door panel; weakest-link warning; at 2 camera rotations. Scene test: choosing a tier changes the placed tier. |
| M45-S04 | B | **Traps and place tool.** `trap_registry.gd`, bell tripwire and net trap (cost, trigger, Netted 8 s, re-arm, `reset_trap` job type in `jobs.json` below build priority), placement on corridor cells only, refunds; crew never trigger. | Logic + Integration | M | S01 | Unit: bell raises one alert per crossing; net holds 8 s; refund 100 / 50 percent; cannot place inside a room or on rock. Integration: a Runner resets a sprung net; avoidance when an alternate route exists. |
| M45-S05 | B | **Intruder AI and schedule.** `intruder_roster.gd`, `intruder_controller.gd`: spawn at `entrance_cell` (map key, fallback farthest cell), goals per type (burglar loot, spy Table, Watch door search), repath every 5 ticks, flee at Nerve 20, leave rules; fixed schedule; debug keys F5 to F7. Burglar first, spy and Watch behind it. | Logic + Integration | L | S03, S03b, S04 | Integration: intruders choose pick, bash, ram, bribe or another route per the breach table; a burglar reaches the Hoard on the starter map, takes loot, leaves; flees when Nerve falls; a spy visits the Table and leaves after 5 s; a Watch patrol of 3 searches a hidden door; schedule fires on the right tick; 10 intruders + 20 crew mean tick under 2 ms (logged). |
| M45-S05b | B | **Intruder fog of knowledge.** Per-intruder known-cell set, sight radius with line of sight, frontier exploration when the goal route is unknown, goal-room hints per type (Louis chose fog on 2026-12-15); barriers join the known map only when seen (closed doors block sight; hidden doors read as wall); vault door hint makes the room behind it a probable burglar goal. | Logic + Integration | M | S05 | Unit: an intruder never paths through an unseen cell or an unseen door; a hidden door is wall until Found; a seen vault door sets the probable goal; seen cells are remembered; frontier choice picks the nearest unseen reachable cell. Integration: a burglar in a 3-turn maze with a false room explores, enters the false room, then finds the Hoard; mean tick stays under 2 ms with 10 intruders. |
| M45-S06 | B | **Sight, alerts and feed model.** `sight_service.gd` (radii, lit cell, trap flag, last-known marker), `alert_service.gd` (amber, red), `event_feed.gd` (plain records, no UI); `suspicion_log` stub; `Trapped` alert (crew cut off by a seal for 10 s). | Logic | M | S05 | Unit: a heard breach pings only with crew inside the noise radius; Lookout sees at 6, Runner at 3, not at 7; lit room cell is seen, dark is not; marker fades at 30 s; one amber alert per intruder; record round-trips to a dict. |
| M45-S07 | C | **Order queue.** `order_queue.gd` on `StaffMember`; orders move, attack, capture, guard, seal; releases the job, stores `resume_job_id`, reclaims it if still open; overrides need seeking; works while paused; Shift queue (cut candidate). | Logic + Integration | L | S02, S06 | Unit: queue order is FIFO, Esc clears. Integration: a working Runner given Move walks, then returns to the same job; if the job was taken, picks another; ordered unit ignores a hunger trip then eats afterwards; orders accepted with the clock paused and executed on unpause. |
| M45-S08 | C | **Stances, defender fight, bind and carry.** Capture, Kill, Hold behaviours (engage radius 4, leash 8), Downed recover 60 s, bind 3 s, carry at 0.5 speed (1.0 with two). | Logic + Integration | M | S02, S07 | Unit: Hold never chases; Capture stance Downs alive 90 percent; carry speed 0.5 and 1.0. Integration: two Lookouts net and carry a burglar to a slot and both return to their jobs; a Downed defender stands up after 60 s and resumes autopilot. |
| M45-S09 | D | **Selection and input.** `selection_model.gd` (set, box, max 40, groups 1 to 5, jump on second press); `InputSetup` actions for orders; right-click smart order when a selection exists, otherwise the old cancel and remove behaviour; tool hotkeys moved per Louis's decision 1. | Logic + Integration | M | S07 | Unit: box picks all crew inside, never intruders; Ctrl+3 saves, 3 recalls; group drops units that left the roster. Integration: right-click with no selection still cancels and removes as before; existing tool tests updated. |
| M45-S10 | D | **Holding cells and captives.** Holding Cells zone type with `cell_door`, `cot`, `shackle_post`, `interrogation_chair` from `furniture.json`; slots from built furniture; no free slot: tied where it fell, 10 percent per hour escape, red alert; escape rate per piece. **Fallback if zones slip:** fixed room type, slots floor(tiles / 2). | Logic + Integration | M | S08; zones stories 1 to 3, 7 | Unit: slots = cots + posts only when the door is built; no door, zero slots. Integration: two cots hold two captives, a third is tied and a red alert fires; hourly escape roll 10 percent at 1000 seeded tries within 3 points. |
| M45-S11 | D | **Prisoner outcomes.** `prisoner_service.gd`: Ransom (coin by type), Recruit (Loyalty 30, free roster slot, Table built), Release; `suspicion_log` entries; Loyalty -1 witness rule in `loyalty.gd`. | Logic | M | S10 | Unit: ransom credits 60 / 120 and not for Watch; recruit blocked at roster cap and with no Table, with the reason text; recruited unit is a Runner with Loyalty 30; release removes the captive; one decision per captive. |
| M45-S12 | E | **Selection card and command UI.** Portrait strip (name, Grit, stance), 3 stance buttons, order buttons, ground selection ring, order markers, box-select frame, order hover cursor text. | UI | M | S09 | Screenshots in `production/qa/evidence/m45-command/`: one unit selected; box-select mid-drag; 5 units with 3 stances; order marker on floor; same at 2 camera rotations. Scene test: stance button changes the stance. |
| M45-S13 | E | **Event feed, pings and prisoner screen.** Feed list (6 visible, fade, click jumps camera), amber and red map pings, Tab cycle; prisoner screen with 3 buttons and disabled reasons. | UI | M | S06, S11 | Screenshots in `production/qa/evidence/m45-feed/`: feed with 4 entries; amber ping; red ping; prisoner screen with Ransom disabled for a Watchman. Scene test: clicking a line moves the camera to its cell. |
| M45-S14 | E | **Views for units, traps, barriers (door and wall tiers and states in AR-030 and AR-045).** Intruder and Watch placeholders (capsule with type colour), Downed / bound / carried poses as tints, trap meshes by state; door meshes per tier (normal, secure, vault, double leaves, hidden) and state (closed, open, sealed, broken); wall meshes per tier (timber, brick, reinforced, vault, straight and post) and rubble; damaged is an in-engine tint; art slot for each AR file so the real glb replaces the placeholder with no code change (model path in data). | Visual | L | S03, S03b, S04, S05 | Screenshots in `production/qa/evidence/m45-units/`: each intruder type; a Downed and a bound captive; each trap armed and sprung; each door tier in its states; each wall tier and rubble. Lead sign-off noted in the story. |
| M45-S15 | E | **Real-window playtest and report.** 20-minute session; checklist below; write `production/milestones/m45-report.md`; roadmap tick. | Visual + report | M | all | Report lists tests, controls, known issues, next task; evidence PNGs retained. |

**Size:** 19 stories (XS, S, M, L: relative effort only, not calendar time). The barrier decision added S03a, S03b and S03c, and grew S03 and S14 by one size step. The spec cut list shrinks the total by roughly a quarter.

## Suggested order and lanes

1. **Lane A:** S01 alone.
2. **Lane B, parallel:** S02, S03, S04; then S03a and S03b (S03c after S03a).
3. **Lane C:** S05, then S06; S07 can start after S02 and S06.
4. **Lane D:** S08, S09, S10, then S11.
5. **Lane E:** S12 and S13 in parallel with S10; S14 as soon as S05 lands; S15 last.

## Manual playtest checklist (S15)

- A burglar arrives: do you notice within 5 seconds without looking for it?
- With zero orders, does a net trap in a corridor stop a lone burglar more often than not?
- Box-select two Lookouts, right-click the burglar: can you do it in under 3 seconds?
- After the capture, do both Lookouts walk back to what they were doing without being told?
- With 3 Runners selected and sent at a burglar, does it feel like a mistake (as intended)?
- Does a Watch patrol feel different from a burglar (search, slower, grouped)?
- Do the prisoner buttons explain why one is disabled?
- Can you tell a normal, secure and vault door apart at a glance, and does the palette say why one costs more?
- Does a burglar pick a normal door in a few seconds without a ping, and does a Watch bash on a barred door ping a nearby Lookout?
- With a vault door in a timber wall, does the warning tell you the wall is the weak point?
- After a bashed door, do you notice it is broken and can a Runner repair it?
- Seal a door with a Runner inside: does the Trapped alert appear and one click free them?
- Does F1 to F3 plus pause still work, and do orders given while paused run on unpause?

## Risks

- **Scope**: biggest milestone so far; cut list in the spec, order of cuts fixed.
- **`staff_controller.gd` bloat**: keep orders, fights, seeking in separate classes.
- **Number keys and right-click**: S09 changes tool hotkeys and right-click; update every test that presses them.
- **Orders over layout**: if a playtest shows orders mattering more than layout, lower defender Fight and Grit before touching traps.
- **Pathfinding cost** with moving targets and per-edge breach costs: measure in S05.
- **Barrier balance and turtling**: one tier that stops every burglar makes the rest pointless; tune wall HP and `give_up_breach_seconds` first (spec risk 7 and section 5a.7).
- **Edge picking** in the isometric view: snap and highlight; test at 4 rotations (S03a, S03c).
- **Art**: AR-045 extends AR-030; placeholders (coloured slabs by tier) until it lands.
- **Art**: placeholders first; real glb and PNG plug in by data path: AR-027 holding cells, AR-029 burglar and traps, AR-030 doors, AR-031 and AR-032 icons, AR-040 to AR-044 units, command markers and portraits (the room-art work owns the others).
