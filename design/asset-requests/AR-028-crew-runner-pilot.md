# AR-028: Crew rig pilot: the Runner (also the shared skeleton)

- **Status:** delivered
- **Priority:** P1 (pilot; Lookout, Tinker, Cutpurse, intruders follow once approved). Needed by M3 (live now). Forecast art: made ahead of the code, so only stable designs; wiring into Godot is Claude's job.
- **Intended use:** P1 PILOT for all character art. The Runner is the digger and general worker, seen constantly. This job proves the shared skeleton, animation export and Godot import before the other roles.
- **Dimensions:** Body about 1.6 m, hooded, with a pick on the back and a sack
- **Grid footprint:** 1 x 1
- **Perspective:** 3D model, orthographic camera at isometric angle (about 35 degrees down, 45 degrees around); must read at all 4 rotations
- **Color palette:** AR-019 Undercroft palette (design-bible §14): wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (keep close, not orange), verdigris `#4F8A7B`, candle gold `#E0A84A` emissive only, Watch light `#CFE3F0` only on the Watch
- **Transparency:** none
- **File format:** glTF binary (.glb), one file per piece, metres, Y-up, origin bottom-centre of the footprint, facing -Z, under 1.8k triangles per piece, flat or simple gradient materials, built by a Blender 5.3 script in tools/asset-pipeline/blender/ (see AGENTS.md). Single Codex job, models only (no concept stage; style is approved by AR-019 to AR-023). Add model-preview.png.
- **Deliver to:** assets/models/crew/runner.glb ; script tools/asset-pipeline/blender/crew_runner.py (build the shared rig as a function in tools/asset-pipeline/blender/crew_rig.py)
- **Variants / states:** see Pieces
- **References (original only):** AR-019 to AR-023 style; damp brick catacombs, tallow candles, rope and rough timber. No other games' assets.
- **Notes:** No text or lettering. Original designs only. Branch `codex/ar-028-crew-runner-pilot`. Set Status to `delivered` when done and note the file list.

## Pieces
Rig: ONE shared humanoid armature for all crew and intruders (so animations are reused); roles differ by mesh (hood, tools, cloak) only. Body about 1.6 m (low, hooded, rounded crew silhouettes; reference `/mnt/project-files/undercroft/art/crew-lineup.png`, mood only). Export a single .glb with the rig and these animation clips (names exact, loopable unless noted, 24 fps, under 2 s each): `idle`, `walk`, `dig`, `sleep` (lying down), `carry`, `build`, `downed` (one-shot). Under 3k triangles. Origin at the feet, facing -Z. The pipeline script must be reusable for the other roles. Role mesh: Runner (grey-brown hooded smock, pick, sack, verdigris scarf). Also export `runner_mesh_only.glb` (no animations) for static use. Report triangle count, clip list and rig bone count.

## Delivery
- `assets/models/crew/runner.glb` (1,530 triangles, 17 bones, 1.618 m)
- `assets/models/crew/runner_mesh_only.glb` (1,530 triangles, static)
- `assets/models/crew/model-preview.png` (four isometric views)
- `tools/asset-pipeline/blender/crew_rig.py` and `tools/asset-pipeline/blender/crew_runner.py`

Read back from the GLB at 24 fps and reimported in Blender 5.3.1. Verified loops for `idle`, `walk`, `dig`, `sleep`, `carry`, `build` and a one-shot `downed`. Godot import remains untested.
