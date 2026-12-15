# AR-040: Intruders: rival burglar and Gilt-Hands spy (with capture and wound states)

- **Status:** delivered
- **Intended use:** The two lone intruder units of M4.5 (live defence), walking the real tunnels under the isometric camera. Must read at the widest zoom-out: the burglar as a hunched thief with a sack, the spy as a slim figure in a plain cloak with a faint gilt glove. Hostile units read colder and sharper than the warm crew. Placeholders (type-coloured capsules) are in use until this lands; the model path is data, so no code change.
- **Dimensions:** Standing height 1.7 m (burglar stooped, 1.55 m), body footprint 0.5 × 0.5 m, sack 0.45 × 0.3 × 0.35 m; crouched/bound pose 1.0 m tall; carried (slung) pose 1.1 × 0.4 × 0.4 m
- **Grid footprint:** 1 × 1 tile (unit stands on one cell, 1 tile = 1 m)
- **Perspective:** 3D model, viewed by orthographic camera at isometric angle (≈35° down, 45° around); must read at all 4 camera rotations (no single-angle silhouette tricks)
- **Color palette:** wet slate `#2A2F36` and soot black `#1A1A1F` clothing; brick red `#8A3B2E` the burglar's scarf; candle gold `#E0A84A` the spy's single gilt glove and a tiny gilt ring (emissive-free); parchment `#C9B48A` sack cloth; verdigris `#4F8A7B` buckles. Watch light `#CFE3F0` is NOT used on these units
- **Transparency:** none
- **File format:** .glb (one file per unit and pose)
- **Deliver to:** `assets/models/units/intruders/` (`burglar_<pose>.glb`, `spy_<pose>.glb`, `overlay_net_wrap.glb`, `overlay_rope_bind.glb`, `overlay_dazed_stars.glb`); preview `assets/models/units/intruders/model-preview.png`; script `tools/asset-pipeline/blender/intruders.py`
- **Variants / states:** per unit, 6 poses as separate static files: `idle`, `walk_a`, `walk_b` (alternate frames, swapped by code), `strike` (cudgel or knife swing), `downed` (lying, 0.4 m tall), `bound` (kneeling, wrists tied), plus `carried` (limp, slung over a shoulder). Shared hideable overlays: net wrap (a net over the unit, 1.0 × 1.0 × 1.0 m), rope binding (wrists and ankles), dazed stars (3 small gold stars on a ring, 0.5 m across). Burglar also has a `sack_full` / `sack_empty` toggle (hideable mesh)
- **References (original only):** cat burglars of medieval guild tales, canal-city alley thieves, ragged cloaks, a cellar sack of silver. No other games' assets
- **Notes:** No text or lettering. No blood or gore (Downed is a slumped pose with a dark shroud tint done in code). Under 1.5k triangles per pose, flat or simple gradient materials, origin bottom-centre, facing -Z, metres, one file per piece. The spy must be distinguishable from a visitor only by a close look at the glove (disguise comes in M6); burglar must silhouette differently from any crew unit. Same skeleton proportions across poses so code can swap files without a visible jump.


> **Reconcile note (M4.5 planning):** Overlap: the rival burglar and the two traps are AR-029; this request adds the Gilt-Hands spy and the downed, bound and carried states for all intruders. Skip the burglar base model.

## Delivery

- `tools/asset-pipeline/blender/intruders.py` builds the static poses on the Runner skeleton. No animation clips or skins are exported. AR-029 retains the burglar base.
- `assets/models/units/intruders/` contains `model-preview.png` and the following GLBs (triangles per file, including both sack meshes).
- `spy_idle.glb` (960), `spy_walk_a.glb` (960), `spy_walk_b.glb` (960), `spy_strike.glb` (1,004), `spy_bound.glb` (1,184), `spy_downed.glb` (960), `spy_carried.glb` (960).
- `burglar_bound.glb` (1,428), `burglar_downed.glb` (1,204), `burglar_carried.glb` (1,204). Show one of `sack_full` and `sack_empty` at a time. Sack dimensions vary with the folded poses.
- `overlay_net_wrap.glb` (1,080), `overlay_rope_bind.glb` (224), `overlay_dazed_stars.glb` (324). Both bound files include a fitted `ties` node. The standalone rope matches the spy's bound origin.
