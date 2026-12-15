# AR-041: City Watch units: Watchman and Watch sergeant

- **Status:** requested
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
