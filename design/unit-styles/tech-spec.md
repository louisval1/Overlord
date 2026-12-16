# Unit Style D - Tech Spec (crew + intruders)

Proposal, pending approval. Godot 4.8; project.godot: forward_plus desktop, **gl_compatibility on web**, so web sets the budgets.
Today: ~1.1-1.5k tris/pose, one GLB per pose (~700 files), 17-bone rig (crew_rig.py), vertex colours.

## 1. Triangles
- **Target 3.5k, cap 5k** per unit incl. worn gear (~3x today). 40 x 3.5k = 140k tris, fine for web.
- A unit is small on screen in ortho; detail beyond ~4k is sub-pixel.
- **No LOD**: near-constant unit size, LOD costs extra assets and pops. Revisit if zoom range exceeds ~2x (camera limits not checked).
- Props over 500 tris are separate meshes on a socket bone.

## 2. Textures/materials
- One material, **one 1024 painted albedo atlas per unit**. Optional 1024 normal only if art-director confirms it reads at game scale. No metal/rough maps (constant roughness).
- ~1.3 MB/unit VRAM-compressed with mips.
- 1 skinned mesh x 1 material = 1 draw call per unit (~40 total, plus shadows). Skinned meshes do not batch in compat.
- Compat/web: no SSAO/SDFGI/volumetrics; 4 influences/vertex max; enable ETC2/ASTC import for web (verify setting name in 4.8; not in engine-reference).
- Team colour is not baked (see 6).

## 3. Shared skeleton (30 bones)
Identical names, hierarchy and rest pose for every unit; proportions may differ, so clips retarget by name.
- Core 6: `root hips spine chest neck head`
- Legs 8: `thigh shin foot toe` x `.L/.R`
- Arms 10: `clavicle arm forearm hand fingers` x `.L/.R`
- Sockets 6 (non-deforming): `hand_r hand_l back belt carried head_top`
- Keeps today's `arm/forearm/hand/.L/.R` names; old `tool` becomes `hand_r`. Attach props with BoneAttachment3D.

## 4. Delivery: one GLB per unit
`units/<group>/<unit>.glb`: one skinned mesh, one Skeleton3D, all clips as named animations in one AnimationPlayer (~700 files down to ~25). Clip names exactly as section 5.
Code implications (summary):
- staff_view.gd `_build_model`/`_apply_pose`: static-pose branch and `UnitPose.pose_file_key` walk_a/walk_b swap go. unit_models.json drops `poses`; `clips` becomes near-identity.
- intruder_view.gd: remove `pose_mode`, `_apply_static`, pose child nodes and the bound/carried rig hiding (now real clips). Loop exceptions (`downed`, `captured`) move to a per-clip loop table. Add mode-to-clip entries for flee, pick_lock, steal.
- crew_units.py: export one rig with N actions instead of baked per-pose meshes; update `tris < 1500` and `clips == [state]` asserts.
- Use `play(name, custom_blend=0.15)` for transitions.

## 5. Clips (30 fps)
| Clip | Frames | Loop |
|---|---|---|
| idle | 60 | yes |
| walk (one cycle, replaces walk_a/b) | 24 | yes |
| run | 18 | yes |
| strike | 14 | no |
| downed | 30 | no, hold |
| carried | 36 | yes |
| bind | 40 | no |
| **Crew:** work, mend, repair, sharpen, haul, reset_trap, train, guard, patrol | 30-40 | yes |
| eat, drink, read, pray, sit, gamble, chat_a, chat_b, argue, cheer, dance, sad, scared, held, interrogated | 45-60 | yes |
| sleep | 90 | yes |
| **Intruder:** sneak | 32 | yes |
| flee | 16 | yes |
| pick_lock | 60 | yes |
| steal | 30 | no |
| captured | 60 | yes |
Role-specific crew clips are exported only for roles that use them. Loop frames must match; no root motion.

## 6. Readability
In-engine:
- Keep TeamRing for team colour and selection.
- Rim/fresnel via BaseMaterial3D rim or a small spatial shader (cheap in compat); hover pulse. Colours set by art-director.
- Inverted-hull outline via `next_pass`: +1 draw call and ~2x tris per unit, so only after art-director review.
- State tint (downed/captive) via material override.
Baked: painted light/shadow, value contrast against the floor, silhouette-led props. No baked outlines or team colour.
