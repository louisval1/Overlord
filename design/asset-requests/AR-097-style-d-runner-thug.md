# AR-097: Style D units, batch 1: shared rig, Runner, Thug

- **Status:** in progress
- **Intended use:** Replaces the one-GLB-per-pose Runner and Thug models. Batch 1 also defines the shared 30-bone skeleton and the clip set every later unit reuses, so Claude can rewire the unit views once and review the pipeline before batch 2 (AR-098).
- **Dimensions:** Runner 1.6 m, Thug 1.7 m
- **Perspective:** 3D model, viewed by orthographic camera at isometric angle (about 35 degrees down, 45 degrees around); readable at all 4 rotations
- **Transparency:** none
- **File format:** .glb, ONE file per unit: one skinned mesh, one Skeleton3D, one AnimationPlayer holding every clip (see tech spec section 5 for clip names, frames at 30 fps, loop flags)
- **Style:** Style D (detailed realistic, worn cloth and leather, painted albedo). Look: `design/unit-styles/style-d-detailed.png` and `style-d-in-game-mockup.png`. Role colours, silhouette cues and props: `design/unit-styles/role-readability-spec.md` (binding). Triangles, atlas, skeleton and clips: `design/unit-styles/tech-spec.md` (binding): target 3.5k tris, cap 5k, one 1024 albedo atlas, the shared 30-bone skeleton with identical names and rest pose for every unit, props on socket bones.
- **Grid footprint:** 1 x 1 tile; units about 1.6-1.8 m tall, origin bottom-centre, facing -Z, metres, Y-up
- **References (original only):** see the role spec. No other games assets
- **Notes:** No text. Units must pass the squint and greyscale tests in the role spec at game size. Also deliver `preview.png` (turnaround plus an in-game-size render on slate floor #2A2F36) and the Blender script under `tools/asset-pipeline/blender/`.
- **Deliver to:** `assets/models/units/style_d/runner.glb`, `thug.glb`, `preview.png`; shared rig reference `assets/models/units/style_d/rig_reference.glb`; script `tools/asset-pipeline/blender/style_d_units.py`
- **Variants / states:** clips for both: idle, walk, run, strike, downed, carried, bind, plus the crew clips from the tech spec (work, mend, repair, haul, guard, patrol, eat, drink, sit, sleep, chat_a, chat_b, scared, held). Thug also has a lantern lit/hidden mesh and a hood
