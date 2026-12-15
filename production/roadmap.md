# Overlord — Milestone Roadmap (draft v0.1, for director review)

Rule: build only what the current milestone needs. Each milestone ends with a
report (what was built, how to launch, controls, tests performed, known issues,
next task) in `production/milestones/m<N>-report.md`, and screenshots in
`production/qa/evidence/`. Design source: [design-bible.md](../design/design-bible.md).

| # | Goal | Done when (acceptance) | Automated tests | Manual playtest |
|---|---|---|---|---|
| 0 | Studio and Godot configured; design bible and roadmap drafted | Godot 4.8 opens the project; bible and roadmap approved | — | Open project in editor |
| 1 | Playable map: 64×64 grid of rock/floor blocks, orthographic camera (pan, zoom, 90° rotate), tile hover and click selection, top bar and info panel stubs | Launches to the map at 60 fps; clicking a tile shows its kind in the panel | Grid coordinates ↔ world position; map data loads from file; gdUnit4 installed and running | Pan/zoom/rotate feel; selection accuracy at all 4 angles |
| 2 | Instant digging, room placement by drag, validation, removal with refund, costs | Invalid placements are shown red with a reason; funds change correctly | Every validation rule; cost and refund math; dig rules per rock kind | Placing and removing 10 rooms; error messages are clear |
| 3 | Staff: hire, walk (AStarGrid2D), job queue with type priorities; digging becomes a worker job | Workers dig designated areas on their own; priorities change the order | Pathfinding on test maps; job selection and priority order | 20 workers digging without jams |
| 4 | Funds, Power (capacity vs demand, shutdown order), Supplies, salaries; Rest/Food/Morale needs | Running out of power switches off rooms in the set order; hungry staff go eat | Resource ticks; power shutdown order; need decay and recovery | A 30-minute session stays readable |
| 5 | Research tree (data file), labs make points, unlocks rooms/upgrades, tier 1→2 | Completing a project unlocks its content | Point generation; prerequisites; unlock effects | Can a new player follow the tree? |
| 6 | Visitors via Cover Front, Heat, line-of-sight discovery, guards, cameras, doors | A Journalist seeing a Lab raises Heat; guards escort visitors out | Arrival rate vs Heat; discovery rule; guard response states | Hide the base from 5 visitors |
| 7 | World screen, 6 regions, operations with chance/duration/reward/Heat | Operations resolve and pay out; Heat rises | Success chance formula; payout; Heat | Is the risk/reward choice interesting? |
| 8 | Save/load (JSON, versioned), autosave, settings (audio, video, keys), Windows export | Save, quit, load = identical base; `.exe` runs on a clean PC | Save→load round-trip equality; version migration | Fresh-PC install and play |
| 9 | Final art from Codex, sound, UI polish, tutorial Directives, usability | Playtest list cleared | Regression suite | Two outside playtesters |

Status: M0–M3 built (M3 report: `production/milestones/m3-report.md`; real-window playtest pending).

Risks to watch: 3D wall cut-away readability (M1–M2), pathfinding cost with many
staff (M3), scope growth in M6–M7 (keep them abstract).

Out of scope until stated otherwise: everything in the bible's §13.
