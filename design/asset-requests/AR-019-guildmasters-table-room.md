# AR-019: Guildmaster's Table room set (PILOT for all Undercroft room art)

- **Status:** stage 2 approved by Claude 2026-12-15 (Louis to confirm). Wiring notes: origins bottom-centre, metres, facing -Z; map_table 2x1x1.05 m (0.9 m top plus markers); wall_corner 3.12 m (0.12 m overhang); floor_3x3 0.1 m thick; flames, string pins and heist markers are separate hideable meshes. Style notes for AR-020 to AR-023: brick reads slightly more orange than #8A3B2E (desaturate a little), flames should be emissive candle gold, keep wall_corner under 1.8k tris.
- **Stage 2 delivery:** Exported ten GLBs and `model-preview.png` to `assets/models/rooms/guildmasters_table/` with `guildmasters_table.py`. Hide the Flames, StringPins or HeistMarkers child meshes for alternate states.
- **Delivery note:** Saved the 1254 × 1254 isometric room and orthographic piece views to `assets/concept/rooms/guildmasters_table/concept-sheet.png` for review.
- **Intended use:** Furniture auto-placed inside the Guildmaster's Table room (the guild's heart, one only). Must read as "heist planning, candlelit crypt" from the game's isometric camera. Replaces the retired AR-003.
- **Dimensions:** Map table 2.0 m wide × 1.0 m deep × 0.9 m tall; wall map 2.0 × 1.3 m, 0.08 m thick; framed portrait 0.8 × 1.0 m with noose hanging 0.4 m below the frame; skull-niche shelf 1.0 m wide × 0.35 m deep × 1.6 m tall (recessed look, bone and skull relief); candle stand 0.3 m footprint × 1.2 m tall (a second short 0.5 m table-candle cluster as a variant); chair 0.6 × 0.6 × 1.1 m (high carved back); floor section 3 × 3 m, 0.1 m thick; vaulted wall corner 3 m per side, 2.6 m tall, with a rib vault springing from the corner (overhang 0.12 m each side for wall thickness)
- **Grid footprint:** Room 3 × 3 tiles (minimum size). The sims doc (`design/theme-undercroft/systems-and-loops.md`) gives no minimum sizes; 3 × 3 is the current Command Center value in `assets/data/rooms.json`, which the Guildmaster's Table replaces. Confirm against the new room data. Table 2 × 1; wall map, portrait and skull niche wall-mounted (n × 0); candle stand 1 × 1 (0.3 m); chair 1 × 1
- **Perspective:** 3D model, viewed by orthographic camera at isometric angle (≈35° down, 45° around)
- **Color palette:** Wet slate `#2A2F36` walls and vault ribs; soot black `#1A1A1F` flagstone floor and shadow; brick red `#8A3B2E` brick infill, string and noose-portrait cloak; candle gold `#E0A84A` flames (emissive), brass pins and frame trim; verdigris `#4F8A7B` a touch on the chair upholstery or map rivers only; rough timber browns derived from brick red desaturated for table and chairs; parchment `#C9B48A` for the maps. Watch light `#CFE3F0` is NOT used in this room
- **Transparency:** none (flames are small emissive meshes, no alpha)
- **File format:** Stage 1: one .png concept sheet (1254 px, built-in image generation). Stage 2 (only after Claude approves stage 1): .glb, one file per piece, built by script, origin bottom-centre, facing -Z, metres (see AGENTS.md "Art rules")
- **Deliver to:** Stage 1 `assets/concept/rooms/guildmasters_table/concept-sheet.png`; Stage 2 `assets/models/rooms/guildmasters_table/` (`.glb` per piece, `model-preview.png`); script `tools/asset-pipeline/blender/guildmasters_table.py`
- **Variants / states:** candles lit (default) / unlit; wall map with and without string pins (tier 2 "map wall" upgrade); table with and without the 3 heist-token markers
- **References (original only):** `/mnt/project-files/undercroft/art/guildmaster-table.png` is MOOD ONLY (damp vaulted brick, bone niches, dripping candles, wet flagstones); do not copy its map, portrait, framing or layout. Real-world: medieval cellar vaults, ossuaries, chart tables, wax-crusted candle stubs
- **Notes:** No text or lettering anywhere (map is abstract streets and rivers, portrait is a faceless or stylised bust). Must read clearly at 4 camera rotations: keep the table and wall pieces readable from the back, and keep the vault corner usable on any of the room's four corners. Low-poly (under 2k triangles per piece), flat or simple gradient materials, no photoreal textures. Wet look on the floor by darker slate plus a few gold reflection quads, not real reflections.

## Pieces (stage 1 and 2)
1. Map table (carved timber, chart top, 3 small red markers)
2. Wall map (pinned city map, red string between brass pins)
3. Framed portrait with noose (gold frame, hanging rope loop)
4. Skull-niche shelf (arched recess, shelves with skulls and crossed bones)
5. Candle stands (tall iron stand with wax drips; short table cluster)
6. Chairs (high carved back, 2 variants: plain, cloaked)
7. Floor section (3 × 3 flagstones, wet slate and soot black)
8. Vaulted wall corner (brick infill, slate ribs, one bone-niche arch)

## Stages (pilot)
1. **Concept sheet:** isometric (~35° down, 45° around) view of the whole 3 × 3 room on the LEFT; orthographic front and side views of each piece on the RIGHT, matching the layout of `assets/concept/rooms/command_center/concept-sheet.png`. Original design, palette above, no text. Branch `codex/room-guildmasters-table`. Set Status to `delivered (stage 1)`.
2. **Models:** only after Claude replies approved. Per-piece `.glb` via a Blender 5.3 script plus an isometric `model-preview.png` of the assembled room, following the Command Center pipeline.
Wiring into Godot is Claude's job, not Codex's. Establishes the Undercroft style that AR-020 to AR-023 reuse.
