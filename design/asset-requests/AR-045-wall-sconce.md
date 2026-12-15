# AR-045: Wall sconce (lamp furniture)

- **Status:** delivered
- **Delivery:** `assets/models/lamps/wall_sconce.glb` (784 triangles total, 744 for `wall_sconce` and 40 for the separate emissive `flame`), `assets/models/lamps/model-preview.png`, and `tools/asset-pipeline/blender/wall_sconce.py`.
- **Priority:** P1. Light now comes from placed lamp furniture (oil and the Lamp Cistern are retired). Candle stand, candle cluster and lamp rack already exist; this is the only new lamp piece.
- **Intended use:** Wall-mounted lamp the player places on a wall edge of a zone. Always lit (no unlit variant, no flicker needed); warm candle-gold glow. Must read at all 4 rotations and from far away as "a light source".
- **Dimensions:** 0.3 m wide, 0.35 m tall, 0.25 m projection from the wall; mounting point at 1.6 m height (the model's origin sits at the wall-contact point, bottom-centre of a 1 x 0 wall edge at Y = 0, with the lamp body at 1.4 to 1.8 m)
- **Grid footprint:** 1 x 0 (wall edge); origin on the wall plane, facing -Z (front of the lamp points away from the wall)
- **Perspective:** 3D model, orthographic camera at isometric angle (about 35 degrees down, 45 degrees around)
- **Color palette:** AR-019 Undercroft palette: dark iron bracket (soot black `#1A1A1F`, wet slate `#2A2F36`), tallow candle in a small glass or iron cup, flame emissive candle gold `#E0A84A` as a separate hideable mesh. No Watch light.
- **Transparency:** none
- **File format:** .glb, metres, Y-up, under 1.8k triangles, flat or simple gradient materials, built by a Blender 5.3 script in tools/asset-pipeline/blender/ (see AGENTS.md); add model-preview.png. Single Codex job, models only.
- **Deliver to:** `assets/models/lamps/wall_sconce.glb`, `assets/models/lamps/model-preview.png`; script `tools/asset-pipeline/blender/wall_sconce.py`
- **Variants / states:** one model. Flame as a separate named mesh (`flame`) so code can add a light.
- **References (original only):** AR-019 candle_stand and candle_cluster (same candle and wax look); iron wall brackets in old cellars. No other games' assets.
- **Notes:** No text. Match the candle_stand's candle and flame proportions so lamps look like one family. Branch `codex/wall-sconce`. Set Status to `delivered` with the triangle count.
