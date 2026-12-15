# AR-042: Defender crew units: Lookout and Runner

- **Status:** requested
- **Intended use:** The two crew units you select and order in M4.5. The Lookout goes live as the dedicated defender (cudgel, net, lantern shutters); the Runner replaces the current capsule placeholder and must read as clearly unarmed-but-willing. Both need combat and order-feedback poses so a fight is readable in 2 seconds. The player will watch these two units more than any other.
- **Dimensions:** Lookout 1.7 m tall, footprint 0.5 × 0.5 m, cudgel 0.6 m, hand net 0.5 m diameter coil at the belt; Runner 1.6 m tall, footprint 0.5 × 0.5 m, satchel 0.3 × 0.15 × 0.25 m; downed pose 0.4 m; carrying pose (captive slung on shoulder, uses AR-030 / AR-031 `carried` files) 1.7 m
- **Grid footprint:** 1 × 1 tile
- **Perspective:** 3D model, viewed by orthographic camera at isometric angle (≈35° down, 45° around); readable at all 4 rotations
- **Color palette:** crew are the warm side: candle gold `#E0A84A` lantern and trim on the Lookout; brick red `#8A3B2E` the Runner's tunic; parchment `#C9B48A` satchel and rope; wet slate `#2A2F36` trousers and cloaks; verdigris `#4F8A7B` small buckles. Lookout carries a hooded amber lantern
- **Transparency:** none
- **File format:** .glb (one file per unit and pose)
- **Deliver to:** `assets/models/units/crew/` (`lookout_<pose>.glb`, `runner_<pose>.glb`); preview `assets/models/units/crew/model-preview.png`; script `tools/asset-pipeline/blender/crew_units.py`
- **Variants / states:** both units: `idle`, `walk_a`, `walk_b`, `work` (hammer or pick swing, Runner only), `strike`, `bind` (kneeling, tying rope), `carry` (walking, load on the shoulder, slower stride), `downed`. Lookout lantern lit / hidden (separate mesh). A hideable selected-ring is not part of the model (see AR-037)
- **References (original only):** guild lookouts, cellar sentries, night porters with lantern and cudgel; messenger boys with satchels. No other games' assets
- **Notes:** No text. Same proportions across poses. Under 1.5k triangles per pose, origin bottom-centre, facing -Z, metres. The Lookout and the Runner must differ in greyscale silhouette (Lookout is taller with a hooded lantern; Runner is smaller with a satchel). Skin and clothing variants for 3 skin tones are welcome as a tint-only material slot (no extra geometry).


> **Reconcile note (M4.5 planning):** Overlap: the Runner base rig is AR-028; this adds the Lookout and order/capture poses. Reuse the AR-028 skeleton.
