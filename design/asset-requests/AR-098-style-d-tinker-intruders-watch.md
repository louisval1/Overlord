# AR-098: Style D units, batch 2: Tinker, Burglar, Spy, Watch

- **Status:** in progress
- **Intended use:** The remaining main units in style D on the same shared skeleton as AR-097 (reuse its rig and script; do not change bone names). Fixes the findings from the mockup: Tinker blended into furniture, Burglar and Spy were hard to see on the slate floor. IntruderView now gets real animated rigs for Spy and Watch (they only had static poses).
- **Dimensions:** Tinker 1.65 m, Burglar 1.6 m crouched, Spy 1.8 m, Watch 1.85 m with spear
- **Perspective:** 3D model, viewed by orthographic camera at isometric angle (about 35 degrees down, 45 degrees around); readable at all 4 rotations
- **Transparency:** none
- **File format:** .glb, ONE file per unit: one skinned mesh, one Skeleton3D, one AnimationPlayer holding every clip (see tech spec section 5 for clip names, frames at 30 fps, loop flags)
- **Style:** Style D (detailed realistic, worn cloth and leather, painted albedo). Look: `design/unit-styles/style-d-detailed.png` and `style-d-in-game-mockup.png`. Role colours, silhouette cues and props: `design/unit-styles/role-readability-spec.md` (binding). Triangles, atlas, skeleton and clips: `design/unit-styles/tech-spec.md` (binding): target 3.5k tris, cap 5k, one 1024 albedo atlas, the shared 30-bone skeleton with identical names and rest pose for every unit, props on socket bones.
- **Grid footprint:** 1 x 1 tile; units about 1.6-1.8 m tall, origin bottom-centre, facing -Z, metres, Y-up
- **References (original only):** see the role spec. No other games assets
- **Notes:** No text. Units must pass the squint and greyscale tests in the role spec at game size. Also deliver `preview.png` (turnaround plus an in-game-size render on slate floor #2A2F36) and the Blender script under `tools/asset-pipeline/blender/`.
- **Deliver to:** `assets/models/units/style_d/tinker.glb`, `burglar.glb`, `spy.glb`, `watch.glb`, `preview.png` (name it `preview_batch2.png`); script extends `tools/asset-pipeline/blender/style_d_units.py`
- **Variants / states:** all: idle, walk, run, strike, downed, carried, bind. Tinker: crew clips (work, mend, repair, haul, eat, sit, sleep, chat_a, chat_b, scared). Burglar, Spy: sneak, flee, pick_lock, steal, captured. Watch: patrol march (walk), strike, captured. Intruders need the pale rim colour and accent from the role spec baked into the texture value contrast
