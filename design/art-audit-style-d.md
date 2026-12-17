> **Update 2026-12-17:** Louis chose S2 (stylised painted) over Style D for all art. This audit's priorities and groups still apply; read "Style D" as S2 and see `art-direction-s2.md`. Redo requests: wave 1 AR-120 to AR-124, wave 2 AR-106 to AR-115 (rewritten for S2).

# Art audit against Style D (2026-12-16)

Verdict: everything delivered so far (AR-019 to AR-095) is the old low-poly storybook look: flat colours, chunky bevels, candy teal and cream, clean surfaces. Nothing passes Style D. Units are redone in their own thread (AR-096 follow-up). Counts are files (png and glb) under `assets/`.

"Size" is relative build effort: S = about one Codex session, M = a few, L = a long batch.

| Pri | Group | Where | Files | What is wrong | Redo plan | Size |
|---|---|---|---|---|---|---|
| 1 | **Texture library** (new) | `assets/textures/style_d/` | 0 | does not exist; every model uses flat colours | AR-100: seamless painted PBR sets for stone, brick, wet slate, timber, cloth, leather, metal, moss. Everything below reuses it | M |
| 2 | **Floors and hallway surfaces** | `models/floors`, `models/hallway`, `models/zones` | 90 | flat tile colours, no wear or gloss, biggest area on screen | AR-101: 7 floor types plus zone foundations with glossy wet slate, grout, wear | M |
| 3 | **Rock, ore, bedrock** | `models/tiles` | 40 | smooth faceted blocks | AR-102: carved rough rock with moss and damp, ore veins that glint | M |
| 4 | **Walls (4 tiers) and posts, rubble** | `models/walls` | 27 | cartoon brick and cube posts | AR-103: weathered brick, timber, reinforced, vault, with chipped caps and rubble | M |
| 5 | **Doors and arches** | `models/doors` | 36 | cartoon planks with X braces | AR-104: iron-banded doors per tier, true stone arches (as in the mockup) | M |
| 6 | **Room furniture** (bunks, tables, kitchen, hoard, cells, crypt, nook, rec room) | `models/rooms`, `models/dressing`, `models/cosmetics` | 246 | candy-coloured toy furniture | AR-106 to AR-112: one batch per room family, with candles, wax, rope, grime | L |
| 7 | **Traps and guardians** | `models/traps`, `models/guardians` | 51 | toy-like | AR-114: traps armed and sprung, in metal and timber | S |
| 8 | **Loot** | `models/loot` | 25 | toy-like | AR-115 | S |
| 9 | **Lamps, sconces, candles and light FX** | `models/lamps`, `assets/fx/strips` | 34 | flat flames | AR-113: painted flame strips, wax drips, Watch light sweep | S |
| 10 | **UI chrome** (frames, buttons, panels, cursors) | `ui/chrome`, `ui/panels`, `ui/hud`, `ui/toolbar`, `ui/screens`, `ui/branding` | 119 | gold-bevel cartoon frames | AR-120: aged iron, dark wood and brass frames. **Coordinate with the menu-rework thread** | M |
| 11 | **Icons** (needs, orders, stances, resources, status, markers, factions, loot) | `ui/icons`, `ui/command`, `ui/status_icons`, `ui/markers`, `ui/directives`, `ui/events` | 267 | flat cream glyphs with thick outline | AR-121: small painted objects, readable at 32-64 px | L |
| 12 | **Portraits and prisoner cards** | `ui/portraits`, `ui/prisoners`, `ui/cards` | 85 | stylised heads | AR-122: painted busts matching the style D sheet | M |
| 13 | **Furniture thumbnails** | `ui/furniture_thumbs` | 100 | rendered from old models | regenerate by script after row 6 (no Codex job) | S |
| 14 | **Research and status board art** | `ui/research`, `ui/status_board` | 212 | old icon look | AR-123, after icons settle | L |
| - | Units (crew, intruders, Watch, prisoners) | `models/units`, `models/crew`, `models/intruders` | 350 | old look | separate thread, already in progress | - |

## Order and phase gates
Wave 1 (rows 1-5) changes the whole scene at once, since floors, rock, walls and doors are most of every screenshot. After wave 1 Louis gets a playtest build and a screenshot to sign off before wave 2 (rows 6-9, the rooms). Wave 3 is the UI (rows 10-14), timed with the menu rework.

## Risks to watch
- Performance: more detail means bigger textures. Budget a texture atlas per group, 1k-2k maps, and test the web build size (Pages deploy) after each wave.
- Style drift between Codex sessions: every request points at `design/art-direction-style-d.md` and the mockup, and Claude reviews each delivery side by side against it.
- Readability: realism must not hide gameplay state. The existing clarity overlay and the verdigris/gold/blue-white colour roles stay.
