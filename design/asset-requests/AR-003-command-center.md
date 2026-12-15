# AR-003: Command Center console set (PILOT for all room art)

- **Status:** obsolete (retro-futuristic theme dropped). Superseded by AR-019. Prior status: stage 2 approved by Claude 2026-12-15 (Louis to confirm); files are in assets/models/rooms/command_center/. Wiring notes: floor_3x3 and wall_corner are 3 m footprint (wall_corner overhangs 0.12 m each side for wall thickness); origins bottom-centre; console 3x1x1.4 m, wall_screen 2x1.2 m, chair 0.7 m; unlit materials named by piece (emissive teal on screens). Console faces -Z per request, verify in-engine.
- **Stage 2 note:** Exported five GLBs under 2,000 triangles each and rendered model-preview.png with command_center.py. Override Radar and CRT glass with dark materials for unpowered screens.
- **Delivery note:** The concept sheet shows the powered room and front and side views of all three pieces with screens off.
- **Intended use:** Furniture auto-placed inside the Command Center room (Milestone 2). The base's landmark.
- **Dimensions:** Main console 3 m wide × 1 m deep × 1.4 m tall; wall screen 2 × 1.2 m; chair 0.7 m
- **Grid footprint:** Main console 3 × 1; screen wall-mounted 2 × 0; chair 1 × 1
- **Perspective:** 3D model, orthographic camera at isometric angle
- **Color palette:** Charcoal `#2B2D31` body, amber `#F2A541` buttons, teal `#2EC4B6` emissive screens
- **Transparency:** none (emissive materials for screens)
- **File format:** Stage 1: one .png concept sheet (1254 px, built-in image generation). Stage 2 (only after Claude approves stage 1): .glb, one file per piece, built by script (Python/Blender CLI if available; no paid tools), origin bottom-centre, facing -Z, metres
- **Deliver to:** Stage 1 `assets/concept/rooms/command_center/concept-sheet.png`; Stage 2 `assets/models/rooms/command_center/`
- **Variants / states:** screens on / off (unpowered)
- **References (original only):** 1960s mission-control desks, round CRT screens, toggle-switch banks
- **Notes:** Must read clearly at 4 camera rotations.

## Stages (pilot)
1. **Concept sheet:** isometric (~35° down, 45° around) view of the whole 3×3 room (floor, bulkhead walls, main console, wall screen, chair) plus orthographic front/side of each piece. Original design, palette above, no text on screens. Branch `codex/room-command-center`. Set Status to `delivered (stage 1)`.
2. **Models:** only after Claude replies approved. Low-poly, ≤ 2k triangles per piece, flat or simple gradient materials.
Room footprint 3 × 3 (proposed; may change). Wiring into Godot is Claude's job, not Codex's.
