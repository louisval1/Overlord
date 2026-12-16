# Overlord (The Undercroft) — Milestone Roadmap (draft v0.2, for director review)

> **Current design lives in [the GDD](../design/GDD.md).** If this file disagrees with the GDD, the GDD wins. This file keeps the detail and the history.

Rule: build only what the current milestone needs. Each milestone ends with a
report (what was built, how to launch, controls, tests performed, known issues,
next task) in `production/milestones/m<N>-report.md`, and screenshots in
`production/qa/evidence/`, plus a public devlog post (`devlog/README.md` has the checklist). Design source: [design-bible.md](../design/design-bible.md);
depth: `design/theme-undercroft/`.

Each row names the **first version** (minimum viable Undercroft). Items marked
*Later* are the full design and sit after M9 (systems-and-loops §13.2).

| # | Goal | Done when (acceptance) | Automated tests | Manual playtest |
|---|---|---|---|---|
| 0 | Studio and Godot configured; design bible and roadmap drafted | Godot 4.8 opens the project; bible and roadmap approved | — | Open project in editor |
| 1 | Playable map: 64×64 grid of rock/floor blocks, orthographic camera (pan, zoom, 90° rotate), tile hover and click selection, top bar and info panel stubs | Launches to the map at 60 fps; clicking a tile shows its kind in the panel | Grid coordinates ↔ world position; map data loads from file; gdUnit4 installed and running | Pan/zoom/rotate feel; selection accuracy at all 4 angles |
| 2 | Instant digging, room placement by drag, validation, removal with refund, costs | Invalid placements are shown red with a reason; costs change correctly | Every validation rule; cost and refund math; dig rules per rock kind | Placing and removing 10 rooms; error messages are clear |
| 3 | Crew: hire, walk (AStarGrid2D), job queue with type priorities; digging becomes a Runner job | Runners dig designated areas on their own; priorities change the order | Pathfinding on test maps; job selection and priority order | 20 Runners digging without jams |
| 4 | Coin, Lamp oil (capacity vs demand, rooms go dark in set order), Supplies, wages; Rest/Food/Loyalty needs with the low-Loyalty informing rule. Undercroft names in data (8 rooms, 4 roles); `level` and reserved cell fields (`wet`, `support`, `hidden`, fittings) | Running out of oil darkens rooms in the set order; hungry crew go eat; a very-low-Loyalty crew member can be flagged as an informer | Resource ticks; oil shutdown order; need decay and recovery; Loyalty rule; cell fields round-trip as plain data | A 30-minute session stays readable |
| **4.5** | **Intruders and command.** Three intruders (burglar, Gilt-Hands spy, Watch patrol) with fog of knowledge, wall and door tiers with per-door controls, live sighting, select any unit (click, box, groups 1–5) and order it (move, attack, capture, guard, hold, seal door); unit returns to its previous job after the order; stances (Capture, Kill, Hold); once-per-second fight roll; Downed and captured states; doors; bell and net traps; one Holding Cells room; event feed and alert pings | A burglar walks your layout, you see it, box-select two Lookouts, and they net it and carry it to a cell; both then go back to their jobs | Order queue beats the job board, then hands back; stance rules; hit-chance formula; capture needs a free cell; door states block paths; repath to a moving target | Does a good layout with zero orders stop the burglar? Do orders feel light? |
| ↳ 4.5 | Built: [m45-report.md](milestones/m45-report.md) (all 35 stories merged; raid retest with Louis still open). Backlog: [m45-stories.md](milestones/m45-stories.md) | | | |
| 5 | Research tree (data file): Arcane Lore, Alchemy, Craft; Tinkers in the Cartographer's Crypt make points; unlocks rooms, traps, upgrades, tier 1→2 | Completing a project unlocks its content | Point generation; prerequisites; unlock effects | Can a new player follow the tree? |
| 6 | Visitors through entrances (fences, recruits, informants) with the Door Book; global Watch Suspicion and its ladder; spies (disguise, unmask, Detain), Watch search parties and raids as live intruders; more traps and guardians; captive choices (interrogate, ransom, double agent, recruit, trade, execute, release) and rescue parties. *Later:* per-district Suspicion, mole hunt, plants | A fence who sees past the public route raises Suspicion; a search party walks in and leaves, is captured or is killed, with the right Suspicion change; a raid can be repelled live | Arrival rate vs Suspicion; sight rule; search `P_found`; captive outcomes; rescue chance | Defend against a small raid with a safe margin |
| 7 | Supply runs as cards (target, crew, risk) from the Long Table across 3 districts; returns coin, materials, blueprints, recruits; fences and the price formula. *Later:* districts 4–6, full heist planner, faction contracts, favours, betrayals | A run resolves off-map and pays out; crew away are absent from the job board; Suspicion rises | Risk formula; payout; Suspicion gain; crew-away state | Is the risk/reward choice interesting without pulling focus from the map? |
| 8 | Save/load (JSON, versioned), autosave, settings (audio, video, keys), Windows export | Save, quit, load = identical lair, including orders, captives and runs in flight; `.exe` runs on a clean PC | Save→load round-trip equality; version migration | Fresh-PC install and play |
| 9 | Final art from Codex, sound, UI polish, tutorial Directives (first-30-minute ramp), 6 events, the Crown Ledger finale (3 stages: dig to the vault, survive the great raid). *Later:* remaining events, endless mode, full 5-stage finale, stacked levels | Playtest list cleared | Regression suite | Two outside playtesters |

Status: M0–M4 built (M4 report: `production/milestones/m4-report.md`); M0–M3 merged, M3 theme-neutral (M3 report:
`production/milestones/m3-report.md`; real-window playtest pending). The M3 kill
condition (is building fun on its own?) is judged before M4.5 starts and must not
wait for combat.

Risks to watch: scope growth is now the top risk (M4.5 adds roughly one
milestone; M6 and M7 remain large: split into a/b if needed); first-time player
overload (one new system per 10 minutes); orders mattering more than layout
(lower defender combat numbers, not traps); 3D wall cut-away readability;
pathfinding cost with many crew plus intruders.

Out of scope until stated otherwise: everything in the bible's §13.
