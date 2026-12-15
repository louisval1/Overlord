# Technical Preferences

<!-- project.yaml at the repo root is the machine-readable source of truth for
     engine, specialists, naming, performance, platform, and testing.framework.
     This file is the human-readable LEGACY FALLBACK: agents and skills resolve
     each key from project.yaml first and fall back here only when the
     project.yaml key is absent. /setup-engine dual-writes both.
     Forbidden patterns and allowed libraries are NOT migrated — they live only
     in this file. Populated by /setup-engine; updated as decisions are made. -->

## Engine & Language

- **Engine**: Godot 4.8
- **Language**: GDScript
- **Rendering**: Forward+ (3D, desktop target; 2.5D fixed-angle orthographic camera)
- **Physics**: Jolt (Godot 4.6+ 3D default; gameplay uses grid logic, physics barely used)

## Input & Platform

<!-- Written by /setup-engine. Read by /ux-design, /ux-review, /test-setup, /team-ui, and /dev-story -->
<!-- to scope interaction specs, test helpers, and implementation to the correct input methods. -->

- **Target Platforms**: PC (Windows first)
- **Input Methods**: Keyboard/Mouse
- **Primary Input**: Keyboard/Mouse (strategy/management)
- **Gamepad Support**: None for now (revisit at Milestone 9)
- **Touch Support**: None
- **Platform Notes**: Mouse-driven; every action also reachable without hover-only UI. 1280x720 minimum window.

## Naming Conventions

- **Classes**: PascalCase (e.g., `RoomPlacer`)
- **Variables**: snake_case (e.g., `move_speed`); functions snake_case too
- **Signals/Events**: snake_case past tense (e.g., `room_placed`)
- **Files**: snake_case matching class (e.g., `room_placer.gd`)
- **Scenes/Prefabs**: snake_case matching the file (e.g., `room_placer.tscn`)
- **Constants**: UPPER_SNAKE_CASE (e.g., `TILE_SIZE`)

## Performance Budgets

- **Target Framerate**: 60 fps
- **Frame Budget**: 16.6 ms
- **Draw Calls**: [TO BE CONFIGURED — set once the first full base is on screen]
- **Memory Ceiling**: [TO BE CONFIGURED]

## Testing

- **Framework**: gdUnit4 (free, MIT; added at Milestone 1 via /test-setup)
- **Minimum Coverage**: Rules and formulas (costs, validation, needs, research) — no % target
- **Required Tests**: Placement validation, costs, resource and power math, job assignment, research unlocks, save/load round-trip

## Forbidden Patterns

<!-- Add patterns that should never appear in this project's codebase -->
- [None configured yet — add as architectural decisions are made]

## Allowed Libraries / Addons

<!-- Add approved third-party dependencies here -->
- [None configured yet — add as dependencies are approved]

## Architecture Decisions Log

<!-- Quick reference linking to full ADRs in docs/architecture/ -->
- [No ADRs yet — use /architecture-decision to create one]

## Engine Specialists

<!-- Written by /setup-engine when engine is configured. -->
<!-- Read by /code-review, /architecture-decision, /architecture-review, and team skills -->
<!-- to know which specialist to spawn for engine-specific validation. -->

- **Primary**: godot-specialist
- **Language/Code Specialist**: godot-gdscript-specialist (all .gd files)
- **Shader Specialist**: godot-shader-specialist (.gdshader files, VisualShader resources)
- **UI Specialist**: godot-specialist (no dedicated UI specialist — primary covers all UI)
- **Additional Specialists**: godot-gdextension-specialist (GDExtension / native C++ bindings only)
- **Routing Notes**: Invoke primary for architecture decisions, ADR validation, and cross-cutting code review. Invoke GDScript specialist for code quality, signal architecture, static typing enforcement, and GDScript idioms. Invoke shader specialist for material design and shader code. Invoke GDExtension specialist only when native extensions are involved.

### File Extension Routing

<!-- Skills use this table to select the right specialist per file type. -->
<!-- If a row says [TO BE CONFIGURED], fall back to Primary for that file type. -->

| File Extension / Type | Specialist to Spawn |
|-----------------------|---------------------|
| Game code (.gd files) | godot-gdscript-specialist |
| Shader / material files (.gdshader, VisualShader) | godot-shader-specialist |
| UI / screen files (Control nodes, CanvasLayer) | godot-specialist |
| Scene / prefab / level files (.tscn, .tres) | godot-specialist |
| Native extension / plugin files (.gdextension, C++) | godot-gdextension-specialist |
| General architecture review | godot-specialist |
