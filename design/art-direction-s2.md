# Art direction: S2 Stylised, painted (current)

Chosen by Louis, 2026-12-17, after the Style D (realistic) pass read as "not detailed enough to be realistic, not cartoonish enough to be cartoony". S2 replaces Style D for **all** art: units, rooms, furniture, floors, rock, walls, doors, props, FX, UI. `art-direction-style-d.md` is superseded (its technical rules on materials and the web build still stand, see below). Palette meanings in design-bible §14 stay: verdigris = information, candle gold = act on this, Watch light (blue-white) = the Watch.

References in `design/art-s2/`: `s2-stylised-painted-scene.png` (the whole-game target, including UI) and `s2-stylised-painted-characters.png`.

## The look in one paragraph
A hand-painted storybook-adventure look: exaggerated but soft shapes, saturated warm colour, loose visible brush strokes, strong warm rim light, bold readable silhouettes. Catacombs are alive with colour: purple-slate rock, warm grey stone with golden mortar highlights, red banners and bunk blankets, glowing orange candles and hearth fire, golden treasure. Nothing is grimy-realistic and nothing is flat toy plastic. Characters have big expressive faces and chunky proportions.

## Rules
1. **Shapes**: slightly exaggerated and rounded: chunky stone blocks with soft bevelled edges, arches a little taller, furniture a little bigger than life. Silhouette first: every piece reads as a black shape at game zoom.
2. **Colour**: saturated and warm-biased. Rock: purple-slate `#4A3F55` to `#2F2838` with lighter purple tops. Stone walls: warm grey-lavender with golden-brown mortar. Floors: dark glossy blue-violet slate with candle reflections. Accents: crimson `#B5322F` (banners, blankets, UI), gold `#E8A93A`, ember orange for flame. Keep value contrast high: floors darker than walls, walls darker than lit props.
3. **Light**: each candle, sconce, hearth and lantern is an emissive piece plus a warm point light with falloff and a faint glossy reflection on the floor. A strong rim light on units and props from the same side (upper left). Unlit areas fade to deep purple, never to flat black.
4. **Painting**: visible soft brush texture in the albedo; no photo grit, no thick black outlines. Wear is suggested (chips, moss, drips), not simulated.
5. **Materials (technical, unchanged)**: one BaseMaterial3D per model, painted 1024 albedo atlas with the shading baked in, optional 1024 normal, constant roughness, metallic 0. The web build runs gl_compatibility (no SSAO, SDFGI, volumetrics). Details in `design/unit-styles/tech-spec.md`.
6. **UI**: ornate dark-crimson and gold frames with filigree corners, painted icons with soft gradients and a warm outline, circular character portraits with expressive faces. Text stays high contrast; art never sits under body text. See the scene mockup bar and panels.
7. **One scale** (1 tile = 1 m, a person about 1.8 m even though proportions are exaggerated), one light direction, consistent texel density per group.
8. **Original work only.**

## Pipeline
Codex generates painted texture sets and builds geometry in Blender with the S2 look (scripts in `tools/asset-pipeline/blender/`), delivering `.glb` and `.png` through `design/asset-requests/` on `codex/` branches. Claude reviews against this document and the scene mockup, wires assets in, and shows Louis real in-game shots at each checkpoint.

## What happens to the Style D work
Style D units (PR 193) are being redone by the unit thread. Wave 1 environment art (PRs 192-203: floors, rock, walls, doors, texture library) is redone in S2 as AR-120 to AR-124. Requests AR-100 to AR-105 are superseded, and the wave 2 requests AR-106 to AR-115 are rewritten for S2.
