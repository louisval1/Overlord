# Art direction: Style D (detailed realistic) - SUPERSEDED by art-direction-s2.md (2026-12-17)

Decided by Louis, 2026-12-16: the unit sheet "D Detailed realistic" wins, and every other asset follows it. This supersedes the "low-poly, flat or simple gradient materials" rule in design-bible §14 and AGENTS.md. Palette, scale and the colour-meaning rules in §14 still stand.

References (in this folder): `style-d-detailed.png` (units), `style-d-in-game-mockup.png` (the target for a whole scene), `before-after.png` (old vs new).

## The look in one paragraph
Dark, damp, hand-painted realism. Believable proportions, worn and weathered surfaces, every material reads as itself: chipped stone, mossy mortar, split timber, stained canvas, scuffed leather, tarnished brass. Light is the drama: small warm candle pools (candle gold) on wet, glossy slate floors, deep soot-black shadow between them, and cold Watch light (`#CFE3F0`) only where the Watch is. Nothing is clean, nothing is flat-coloured.

## Rules
1. **Materials**: painted albedo carries the light and shading (the web build runs gl_compatibility: no SSAO, SDFGI or volumetrics, only candle-glow lights). One BaseMaterial3D per model, 1024 albedo atlas, optional 1024 normal only if it reads at game scale, constant roughness and metallic 0, matching the unit tech spec (design/unit-styles/tech-spec.md). No flat single-colour materials and no cartoon outline. Wear is mandatory: edge chipping, grime in crevices, moss and damp near the floor, wax drips near candles.
2. **Geometry**: higher detail than before. Hero pieces up to about 8k triangles, small props 1-3k, floors and walls rely on normal maps. Silhouette still reads first: each piece must be recognisable as a black shape at game zoom.
3. **Colour roles unchanged**: verdigris = information or selection, candle gold = act on this, blue-white = the Watch. Brick red stays for brick and danger only. Colours are muted and warm-biased overall; the saturated candy teal and cream of the old bunks go.
4. **Light**: emissive candle, lantern and sconce pieces carry the warm pools. Floors are glossy-wet so lights reflect (see the mockup). Rock outside the base stays near-black.
5. **UI art** (frames, buttons, icons, portraits, cards): the same hand-painted realism in a flat 2D form. Frames look like aged iron, dark wood and brass; icons are small painted objects with soft shading and a dark edge for legibility, not flat glyphs. Text stays high-contrast and legible; art never sits under body text.
6. **Consistency across a set**: one lighting direction (upper left, 35 degrees down, matching the camera), one grime level, one texel density (about 256 px per metre for floors and walls, 512 for hero furniture).
7. **Original work only**, as before.

## How it is built (pipeline)
The game is true 3D with a rotatable orthographic camera, so models stay as `.glb` (camera rotation keeps working). What changes is the surface and the detail:
- Codex generates painted, seamless texture sets (stone, brick, timber, cloth, leather, metal, moss) with built-in image generation, plus normal and roughness maps derived from them.
- Codex rebuilds geometry in Blender where the silhouette needs more detail (arches, doors, bunks, tables) and applies the texture sets. Textures live in `assets/textures/style_d/` and are shared across models, so the repo does not grow with every piece.
- UI art and icons are painted 2D images, as now, redone in the new look.
- Claude reviews each delivery against this document and the mockup, then wires it in.
