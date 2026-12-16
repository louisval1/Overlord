# Milestone 4.5 build backlog: intruders and command

Spec: [design/m45-intruders-and-command.md](../../design/m45-intruders-and-command.md). Barriers (canonical, wins on any difference): [design/walls-and-doors.md](../../design/walls-and-doors.md). Rigor: minimal (tests are written with the code; retained screenshots are required for UI and visual stories, in `production/qa/evidence/m45-*/`). Code root `src/`, tests in `tests/unit/` and `tests/integration/` (names `[system]_[feature]_test.gd`, gdUnit4). Sizes are relative effort XS, S, M, L; a story is built in hours, so the limits are playtest and tuning rounds, not typing.

## 0. Start condition

**FROZEN. No code until Louis signs the playtest gate (`design/playtest-gate.md` section 3) with verdict KEEP.** Every story below has status *blocked until gate KEEP*. Prep (this backlog, data drafts in docs) is allowed now; nothing under `src/`, `tests/` or `assets/data/` changes before the signature.

Already true on `main` (checked 2026-12-16): zones and furniture landed (`src/core/furniture/`, PR 30), so Holding Cells builds on furniture and the section 11 fallback is not needed. All M4.5 art is delivered and approved (AR-027, 029, 030, 031, 032, 040 to 044, 048). Hiring only creates the default role (`StaffRoster` sets `config.default_role`), so Lookout hiring needs its own small story (S01b). `NavGrid` wraps `AStarGrid2D` (cells, not edges), so the edge-nav spike S00 runs first.

## 1. Dependency graph

```mermaid
flowchart LR
  S00[S00 edge-nav spike] --> S03g
  S01[S01 data + loaders] --> S01b[S01b Lookout hire]
  S01 --> S02[S02 combat core]
  S01 --> S03[S03 barrier registry]
  S03 --> S03d[S03d door control model]
  S03 --> S03a[S03a placer logic]
  S03 --> S03g[S03g edge nav, both grids]
  S03d --> S03g
  S03a --> S03j[S03j edge tool + ghosts]
  S03d --> S03b[S03b breach pricing]
  S03b --> S03k[S03k breach execution + repair]
  S03g --> S03k
  S03d --> S07[S07 order queue, move, seal]
  S01b --> S07
  S07 --> S09[S09 selection + smart order]
  S03d --> S14b[S14b barrier views]
  S02 --> S05[S05 intruders + burglar]
  S03k --> S05
  S09 --> S12[S12 selection card UI]
  S05 --> S05b[S05b fog]
  S05 --> S14[S14 unit + trap views]
  S05 --> S08[S08 stances + engage]
  S07 --> S08
  S05 --> S10[S10 holding cells]
  S08 --> S08b[S08b downed, bind, carry]
  S10 --> S08b
  S10 --> S11[S11 ransom, release]
  S11 --> S13b[S13b prisoner screen]
  S13b --> S15a[S15a SLICE BUILD]
  S08b --> S15a
  S05b --> S15a
  S12 --> S15a
  S14 --> S15a
  S14b --> S15a
  S03j --> S15a
  S15a --> S06[S06 sight, alerts, feed model]
  S01 --> S04[S04 traps]
  S03j --> S04
  S05 --> S04
  S03j --> S03c[S03c palette + weakest link]
  S03b --> S03c
  S06 --> S13[S13 feed + pings UI]
  S03c --> S03e[S03e door panel]
  S03d --> S03e
  S05b --> S05d[S05d Watch + hidden door]
  S08 --> S09b[S09b Shift, Guard, groups]
  S09 --> S09b
  S11 --> S11b[S11b Recruit]
  S05b --> S05e[S05e spy + bribe]
  S03e --> S03f[S03f group door controls]
  S13 --> S15[S15 final playtest + report]
```

Edges into S15 from every story are omitted for readability: S15 depends on all.

## 2. Ordered build sequence (batches; stories in one batch are parallel-safe)

| Batch | Seq | Stories (parallel within the batch) | Why here |
|---|---|---|---|
| B0 | 1 to 2 | **S00** spike, S01 | Riskiest unknown first; data has no code risk and unblocks everything |
| B1 | 3 to 5 | S03, S02, S01b | Separate folders (`barriers/`, `combat/`, `staff/`) |
| B2 | 6 to 7 | S03d, S03a | Both read `BarrierRegistry`, write different classes |
| B3 | 8 to 11 | S03g, S03j, S07, S03b | S03g owns `nav_grid.gd`; S03j owns `tool_controller.gd`; S07 owns the `staff_controller.gd` hook; S03b is pure functions. **Agree the place-tool interface (S03j vs S04) before S03j starts.** |
| B4 | 12 to 14 | S03k, S09, S14b | S09 is the only story that edits `input_setup.gd` in this batch |
| B5 | 15 to 16 | S05, S12 | |
| B6 | 17 to 20 | S05b, S14, S08, S10 | S08 adds `combat/engagement.gd`, S10 adds `holding/`; no shared file |
| B7 | 21 to 22 | S08b, S11 | |
| B8 | 23 to 24 | S13b, then **S15a slice build** | **First playable slice: Louis retests here** |
| B9 | 25 to 28 | S06, S04, S03c, S05d | Post-slice; S04 may move earlier if a lane is idle (no slice story depends on it) |
| B10 | 29 to 33 | S13, S03e, S09b, S11b, S05e | S09b and S13 both touch input: S09b first |
| B11 | 34 to 35 | S03f, then S15 | |

Shared-file rule: two stories in one batch never edit the same existing file. The hot files are `src/core/staff/staff_controller.gd` (443 lines; S03g adds the stuck check, S07 adds one order hook, S08 and S08b call out to new classes, never inline), `src/core/input/input_setup.gd` (S09 then S09b then S13), `src/core/tools/tool_controller.gd` (S03j then S04), and `src/main.gd` (wiring, one small block per story).

## 3. Stories

All rows: **Status = blocked until gate KEEP.** Slice column: **SLICE** = in the first playable slice (section 5). Art "delivered" means the files are on `main` and approved; every story still works with placeholders (capsules, coloured slabs) and the model path comes from data, so art never blocks a build.

| ID | Batch | Title | Type | Size | Depends on | Files and classes to touch | Acceptance (what proves it) | Art dependency | Slice |
|---|---|---|---|---|---|---|---|---|---|
| M45-S00 | B0 | **Edge-nav feasibility spike.** Compare (a) `AStar2D` graph with edge connect/disconnect and a midpoint node whose `weight_scale` carries breach seconds, (b) doubled-resolution `AStarGrid2D`, (c) `AStarGrid2D` subclass overriding `_compute_cost` (verify against `docs/engine-reference/godot/` first). Time-boxed; pick one; write a one-page note. Throwaway code stays in `prototypes/`. | Logic | S | gate KEEP | New `docs/architecture/m45-edge-nav-note.md`; scratch in `prototypes/edge-nav/`; reads `src/core/nav/nav_grid.gd` | Note names the choice, the API used, and measured path time on a 64x64 map with 30 barrier edges (mean and worst of 200 paths); a scratch test shows one edge blocking while both cells stay walkable. If no option meets 2 ms mean tick with 20 crew + 10 intruders, stop and escalate to the technical director before S03g. | none | SLICE |
| M45-S01 | B0 | **Data files and loaders.** New `combat.json`, `intruders.json`, `defences.json` (keys exactly as walls-and-doors section 6), `holding.json`, `command.json`, each with `_doc`; loader classes with fallback and error log (`DataFile` pattern). `staff.json`: `roles.<id>.combat` block. | Config | M | gate KEEP | New `assets/data/{combat,intruders,defences,holding,command}.json`; new `src/core/combat/combat_config.gd`, `src/core/intruders/intruder_config.gd`, `src/core/barriers/barrier_catalog.gd`, `src/core/holding/holding_config.gd`, `src/core/command/command_config.gd`; edit `src/core/staff/staff_config.gd`, `assets/data/staff.json` | Unit `tests/unit/combat/combat_config_test.gd`, `tests/unit/defences/defences_catalog_test.gd`, `tests/unit/command/command_config_test.gd`: every value in spec sections 3 to 9 and walls-and-doors section 2 and 4.1 loads (5 door tiers, 4 wall tiers + rock, `controls`, `control_defaults`, `seal`, `search`, `breach.types`); a missing key falls back with an error; a broken file does not crash. All M4 tests still pass. `production/qa/smoke-<date>.md`. | none | SLICE |
| M45-S01b | B1 | **Lookout goes live and can be hired.** Lookout `live: true`; `StaffRoster.hire(role)`; candidate pool offers live roles; staff panel shows a role choice at the Table. | Integration | S | S01 | `assets/data/staff.json`, `src/core/staff/staff_roster.gd`, `candidate_pool.gd`, `candidate.gd`, `src/ui/staff_panel.gd`, `staff_panel_model.gd` | Unit `tests/unit/staff/staff_roster_test.gd` (extend): hire a Lookout, wage 6, combat block read; Tinker stays unhireable. Screenshot `production/qa/evidence/m45-command/hire-lookout.png`. | AR-042 Lookout poses delivered; placeholder fine | SLICE |
| M45-S02 | B1 | **Combat core.** `Combatant` (grit, fight, nerve, health_state), `CombatResolver` (1 roll per second, hit chance, damage per weapon, Downed alive roll by source, Nerve deltas, Hurt at 50 percent), injected RNG seeded from `combat.json.rng_seed`. | Logic | M | S01 | New `src/core/combat/combatant.gd`, `combat_resolver.gd`, `combat_rng.gd` | Unit `tests/unit/combat/combat_resolver_test.gd`: 57.5 percent at 55 v 40; clamps 10 and 90; cudgel 2; Grit 0 gives Downed; alive 90 / 15 / 100 percent over 2000 seeded samples within 3 points; each Nerve rule; same seed same fight. | none | SLICE |
| M45-S03 | B1 | **Barrier registry and records.** `BarrierRecord` (plain data, `level` asserts 0), `BarrierRegistry` (create, remove, query by edge and by zone, all signals of walls-and-doors 6), states Foundation to Found, damaged at 50 percent, double door as one piece with two leaves. No nav yet. | Logic | M | S01 | New `src/core/barriers/barrier_record.gd`, `barrier_registry.gd`, `edge_key.gd` | Unit `tests/unit/defences/barrier_registry_test.gd`: add, remove, query both directions of an edge; edge next to rock refused ("Already rock"); double leaves have separate HP; damaged under 50 percent; removing a zone leaves its barriers; record round-trips to a dict (M8 fields). | none | SLICE |
| M45-S03d | B2 | **Door control model.** `DoorControl`: modes Auto, Open, Locked, Sealed; `allowed_roles`; auto-close timer; tier default modes from `control_defaults`; `BarrierPassability.pass_cost(unit_class, role, record)` per walls-and-doors 3.3; `set_mode(source)` tag. | Logic | M | S03 | New `src/core/barriers/door_control.gd`, `barrier_passability.gd` | Unit `tests/unit/defences/door_control_test.gd`: Auto opens and closes after 2 s; Open costs 0 for both factions; Locked passes listed roles only, +1.3 s; role not listed is solid; Sealed solid for crew; Broken has no mode; default mode per tier; mode change keeps HP; seal refused on vault, hidden and one-leaf-broken double ("Repair first"). | none | SLICE |
| M45-S03a | B2 | **Barrier placer logic.** `BarrierPlacer`: validation (two dug floor cells, not rock, double needs two free parallel edges), pay up front, ghost (Foundation) blocks nobody, one `build_barrier` job per piece, refund 100 / 50 percent, upgrade pays `new - old`, replace refunds 50 percent, old piece works until the new is built, crew cut-off warning, "No route for a builder". | Logic | M | S03 | New `src/core/barriers/barrier_placer.gd`; edit `src/core/construction/build_jobs.gd`, `src/core/jobs/jobs_config.gd`, `assets/data/jobs.json`, `src/core/economy/wallet.gd` (call only) | Unit `tests/unit/defences/barrier_placer_test.gd`: every rule above; upgrade and replace sums. Integration `tests/integration/intruders/barrier_build_test.gd`: a Runner builds a ghost door; it blocks only when built. | none | SLICE |
| M45-S03g | B3 | **Edge-aware nav for both factions.** Implement the S00 choice in `NavGrid`; crew grid reads `BarrierPassability`; second `NavGrid` over `IntruderWalkability` with per-edge breach cost (hidden unfound = wall, rock never); refresh on `barrier_*` signals; crew stuck for `trap_stuck_seconds` drop the job and emit `crew_trapped`. | Integration | M | S00, S03, S03d | `src/core/nav/nav_grid.gd`, `src/core/rooms/walkability.gd`; new `src/core/barriers/intruder_walkability.gd`; `src/core/staff/staff_controller.gd` (stuck check only) | All existing `tests/unit/nav/nav_grid_test.gd` pass unchanged. Unit `tests/unit/nav/nav_grid_edges_test.gd`: an edge blocks while both cells stay walkable; costs add breach seconds. Integration `tests/integration/intruders/crew_doors_test.gd`: a Runner walks an Auto door without stopping; a Runner behind a Defenders-only door gets `crew_trapped` after 10 s; intruder path goes round a vault wall through a normal door. Mean tick under 2 ms with 30 barriers and 20 crew (logged). | none | SLICE |
| M45-S03j | B3 | **Edge tool and ghosts.** New BARRIER tool: snap to the nearest edge, highlight before click, double-door two-edge drag, green and red edge ghosts with the reason; minimal tier picker as text in the existing palette (full palette is S03c). | Integration | M | S03a | `src/core/tools/tool_controller.gd` (new `Tool.BARRIER`), `src/core/grid/cell_picker.gd` (edge pick), `src/view/map_view.gd` (edge ghost), `src/ui/palette_text.gd`, `src/main.gd` | Unit `tests/unit/tools/tools_barrier_test.gd`: edge snap picks the right edge at all 4 camera rotations; double drag needs two parallel edges. Screenshots `production/qa/evidence/m45-barriers/`: green ghost, red ghost with reason, at 2 rotations. | AR-048 `barrier_foundation_1m` delivered; tinted slab placeholder fine | SLICE |
| M45-S07 | B3 | **Order queue, Move and Seal.** `OrderQueue` per unit; unit releases its job, stores `resume_job_id`, reclaims it if still open, else normal selection; overrides need seeking (needs keep decaying); accepted while paused; Esc clears. Orders: Move, Seal or Unseal (3 s / 1 s at the door, via `DoorControl`). | Integration | M | S01b, S03d | New `src/core/command/order_queue.gd`, `order.gd`, `order_runner.gd`; `src/core/staff/staff_member.gd` (mode fields only), `staff_controller.gd` (one call in `_step`), `need_seeking.gd` (skip while ordered) | Unit `tests/unit/command/order_queue_test.gd`: FIFO; Esc clears. Integration `tests/integration/intruders/orders_test.gd`: a working Runner given Move walks, then returns to the same job; job taken meanwhile: picks another; ordered unit ignores a hunger trip then eats; order given while paused runs on unpause; Seal takes 3 s and the door becomes Sealed. | none | SLICE |
| M45-S03b | B3 | **Breach pricing.** Pure `BreachResolver`: pick chance and time (mode fraction), bash, ram, method cost `T + noise_weight * radius`, give-up limit, tailgate condition, route cost; per-type block. Bribe pricing is added by S05e. | Logic | M | S03d | New `src/core/barriers/breach_resolver.gd` | Unit `tests/unit/defences/breach_resolver_test.gd`: every non-bribe row of walls-and-doors 4.3 within 0.1 s, and the Auto rows; pick clamps 5 and 95; 0 for sealed, vault, skill 0; seal bonus +10; give-up over the limit; ram needs 2 units; tailgate true at 5 cells and speed 2.0, false at 6. Tests set the door mode explicitly. | none | SLICE |
| M45-S03k | B4 | **Breach execution and repair.** Attempts over time (pick rolls, bash and ram damage live), broken and rubble states, `breach_noise(cell, radius)` event, tailgate pass, `repair_barrier` Runner job below building (cost fraction 0.4, Supplies first). | Integration | M | S03b, S03g | New `src/core/barriers/breach_runner.gd`, `repair_jobs.gd`; `assets/data/jobs.json` | Integration `tests/integration/intruders/breach_test.gd` with a scripted test intruder: picks a normal door in about 3 s; Watch-power bash of a secure door about 10 s; a bashed door breaks, a Runner repairs it, and it blocks again; tailgate through an Auto door behind a Runner. | none | SLICE |
| M45-S09 | B4 | **Selection and smart order.** `SelectionModel` (click, box of crew only, max 40); right-click with a selection = smart order (floor Move, intruder Attack or Capture by stance, door Seal or Unseal); right-click with no selection keeps cancel and dig-clear drag; tool keys moved per the hotkey decision (section 8, gap G1). | Integration | M | S07 | New `src/core/command/selection_model.gd`, `smart_order.gd`; `src/core/input/input_setup.gd`, `src/main.gd` (`_unhandled_input`), `src/core/tools/tool_controller.gd` | Unit `tests/unit/command/selection_model_test.gd`: box picks all crew inside, never intruders; cap 40. Integration: right-click with no selection still cancels and clear-drags as before; every existing test that presses 1 to 4 is updated and passes. | AR-043 `box_select_frame` delivered | SLICE |
| M45-S14b | B4 | **Barrier views.** `BarrierView`: each door tier per state (closed, open, sealed, broken, found), walls per tier (straight, post, rubble), foundation slab tinted by tier, damaged tint in-engine, Locked badge floating at the door; model paths from `defences.json`. | UI | M | S03d | New `src/view/barrier_view.gd`; `src/main.gd` | Screenshots `production/qa/evidence/m45-barriers/`: each door tier closed, open, sealed, broken; each wall tier and rubble; double door with one leaf broken; 2 rotations. Lead sign-off noted. | AR-030 + AR-048 delivered; slab placeholder fine | SLICE |
| M45-S05 | B5 | **Intruder roster, schedule and the burglar.** `IntruderRoster`, `IntruderController` (modes entering to dead); spawn at `entrance_cell` (new map key, fallback farthest walkable cell from the Table); burglar goal (Hoard chest or any loose room cell), 10 s at goal, leave rules, flee at Nerve 20; fixed schedule; F5 debug spawn (F6, F7 come with S05e, S05d); repath every 5 ticks; uses S03k to breach. | Integration | M | S02, S03k | New `src/core/intruders/intruder.gd`, `intruder_roster.gd`, `intruder_controller.gd`, `intruder_schedule.gd`; `src/core/grid/map_loader.gd`, `assets/data/maps/start_map.txt` (entrance), `src/core/input/input_setup.gd` (F5) | Integration `tests/integration/intruders/burglar_test.gd`: burglar reaches the Hoard on the starter map, takes loot, leaves; picks a normal door; gives up at a sealed secure door with no other route; flees when Nerve falls; schedule fires on the right tick. | AR-029 burglar delivered | SLICE |
| M45-S12 | B5 | **Selection card and command UI.** Portrait strip (name, Grit, stance), 3 stance buttons, order buttons, ground selection ring, order markers, box-select frame, hover cursor text. | UI | M | S09 | New `src/ui/selection_card.gd`, `src/view/command_markers.gd`; `src/ui/hud.gd`, `assets/data/hud.json` | Screenshots `production/qa/evidence/m45-command/`: one unit selected; box mid-drag; 5 units with 3 stances; order marker on floor; 2 rotations. Scene test `tests/unit/ui/selection_card_test.gd`: stance button changes the stance. | AR-031 stance and order icons, AR-043 ring and markers delivered | SLICE |
| M45-S05b | B6 | **Intruder fog of knowledge.** Per-intruder known cells and seen barriers; sight radius with line of sight; closed doors block sight, Open doors let it see through; goal hints per type; frontier exploration; `vault_hint`. | Logic | M | S05 | New `src/core/intruders/intruder_knowledge.gd`, `frontier.gd`; `intruder_controller.gd` | Unit `tests/unit/intruders/intruder_knowledge_test.gd`: never paths through an unseen cell or door; hidden door is wall until Found; seen vault door sets probable goal; frontier picks nearest unseen reachable cell. Integration: burglar in a 3-turn maze with a false room explores, enters the false room, then finds the Hoard; mean tick under 2 ms with 10 intruders (logged). | none | SLICE |
| M45-S14 | B6 | **Unit and trap views.** Intruder models per type with placeholder capsules for missing ones; Downed, bound, carried poses; Lookout and Runner strike and carry poses; trap meshes armed and sprung; until S06, all intruders are drawn. | UI | M | S05 | New `src/view/intruder_view.gd`, `src/view/trap_view.gd`; `src/view/staff/staff_view.gd` | Screenshots `production/qa/evidence/m45-units/`: burglar walking; a Downed and a bound captive; Lookout carrying; 2 rotations. Lead sign-off noted. | AR-029, AR-040, AR-041, AR-042 delivered (static pose swap) | SLICE |
| M45-S08 | B6 | **Stances, engagement, Attack and Capture orders.** Capture, Kill, Hold; engage radius 4, leash 8; adjacency fights through `CombatResolver`; Attack and Capture orders; defender Downed recovers after 60 s at 50 percent Grit. | Integration | M | S02, S05, S07 | New `src/core/combat/engagement.gd`, `stance.gd`; `src/core/command/order_runner.gd` | Unit `tests/unit/combat/stance_test.gd`: Hold never chases; leash 8 respected. Integration `tests/integration/intruders/fight_test.gd`: Lookout in Capture stance Downs a burglar; 3 Runners vs a burglar tends to lose (seeded); Downed defender stands after 60 s and resumes autopilot. | none | SLICE |
| M45-S10 | B6 | **Holding Cells zone and captive slots.** `holding_cells` zone in `rooms.json` (min 2x2, 5 Coin per tile); `cell_door`, `cot`, `shackle_post`, `interrogation_chair` in `furniture.json`; slots from built furniture when the door is built; captive with no slot is tied where it fell; escape rolls 10 percent per hour; an escaped captive flees as an intruder (bash at half power); warning when the zone's only route passes a door that blocks Runners. | Integration | M | S01, S05 | `assets/data/rooms.json`, `furniture.json`, `holding.json`; new `src/core/holding/holding_service.gd`, `captive.gd`; `src/core/furniture/furniture_catalog.gd` (if a new `adds` key is needed) | Unit `tests/unit/command/holding_slots_test.gd`: slots = cots + posts only with a built door; no door, zero slots; hourly escape 10 percent over 1000 seeded tries within 3 points. Integration: two cots hold two captives, a third is tied and a red-alert event is emitted. Screenshot `production/qa/evidence/m45-command/holding-cells.png`. | AR-027 delivered | SLICE |
| M45-S08b | B7 | **Downed, bind and carry.** Bind 3 s by an adjacent Capture-stance defender; carry to the nearest free slot at 0.5 speed (1.0 with two carriers on the same order); carrier passes doors by its role; places captive; carrier returns to its job; unbound Downed intruder stands after 60 s with Grit 3, Nerve 10, and flees. | Integration | M | S08, S10 | New `src/core/command/carry_task.gd`; `src/core/holding/holding_service.gd` (call) | Integration `tests/integration/intruders/capture_test.gd`: **the spec "Done when" without traps**: two Lookouts Down, bind and carry a burglar to a cot and both return to their jobs; carry speed 0.5 and 1.0; unbound Downed burglar flees after 60 s. | none | SLICE |
| M45-S11 | B7 | **Ransom and Release.** `PrisonerService`: Ransom pays by type (none for Watch), Release walks the captive out via the entrance; one decision per captive; `suspicion_log` entries; Loyalty -1 `kill_witness` within 6 cells. | Logic | S | S10 | New `src/core/holding/prisoner_service.gd`, `src/core/command/suspicion_log.gd`; `src/core/staff/loyalty.gd`, `assets/data/staff.json` (`loyalty.kill_witness`) | Unit `tests/unit/command/prisoner_service_test.gd`: ransom 60 / 120, none for Watch, with reason text; release removes the captive; second decision refused; log entries match `command.json.suspicion_deltas`; witness rule. | none | SLICE |
| M45-S13b | B8 | **Prisoner screen.** Click a Holding Cells zone: captive list (portrait frame, type, Grit, days held), Ransom, Recruit (disabled until S11b), Release, disabled reasons. | UI | S | S11 | New `src/ui/prisoner_screen.gd`; `src/ui/room_info_text.gd` (hook), `assets/data/hud.json` | Screenshots `production/qa/evidence/m45-feed/`: screen with 3 buttons; Ransom disabled for a Watchman with its reason. Scene test: Ransom click credits coin once. | AR-044 delivered | SLICE |
| M45-S15a | B8 | **Slice build for Louis.** Real-window run of the slice checklist (section 5), Web export, link for Louis, short note in `design/playtest-gate.md` style appended to `production/milestones/m45-report.md` (slice section). | Config | XS | all SLICE stories | `production/milestones/m45-report.md`, evidence only | Evidence `production/qa/evidence/m45-slice/` (burglar entering, door picked, capture, cell, ransom); Web build runs 5 min; smoke file. | none | SLICE |
| M45-S06 | B9 | **Sight, alerts and feed model.** `SightService` (Lookout 6, other crew 3, lit cell via one `is_lit(cell)` adapter, trap fired); seen intruders drawn, unseen hidden; `AlertService` (amber first sight, amber heard from `breach_noise` with crew inside radius, red Table threatened, captive escaping, no slot; Trapped from `crew_trapped`); `EventFeed` records `{tick, kind, cell, text}`. | Logic | M | S15a (sequence), S05, S03k, S10 | New `src/core/command/sight_service.gd`, `alert_service.gd`, `event_feed.gd`, `light_query.gd`; `src/view/intruder_view.gd` (visibility) | Unit `tests/unit/command/sight_service_test.gd`, `alert_service_test.gd`: Lookout sees at 6 not 7, Runner at 3; lit cell seen, dark not; one amber per intruder; heard ping only with crew inside radius, repeats every 5 s; record round-trips to a dict. | AR-032 alert icons delivered | |
| M45-S04 | B9 | **Traps.** `TrapRegistry`, bell tripwire, net trap (Netted 8 s, Nerve -10, 100 percent alive), corridor cells only (cell `fittings`), placement via the tool pattern agreed in B3, refunds, `reset_trap` Runner job, avoidance of a seen fired net; crew never trigger. | Integration | M | S01, S03j, S05 | New `src/core/defences/trap_registry.gd`, `trap_rules.gd`; `src/core/tools/tool_controller.gd`, `assets/data/jobs.json` | Unit `tests/unit/defences/trap_test.gd`: bell alerts per crossing with 10 s re-arm; net holds 8 s; refunds; refused inside a room or on rock. Integration: a Runner resets a sprung net; avoidance when an alternate route exists. Screenshot `production/qa/evidence/m45-units/traps.png` (armed, sprung). | AR-029 traps delivered | |
| M45-S03c | B9 | **Barrier palette and weakest link.** Full palette (cost, build time, HP, lock, noise, sealable, crew speed, in plain words), click-a-wall info, breach tooltip and placement warning naming the weakest piece on the cheapest route. | UI | M | S03j, S03b | New `src/ui/barrier_palette.gd`, `src/core/barriers/weakest_link.gd`; `src/ui/hud.gd` | Unit `tests/unit/defences/weakest_link_test.gd`: vault door in a timber wall names the timber wall. Screenshots `production/qa/evidence/m45-barriers/`: palette; weakest-link warning; 2 rotations. Scene test: choosing a tier changes the placed tier. | AR-048 icons delivered | |
| M45-S05d | B9 | **Watch patrol and hidden door.** Patrol of 3 moving as a group, bash and ram (needs 2 adjacent), search 8 s at 60 percent near its hint, Found state and values; F7 debug. | Integration | M | S05b, S03k | `src/core/intruders/intruder_controller.gd`, new `patrol_group.gd`, `hidden_search.gd`; `src/core/input/input_setup.gd` (F7) | Unit `tests/unit/defences/hidden_search_test.gd`: 60 percent over 1000 seeded tries within 4 points; Found door picks at lock 20. Integration `tests/integration/intruders/watch_test.gd`: patrol rams a vault door in about 17 s; searches and finds a hidden door. | AR-041 delivered | |
| M45-S13 | B10 | **Event feed and pings UI.** Corner list (6 visible, 12 s fade, click jumps camera), amber and red map pings, last-known marker (fades 30 s), Tab cycles alerts, optional auto-pause on first sight (default off). | UI | M | S06 | New `src/ui/event_feed_panel.gd`, `src/view/ping_view.gd`; `src/core/input/input_setup.gd` (Tab) | Screenshots `production/qa/evidence/m45-feed/`: feed with 4 entries; amber ping; red ping; last-known marker. Scene test: clicking a line moves the camera to its cell. | AR-032 markers delivered | |
| M45-S03e | B10 | **Door panel, hotkeys and badges.** Panel per walls-and-doors 3.7 (modes, role ticks, All and Defenders presets, Copy, Paste, Repair, Remove, Upgrade); door hotkeys per gap G1; mode badges; feed lines from walls-and-doors 3.7. | UI | M | S03c, S03d | New `src/ui/door_panel.gd`; `src/core/input/input_setup.gd`, `assets/data/command.json` (`feed_text`) | Unit: copy and paste of settings. Screenshots `production/qa/evidence/m45-barriers/`: panel in each of 4 modes; badges on 4 doors; 2 rotations. Scene test: a mode button changes the door's mode. | AR-048 badges delivered | |
| M45-S09b | B10 | **Shift queue, Guard and control groups.** Shift appends orders; Guard (G + click, engage 4, leash 8); Ctrl+1 to 5 saves, 1 to 5 recalls, second press jumps the camera; group drops units that left the roster. | Integration | S | S08, S09 | `src/core/command/selection_model.gd`, `order_queue.gd`, `src/core/input/input_setup.gd`; AR-043 badges in `src/view/command_markers.gd` | Unit `tests/unit/command/groups_test.gd`: Ctrl+3 saves, 3 recalls; Shift queue order. Integration: Guard holds position and engages within 4. Screenshot: group badges. | AR-043 `group_badge_1..5`, `queue_dot` delivered | |
| M45-S11b | B10 | **Recruit outcome.** Recruit (needs a free roster slot and a built map table; Loyalty 30; no hire fee); enabled on the prisoner screen. | Logic | S | S11, S01b | `src/core/holding/prisoner_service.gd`, `src/core/staff/staff_roster.gd`, `src/ui/prisoner_screen.gd` | Unit: blocked at roster cap and with no Table, with reason text; recruit becomes a Runner with Loyalty 30; spy not recruitable. | AR-044 outcome icon delivered | |
| M45-S05e | B10 | **Gilt-Hands spy and bribe.** Spy goal (Table 5 s, then leave, 180 s), bribe pricing and execution (sealed doors only, crew within 6 on the far side, 2 tries of 4 s, success unseals silently and costs that crew member 2 Loyalty, failure amber and seen 30 s); F6 debug. | Integration | S | S05b, S03k | `src/core/barriers/breach_resolver.gd`, `breach_runner.gd`, `src/core/intruders/intruder_controller.gd`, `src/core/input/input_setup.gd` | Unit: bribe rows of walls-and-doors 4.3. Integration `tests/integration/intruders/spy_test.gd`: spy visits the Table and leaves; bribe only with crew within 6 cells. | AR-040 delivered | |
| M45-S03f | B11 | **Group door controls.** Paste onto many doors; set all doors of a zone to a mode (walls skipped); per-tier new-door default in the palette. | UI | S | S03e | `src/ui/door_panel.gd`, `src/ui/barrier_palette.gd`, `src/core/barriers/door_control.gd` | Unit: set-zone changes only doors in that zone. Screenshot of the zone door menu. | none | |
| M45-S15 | B11 | **Final real-window playtest and report.** 20-minute session, checklist below, perf log (30 barriers, 10 intruders, 20 crew under 2 ms mean tick), complete `production/milestones/m45-report.md`, roadmap tick. | Integration | M | all | `production/milestones/m45-report.md`, `production/roadmap.md` | Report lists tests, controls, known issues, next task; evidence PNGs retained; documented playtest per checklist. | all | |

**Count: 35 stories** (slice 24, post-slice 11). Sizes: XS 1, S 8, M 26, L 0 (the old L stories S03, S03b, S05, S07, S14 were split by concern). Cut-in if time, not counted: **M45-S11c Execute** (XS, depends on S11; `suspicion_log` entry and Loyalty witness rule already exist).

## 4. Definition of ready (per type)

A story is ready when the gate is signed KEEP, its dependencies are merged on `main`, and:

| Type | Also ready when |
|---|---|
| **Logic** | Every number it needs exists in a data file (S01 merged) with the spec or walls-and-doors section named in the row; expected test values are written in the row (for example "57.5 percent at 55 v 40"); any RNG is injectable; no open design question in its rule (section 8 gaps resolved or defaulted). |
| **Integration** | Logic dependencies merged and green; the fixture base exists (`tests/integration/staff/staff_world.gd` extended or wrapped for intruders); the shared-file rule in section 2 holds for its batch; perf budget for the story is stated if it touches pathing or per-tick work. |
| **UI** | Underlying model merged; the screenshots to take are listed by name in the row; labels live in `hud.json` or `command.json`; the art path (delivered AR or placeholder) is named; for visual (view) stories, the lead sign-off owner is named. |
| **Config** | Keys and `_doc` text agreed against walls-and-doors section 6 and spec section 10; fallback behaviour stated; smoke check file path known. |
| **Spike (S00)** | Time-box stated; the decision criteria (2 ms mean tick, edge block without cell block) written before starting; escalation target named (technical director). |

## 5. First playable slice

**Slice = 24 stories, in this order:** S00, S01, S03, S02, S01b, S03d, S03a, S03g, S03j, S07, S03b, S03k, S09, S14b, S05, S12, S05b, S14, S08, S10, S08b, S11, S13b, **S15a**.

What Louis can do in the slice build: place normal, secure and vault doors and timber, brick and reinforced walls (text tier picker); hire Lookouts; press F5 (or wait for day 2 hour 8); a burglar enters at the entrance and explores by fog; it picks a normal door, gives up at a vault door or a sealed secure door with no other route; he clicks or box-selects a Lookout, right-clicks the burglar; the Lookout Downs, binds and carries it to a Holding Cells cot; he opens the prisoner screen and chooses Ransom or Release; the Lookout goes back to its job.

Not in the slice (and how it shows): no traps; no feed or pings (intruders are always drawn, no fog of view for the player yet); text tier picker instead of the palette; no door panel (doors use tier default modes; Seal works by right-click order); burglar only.

Slice checklist (S15a): the first 6 lines of the S15 checklist below, plus "can you tell which door stopped the burglar, and why?".

## 6. Cut list, in order (carried from spec section 12, merged with walls-and-doors section 6)

The spec and walls-and-doors disagree on where S03f sits (gap G6); walls-and-doors wins on barrier work, so S03f goes in third. Each cut names the stories it removes or shrinks.

| # | Cut | Effect on this backlog |
|---|---|---|
| a | Gilt-Hands spy and the bribe method (M) | Remove S05e. |
| b | Hidden door and search (M) | S05d shrinks to S (Watch targets the Table); hidden data row stays; S14b drops the found frame. |
| S03f | Group door controls (S) | Remove S03f. |
| c | Vault wall tier, ram method, double door (S) | Data rows stay; S03a drops double drag; S03k and S05d drop ram; S14b drops those meshes. |
| d | Upgrade in place (replace by remove and place) (XS) | S03a drops upgrade and replace (bribe already gone with a). |
| e | Shift queue and Guard order (S) | S09b keeps groups only. |
| f | Last-known marker and Tab cycling (XS) | S13 drops both. |
| g | Recruit outcome (S) | Remove S11b; S13b keeps Recruit hidden. |
| h | Box-select kept, groups cut (S) | Remove what is left of S09b. |
| i | Watch patrol of 3 reduced to 1 Watchman (XS) | Data plus S05d group logic. |

**Never cut:** normal, secure and vault doors; timber, brick and reinforced walls; pick and bash; the breach table; repair jobs. **Cut-in if time:** Execute (S11c, XS).

All cuts remove only post-slice work except (c) and (d), which shrink slice stories S03a and S03k; take them before the slice only if S00 or S03g overruns.

## 7. Risks, and the risky work first

| # | Risk | Prob | Impact | Mitigation and where in the order |
|---|---|---|---|---|
| 1 | **Edge-aware nav is not feasible inside the 2 ms budget** (walls-and-doors 3.3: `AStarGrid2D` blocks cells, not edges) | Medium | High (every barrier, breach and intruder story sits on it) | **S00 spike is story 1**, time-boxed; S03g implements the choice in B3; escalate to the technical director if no option fits. S01, S02, S03, S03d, S03a, S03b do not depend on it, so a slow spike delays only B3 onwards. |
| 2 | **Zones dependency** | Low (was High) | Medium | Resolved: zones and furniture are on `main`. S10 builds on `furniture.json` and `FurnitureRegistry`; the spec section 11 fallback is dropped. Residual: the zone panel and the prisoner screen share the click-a-zone path (`room_info_text.gd`); S13b owns that hook. |
| 3 | Input conflicts: groups 1 to 5 vs tool keys 1 to 4; door hotkey A vs camera pan A; R rotate vs R repair | High | Medium | Louis decision G1 before S09 (B4). S09 is the only story to rebind; S09b, S13, S03e add keys after it. |
| 4 | `staff_controller.gd` bloat (443 lines) | Medium | Medium | Orders, engagement, carry live in `src/core/command/` and `src/core/combat/`; each story adds at most one call in `_step`. |
| 5 | Tick cost with moving targets and per-edge costs | Medium | Medium | Measure in S03g (crew + barriers), S05b (10 intruders), S15 (full load). |
| 6 | Slice is large (24 of 35 stories) before Louis plays anything | Certain | Medium | It is the minimum for the end-to-end raid; every slice story is S or M; S15a is the earliest honest retest point. If schedule slips, cut (d) then (c) inside the slice. |
| 7 | Orders mattering more than layout | Medium | High (design) | Tune defender Fight and Grit down first (data), at S15a and S15. |
| 8 | Barrier balance and turtling | Medium | Medium | Tune `give_up_breach_seconds` and wall HP first; S15 checks a timber-and-normal-door layout still loses to a determined burglar. |
| 9 | Edge picking at 4 rotations | Medium | Medium | S03j early (B3) with a rotation unit test and screenshots at 2 rotations. |
| 10 | Lighting is in flux (lamp oil retired in art, still in code) | Medium | Low | S06 reads light through one `is_lit(cell)` adapter (gap G5). |

## 8. Traceability and gaps

### 8.1 Story to spec map

| Story | Implements |
|---|---|
| S00 | walls-and-doors 3.3 (note for the lead programmer); spec risk 5 |
| S01 | spec 10; walls-and-doors 2, 4.1, 6 (data keys) |
| S01b | spec 3 (Lookout live, hired from the Table) |
| S02 | spec 3 (Combatant, health ladder), 4 (rolls, Downed, Nerve) |
| S03 | spec 5a; walls-and-doors 1.3, 5 (rules 1, 2, 8), 6 (record, registry, signals, save fields) |
| S03d | walls-and-doors 3.1, 3.2, 3.3 (passability), 3.5 (Trapped source) |
| S03a | walls-and-doors 5 (rules 3 to 7); spec 5 (refunds) |
| S03g | walls-and-doors 3.3; spec 3 (second `NavGrid`), 5a; walls-and-doors 3.5 (stuck) |
| S03j | spec risk 8; walls-and-doors 5 (rule 5, double drag) |
| S03b | walls-and-doors 4.1, 4.2, 4.3 (non-bribe), 3.4 (tailgate formula) |
| S03k | walls-and-doors 4.2 (damage, heard event), 3.4, 3.5 (broken), 2 (repair) |
| S05 | spec 3 (intruder table, burglar), 5 (entrance, schedule, debug keys), 4 (flee) |
| S05b | spec 2 (fog); walls-and-doors 3.8 (fog), 4.4 |
| S05d | spec 3 (Watch), 5 (hidden door, search); walls-and-doors 4.3 (ram, hidden rows) |
| S05e | spec 3 (spy); walls-and-doors 4.2 (bribe), 3.5 (bribed unbar) |
| S06 | spec 6 (sight, pings), 9 (log stub); walls-and-doors 4.2 (heard) |
| S04 | spec 5 (traps table); walls-and-doors 3.8 (traps) |
| S07 | spec 7 (order rule, Move, Seal, paused); spec 5 (seal 3 s) |
| S08 | spec 7 (stances), 4 (fights), 3 (defender recovery) |
| S08b | spec 4 (bind and carry); walls-and-doors 3.2 (carrier passes by role) |
| S09 | spec 7 (selection, smart order); spec risk 2 |
| S09b | spec 7 (Shift, Guard, groups) |
| S10 | spec 8 (zone, furniture, slots, escape); walls-and-doors 3.2 (escaped captive, escort warning) |
| S11 | spec 2 (Ransom, Release), 8 (prisoner outcomes), 9 (log, `kill_witness`) |
| S11b | spec 2 (Recruit), 8 |
| S11c (cut-in) | spec 2 and 12 (Execute) |
| S12 | spec 7, 13 (command evidence) |
| S13 | spec 6 (feed, pings, marker, Tab) |
| S13b | spec 8 (prisoner screen) |
| S03c | walls-and-doors 3.7 (palette), spec risk 9 (weakest link) |
| S03e | walls-and-doors 3.6 (copy, paste), 3.7 (panel, hotkeys, icons, feed lines) |
| S03f | walls-and-doors 3.6 (set zone doors, per-tier default) |
| S14 | spec 13 (unit, trap evidence) |
| S14b | walls-and-doors 1.3, 7; spec 13 (barrier evidence) |
| S15a | this backlog section 5 |
| S15 | spec 13 (experiential, perf), roadmap row 4.5 |

### 8.2 Gaps between the spec, walls-and-doors and the code, with proposed resolutions

| # | Gap | Proposed resolution | Needs Louis? |
|---|---|---|---|
| G1 | **Hotkeys collide.** Groups need 1 to 5, tools use 1 to 4 (`input_setup.gd`). Walls-and-doors 3.7 door hotkey **A** (Auto) is camera pan left (WASD), and **R** is `rotate_piece`. The old S09 cited a "Louis decision 1" on tool keys that no doc records. | Groups keep 1 to 5 (RTS convention, spec 7). Tools move to letters (proposal Z select, X dig, T zone, Delete remove). Door Auto moves from A to U; R stays contextual (rotate only in the furniture tool, repair only with a door selected). | **Yes** |
| G2 | **Who performs a seal.** Spec 5 and 7: a unit's seal order, 3 s at the door. Walls-and-doors 3.7: a panel button and hotkey B set Sealed with no unit. Walls-and-doors 8.1 (may trapped crew unbar themselves) is still open. | Sealing always takes a body: the panel and hotkey post a top-priority `seal_door` job for the nearest allowed crew on the inside (3 s); right-click with a selection does it as an order; unseal the same at 1 s. Per-door "crew may unbar" tick, default off (walls-and-doors 8.1 recommendation). | **Yes** |
| G3 | Walls-and-doors section 8 decisions 2 to 4 (keys are roles, Auto at half lock, no portcullis) are unsigned, and the backlog builds on them. | Build the recommended defaults; all are data or single-flag changes if he says otherwise. Ask for one confirmation together with G1 and G2. | **Yes** (one yes) |
| G4 | Data key names differ: spec 10 has `hidden`, `crew_roles`, `breach.stuck_seconds`, `repair_seconds_door/wall`; walls-and-doors 6 has `visible_to_intruders`, `default_roles`, `controls.trap_stuck_seconds`, per-tier `repair_seconds`, plus `noise_open_radius`, `leaves`, `default_mode`, `allowed_modes`. Spec also says sealed doors can be "bash or bribe" only; walls-and-doors adds ram. | Walls-and-doors wins (spec 5a says so). S01 uses its keys; ram allowed on sealed doors. | No |
| G5 | Spec 6 "standing on a lit room cell is seen". Art README says lamp oil is retired (light from placed lamp furniture), but code and `rooms.json` still run lamp oil and `is_dark`. | S06 reads light through one `LightQuery.is_lit(cell)` adapter, backed by today's `is_dark`; a lighting rework changes only the adapter. | No |
| G6 | Cut order: spec 12 lists a to i; walls-and-doors 6 inserts S03f after b. | Use walls-and-doors order (section 6 above). | No |
| G7 | Spec 12 says 22 stories; walls-and-doors 6 says 19 to 22. | This backlog is the count of record: 35 smaller stories, same scope (splits, not additions) plus two missing stories (G8, G9). Update the spec line when the gate is signed. | No |
| G8 | **Missing story:** hiring a Lookout. Spec 3 says "hired from the Table like Runners", but `StaffRoster` only hires `default_role`. | Added S01b (S). | No |
| G9 | **Missing story:** the S00 feasibility note was buried inside the old S03 (L). | Split out as S00 and scheduled first. | No |
| G10 | Trapped alert was owned by both the old S03d and old S06. | S03g emits `crew_trapped`; S06 turns it into the alert. | No |
| G11 | Old S03b cited "spec section 5a.5", which no longer exists (table moved to walls-and-doors 4.3). Spec 13 pick-chance expectations (90 / 60 / 70 / 80) hold only in Locked mode, but normal, double and hidden default to Auto (95 / 85 / 90). | Rows cite walls-and-doors 4.3; tests set the mode explicitly. | No |
| G12 | Under fog, the Watch's goal "nearest hidden door cell" (spec 3) needs a hint, or it knows something it has not seen. | Hint is an area: the hidden door's cell plus `intruders.json.watch_hint_radius` (3); it searches every wall edge it sees there. Game designer to confirm in S05d. | No |
| G13 | Spec 4 gives the Watch a "sword, 3"; AR-041 delivered a Watchman with a pike. Escaped-captive behaviour (walls-and-doors 3.2) and the escort-route warning had no story. | Weapon id `watch_pike`, damage 3 (data only). Escaped captive and escort warning added to S10. | No |
| G14 | The `MapData.hidden` cell field (M4-S02) is retired by walls-and-doors 5.1. Roadmap row 4.5 still says "one intruder" and "one Holding Cells room". AR-046 and AR-047 still read "on hold" in the art README. | Leave the field in place (save-reserved, nothing reads it). Roadmap and README are housekeeping for their owners; the roadmap gets only a pointer now. | No |

## 9. Final playtest checklist (S15)

- A burglar arrives: do you notice within 5 seconds without looking for it?
- Box-select two Lookouts, right-click the burglar: can you do it in under 3 seconds?
- After the capture, do both Lookouts walk back to what they were doing without being told?
- Do the prisoner buttons explain why one is disabled?
- Does a burglar pick a normal door in a few seconds without a ping?
- Can you tell a normal, secure and vault door apart at a glance, and does the palette say why one costs more?
- With zero orders, does a net trap in a corridor stop a lone burglar more often than not?
- With 3 Runners selected and sent at a burglar, does it feel like a mistake (as intended)?
- Does a Watch patrol feel different from a burglar (search, slower, grouped), and does its bash on a barred door ping a nearby Lookout?
- With a vault door in a timber wall, does the warning tell you the wall is the weak point?
- After a bashed door, do you notice it is broken, and can a Runner repair it?
- Seal a door with a Runner inside: does the Trapped alert appear, and does one click free them?
- Do F1 to F3 plus pause still work, and do orders given while paused run on unpause?


## Addendum (2026-12-16): crew training and Loyalty naming

Louis chose to mix training and hiring (design bible section 5). Not in the first playable slice; blocked until gate KEEP.

| ID | Batch | Story | Type | Size | Depends on | Acceptance |
|---|---|---|---|---|---|---|
| M45-T1 | B6 | **Retrain job.** A Runner can be assigned a `retrain` job in the matching job room: role changes after `training.minutes` (data), costs Coin and Supplies, trainee is off duty meanwhile, cancel refunds half. Keys in `staff.json.training` per role (room, minutes, coin, supplies). | Logic + Integration | M | S01b | Unit: role changes only after the timer, only in the right room; cost paid up front; cancel refunds half; wage switches to the new role at once. Integration: a trained Lookout takes Guard orders. |
| M45-T2 | B9 | **Specialist hiring premium and panel buttons.** Candidates can be specialists at `wage_premium` (data); staff panel gets a Train button per Runner with cost and time. | UI | S | M45-T1 | Screenshots in `production/qa/evidence/m45-training/`: candidate list with specialist wage; Train button with cost and time; trainee shown off duty. |
| M45-T1a | B6 | **Lookout training site link (note on M45-T1).** `staff.json.training.lookout` names `room` "crown_and_rat", `piece` "rat_pit" (`design/recreation.md` 4.2) and `fallback_piece` "guard_post" at x1.5 minutes. While the Crown and Rat is locked, M45-T1 uses the guard post. Add `pit_fight` (default 0) and `bruised_until_tick` to `StaffMember` save fields, and read `fight + pit_fight` and Bruised Grit -2 in the S08 roll; both are 0 until GT-18 lands. The pit itself is GT-18 in `gate-tuning-stories.md`. | Logic | XS | M45-T1, S08 | Unit: with the pit locked, Lookout training targets a guard post at 6 minutes and sets no `pit_fight`; a defender with `pit_fight` 5 rolls with fight 60; save and load keep `pit_fight`. |
| M45-T3 | B1 | **Loyalty naming sweep.** Loyalty is the single happiness stat; rename any `morale` key or label in data and UI to Loyalty (code has none today; hallway keys already renamed in `floors-and-hallways.md`). | Config/Data | XS | none | grep finds no `morale` in `src/` or `assets/data/`. |
