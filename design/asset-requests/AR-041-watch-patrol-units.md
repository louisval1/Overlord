# AR-041: City Watch units: Watchman and Watch sergeant

- **Status:** delivered

### Delivery · 2026-12-15

Built with `tools/asset-pipeline/blender/watch_units.py` in Blender 5.3. Files in
`assets/models/units/watch/` include `model-preview.png` and the GLBs below.
Each uses the Runner hierarchy with adjusted joint positions and one clip.
Triangle totals include the independently hideable, lit `Lantern` mesh.

| Clip | Watchman | Tris | Sergeant | Tris |
|---|---|---:|---|---:|
| `idle` | `watchman_idle.glb` | 1278 | `sergeant_idle.glb` | 1282 |
| `walk_a` | `watchman_walk_a.glb` | 1278 | `sergeant_walk_a.glb` | 1282 |
| `walk_b` | `watchman_walk_b.glb` | 1278 | `sergeant_walk_b.glb` | 1282 |
| `strike` | `watchman_strike.glb` | 1278 | `sergeant_strike.glb` | 1282 |
| `search` | `watchman_search.glb` | 1218 | `sergeant_search.glb` | 1230 |
| `downed` | `watchman_downed.glb` | 1218 | `sergeant_downed.glb` | 1230 |
| `bound` | `watchman_bound.glb` | 1218 | `sergeant_bound.glb` | 1230 |
| `carried` | `watchman_carried.glb` | 1218 | `sergeant_carried.glb` | 1230 |

Standing heights are measured to the helmet before plumes. Reimported all
16 files in Blender and verified ground contact, 0.45 m downed and 1.1 m bound.
Rope and net overlays remain separate under AR-030.

### Brief
- **Intended use:** The Watch patrol (3 units) of M4.5 and later search parties and raids (M6). Must be the clearest "danger" silhouette in the game: tall, straight, plumed, cold lantern light. A patrol of 3 must read as a group from far away. Placeholders (pale blue capsules) until this lands.
- **Dimensions:** Watchman 1.85 m tall, footprint 0.55 × 0.55 m, pike 2.2 m long (carried upright), lantern 0.2 × 0.2 × 0.3 m; sergeant 1.9 m with a taller plume (+0.25 m) and a short sword instead of a pike; downed pose 0.45 m tall; bound pose 1.1 m
- **Grid footprint:** 1 × 1 tile
- **Perspective:** 3D model, viewed by orthographic camera at isometric angle (≈35° down, 45° around); readable at all 4 rotations
- **Color palette:** Watch light `#CFE3F0` lantern glow and helmet highlights (the only unit set that uses it); wet slate `#2A2F36` tabard and armour; soot black `#1A1A1F` boots and gloves; brick red `#8A3B2E` a single sash or plume; candle gold `#E0A84A` only as a tiny badge on the sergeant. Cold against the warm crew: avoid warm light on these units
- **Transparency:** none (lantern glow is an emissive mesh; no alpha)
- **File format:** .glb (one file per unit and pose)
- **Deliver to:** `assets/models/units/watch/` (`watchman_<pose>.glb`, `sergeant_<pose>.glb`); preview `assets/models/units/watch/model-preview.png`; script `tools/asset-pipeline/blender/watch_units.py`
- **Variants / states:** `idle`, `walk_a`, `walk_b`, `strike` (pike thrust or sword cut), `search` (kneeling at a wall, tapping), `downed`, `bound`, `carried`; lantern lit (default) / hidden as separate mesh; the shared net wrap and rope overlays come from AR-030
- **References (original only):** medieval night watch, plumed kettle helmets, long pikes, hooded lanterns, catacomb patrols. No other games' assets
- **Notes:** No text, crests or real heraldry; the Watch tabard carries an abstract sun-and-key mark made of 2 simple shapes. No gore. Under 1.8k triangles per pose, origin bottom-centre, facing -Z, metres. The group of three must work with only colour differences on the plume (plain, plain, sergeant).
