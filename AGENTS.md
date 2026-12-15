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
- Read `design/design-bible.md` §14 (art direction) first.
- Style: stylised 1960s–70s retro-futurism, low-poly, readable silhouettes.
- Palette: charcoal `#2B2D31`, dark navy `#16213A`, teal `#2EC4B6` (light, info),
  amber `#F2A541` (interactive, alerts), signal red `#D7263D` (danger, sparingly).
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
