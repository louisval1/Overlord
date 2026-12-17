# AR-120: Units redone in direction S2 (stylised, painted): all six

- **Status:** in progress
- **Pilot:** Thug and Burglar only. Remaining four await Louis's review.
- **Intended use:** Louis chose direction S2 for the whole game (2026-12-17). The six style D units (merged in PR 193) are replaced with S2 versions: Runner, Thug, Tinker, Burglar, Spy, Watch. Same roles, colours, silhouettes and props as `design/unit-styles/role-readability-spec.md`, but exaggerated and painterly.
- **Look:** `design/unit-styles/directions/s2-stylised-painted-characters.png` (Thug and Burglar turnaround) and `s2-stylised-painted-scene.png` (how they sit in the game). Exaggerated proportions (larger heads, hands and shoulders, shorter legs), soft hand-painted albedo, saturated colour, strong rim light, expressive faces, bold silhouettes that read at game size. Original designs only.
- **Perspective:** 3D model, orthographic camera at isometric angle (about 35 degrees down, 45 around); readable at all 4 rotations
- **Technical (unchanged and binding):** `design/unit-styles/tech-spec.md`: one GLB per unit, one skinned mesh, shared 30-bone skeleton with the same bone names and rest pose, all clips in one AnimationPlayer, target 3.5k tris (cap 5k), one 1024 painted albedo atlas, constant roughness. Reuse `tools/asset-pipeline/blender/style_d_units.py` and the existing clip set so wiring stays the same. Exaggerated proportions are fine, but sockets (`hand_r`, `hand_l`, `back`, `belt`, `carried`, `head_top`) must keep working and the 30 bone names must stay identical across units.
- **Heights (used by code via target_height):** Runner 1.6, Thug 1.7, Tinker 1.7, Burglar 1.6, Spy 1.8, Watch 1.85, measured to the top of the head
- **Deliver to:** `assets/models/units/s2/<unit>.glb` (runner, thug, tinker, burglar, spy, watch), `preview.png` (turnaround plus in-game-size render on slate #2A2F36), script `tools/asset-pipeline/blender/s2_units.py`. Do not overwrite `assets/models/units/style_d/`; Claude swaps the paths in data after review
- **Notes:** No text. Pass the squint and greyscale tests in the role spec. Do Thug and Burglar first as a pilot, push, report, then the other four.
