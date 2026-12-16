# Unit Role Readability Spec (Style D)

Art-director part. Palette per AGENTS.md (design-bible 14). Technical limits: `tech-spec.md`. Status: Louis chose style D on 2026-12-16.

## 1. Roster and scope
| Unit | Side | Scope |
|---|---|---|
| Runner, Thug | Guild | NOW |
| Burglar, Spy, Watch patrol | Intruder / Watch | NOW |
| Tinker | Guild | NEXT (fix furniture blend now) |
| Cutpurse, Fixer | Guild | LATER (reuse guild rule) |
| Visitors, rescue parties, captives | Mixed | LATER. Captives: guild palette, desaturated, no props |

## 2. Role table
| Role | Dominant colour | Silhouette cues | Prop |
|---|---|---|---|
| Runner | Ochre tunic #B8854A, pale cap | Pointed cap, forward lean, satchel | Paper or trowel |
| Thug | Brick red #8A3B2E hood and coat | Heavy hood, broad shoulders, wide stance | Club, net, belt lantern |
| Tinker | Bone #D8CBA8 apron over rust brown | Goggles on brow, tool-rack backpack, stoop | Brass gadget or wrench |
| Burglar | Soot body, lifted about 20% lighter than #1A1A1F | Hunched crouch, big loot sack, cap low | Sack, pry-bar |
| Spy | Dark green #2F4A44 cloak | Pointed hood, floor-length cloak, narrow upright | Dagger, rolled map |
| Watch | Watch light #CFE3F0 tabard and helm | Plumed helm, tall spear, upright march | Spear, cold lantern |

## 3. Side colour rule
- Guild: warm only (ochre, brick red, bone, brown leather). No cold tones.
- Intruders: dark cool bodies plus a 2-3 px pale rim (#A9C4BA) on the camera-facing edge and one small accent under about 8% of the silhouette. Burglar accent: candle gold gloves or belt. Spy accent: pale cloak lining. Drop the gold if it reads as interactive.
- Watch: the only owner of #CFE3F0 and cold lantern glow.
- Selection ring stays verdigris #4F8A7B on the ground, never on a body. Role colour sits on the largest garment.

## 4. Style D constraints
- Detail lives in texture and rig. Silhouette and colour block must survive without it.
- Tinker bone apron plus backpack separates it from brown furniture.

## 5. Role-readability test (in-game camera, default zoom)
1. Squint: blur 3-4 px at 50% scale; name side and role in 2 seconds.
2. Greyscale: each unit still separable from floor, furniture and other roles.
3. Context: on slate floor, near table, bunk and crate, in candle pool and in shadow. Tinker is the usual failure.
4. Pass: 5 of 6 roles identified by someone who hasn't seen the sheet. A miss means rework silhouette or colour, not detail.
5. Keep screenshots in `production/qa/evidence/`.
