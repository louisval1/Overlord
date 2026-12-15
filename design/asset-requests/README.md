# Asset requests

Shared queue between Claude, Codex and Louis. One file per asset (or tight set),
named `AR-###-short-name.md`, copied from [_template.md](_template.md).

**Status flow:** `requested` → `in progress` → `delivered` → `approved` (Louis)
— or `changes requested` with a note.

Deliver files to the `Deliver to` path. Placeholders made by Claude in-engine
don't need a request; requests are for art that replaces them.

| ID | Asset | Milestone | Status |
|---|---|---|---|
| AR-001 | Rock and floor tile set | M1 | obsolete: to be re-specified for the Undercroft |
| AR-002 | Worker character (placeholder-plus) | M3 | obsolete: to be re-specified for the Undercroft |
| AR-003 | Command Center console set (room art pilot) | M2 | obsolete (retro-futuristic theme dropped; files in assets/*/rooms/command_center are unused) |
| AR-004 | Barracks room set | M2 | obsolete (retro-futuristic theme dropped) |
| AR-005 | Mess Hall room set | M2 | obsolete (retro-futuristic theme dropped) |
| AR-006 | Generator Room room set | M2 | obsolete (retro-futuristic theme dropped) |
| AR-007 | Storage room set | M2 | obsolete (retro-futuristic theme dropped) |
| AR-019 | Guildmaster's Table room set (Undercroft art PILOT, 3 × 3) | M2 | approved (models delivered) |
| AR-020 | Bone Bunks room set (2 × 3) | M2 | approved (models delivered) |
| AR-021 | Cellar Kitchen room set (3 × 3) | M2 | approved (models delivered) |
| AR-022 | Lamp Cistern room set (2 × 2) | M2 | approved (models delivered) |
| AR-023 | Fence's Hoard room set (2 × 2) | M2 | approved (models delivered) |
| AR-024 | Runner status icons (8, 64 px) | gate tuning | requested |
| AR-030 | Burglar and Gilt-Hands spy (with capture and wound states) | M4.5 | requested |
| AR-031 | Watchman and Watch sergeant | M4.5 | requested |
| AR-032 | Lookout and Runner defender poses | M4.5 | requested |
| AR-033 | Holding Cells zone floor and walls | M4.5 | requested |
| AR-034 | Holding Cells furniture (cot, shackle post, cell door, chair) | M4.5 | requested |
| AR-035 | Hidden and barred doors with states | M4.5 | requested |
| AR-036 | Bell and net traps with states | M4.5 | requested |
| AR-037 | Selection ring, order markers, stance icons | M4.5 | requested |
| AR-038 | Alert pings and event-feed icons | M4.5 | requested |
| AR-039 | Prisoner portrait frames, silhouettes, outcome icons | M4.5 | requested |

## Undercroft room art: where the files are (for wiring into Godot)

All models: glTF binary, metres, Y-up, origin bottom-centre, facing -Z, one file per piece. Each room folder has `model-preview.png` (assembled look) and a matching concept sheet under `assets/concept/rooms/<room>/concept-sheet.png`. Build scripts: `tools/asset-pipeline/blender/<room>.py` (Blender 5.3, headless).

| Room | Footprint (to confirm) | Models folder |
|---|---|---|
| Guildmaster's Table | 3 × 3 | `assets/models/rooms/guildmasters_table/` |
| Bone Bunks | 2 × 3 | `assets/models/rooms/bone_bunks/` |
| Cellar Kitchen | 3 × 3 | `assets/models/rooms/cellar_kitchen/` |
| Lamp Cistern | 2 × 2 | `assets/models/rooms/lamp_cistern/` |
| Fence's Hoard | 2 × 2 | `assets/models/rooms/fences_hoard/` |

Notes: each room has a `floor_*` piece and a vaulted `wall_corner` (about 0.12 m overhang per side). Flames, string pins and similar small parts are separate meshes so they can be hidden or made to flicker. Bone Bunks has occupied/private bunk variants; Fence's Hoard has coin heaps (full, half, sparse) and open/closed chests for fill levels. `assets/*/rooms/command_center/` is retired retro-futuristic art and unused.
