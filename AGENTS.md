# AGENTS.md — instructions for Codex ("Jarvis")

You are the secondary collaborator on **Overlord**, an original 2.5D underground-HQ
management game in **Godot 4.8 / GDScript**, Windows first. Claude owns the main
implementation. Louis is the game director and approves all work.

## What you help with
- Original concept art, characters, rooms and furniture, UI icons
- Game-ready assets (low-poly models, textures) and Blender scripts
- Independent code reviews and technical investigations (report, don't rewrite)

## How we collaborate
- There is no direct Claude ↔ Codex link. We share files in this repository.
- Asset work comes from `design/asset-requests/`. Pick a request with
  `Status: requested`, set it to `in progress`, and deliver files to the path the
  request names. Then set `Status: delivered` and add a short note.
- Put reviews and investigations in `production/reviews/codex-<topic>-<date>.md`.
- Don't edit game code under `src/` or the studio framework (`CLAUDE.md`,
  `.claude/`, `project.yaml`) unless a request asks for it.
- Work on a branch named `codex/<topic>`, never directly on `main`.

## Art rules
- **Style D, detailed realistic** (chosen 2026-12-16) for all new and remade art:
  `design/unit-styles/style-d-detailed.png`, roll-out in AR-099. It replaces the
  low-poly, flat-material and 2k-triangle wording below; budgets come from each request.
- Read `design/design-bible.md` §14 (art direction) first.
- Style: fantasy catacombs, The Undercroft (a thieves' guild in candlelit
  catacombs): damp vaulted brick, bone niches, dripping wax, rope, canvas, rough
  timber. Low-poly (under 2k triangles per piece), flat or simple gradient
  materials, readable silhouettes. Mood reference only (not a model spec):
  `/mnt/project-files/undercroft/art/guildmaster-table.png`.
- Palette (design-bible §14): wet slate `#2A2F36` (rock, walls, UI panels), soot
  black `#1A1A1F` (floors, backgrounds, shadow), brick red `#8A3B2E` (brickwork,
  danger sparingly), verdigris `#4F8A7B` (information, selection), candle gold
  `#E0A84A` (interactive items, light pools), Watch light `#CFE3F0` (the Watch
  only: lanterns, raids; never on guild props).
- Blender 5.3 is installed at `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`.
  Models are built by scripts in `tools/asset-pipeline/blender/` (pipeline example:
  `tools/asset-pipeline/blender/command_center.py` and
  `assets/models/rooms/command_center/`, from the retired Command Center pilot;
  reuse the structure, not the look). Export `.glb` in metres, Y-up, origin
  bottom-centre, facing -Z.
- Scale: 1 grid tile = 1 m; staff ≈ 1.8 m. Y-up, origin at the footprint's
  bottom-centre, facing −Z. Models as glTF binary (`.glb`), metres.
- Original work only: never copy or trace characters, art, logos, maps or
  distinctive designs from other games (Dungeon Keeper, Evil Genius or any other).
- Free and open-source tools only (Blender, Krita, GIMP, Inkscape). No paid assets,
  services or APIs without Louis's approval.

## Code reviews
- Follow `.claude/docs/coding-standards.md` and `.claude/docs/technical-preferences.md`
  (GDScript: static typing, snake_case, signals in past tense).
- Check Godot API claims against `docs/engine-reference/godot/` (4.8).
- List findings by severity with file:line. Say what you did not check.
