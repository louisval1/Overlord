# AR-078: Depth bands: rock and floor per layer, finds and hazard markers

- **Status:** delivered
- **Priority:** P2
- **Intended use:** The dungeon grows through four layers (dungeon-builder-pass 2.8): 1 The Drains (brick and silt, wet), 2 Merchants' Vaults (cut stone), 3 The Ossuary (bone fill and niches), 4 Delver Galleries (dry-laid stone and black granite). Each layer needs its own look so depth is felt. Existing rock and floors (AR-026, AR-050, AR-051) are the base look (treat as layer 1 or 2 and say which).
- **Dimensions:** 1 x 1 m block models and 1 x 1 floor tiles, as the existing sets; markers 64 px
- **Grid footprint:** 1 x 1
- **Perspective:** 3D model, orthographic isometric camera (markers 2D billboard)
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things. Ossuary leans bone cream; Delver black granite with verdigris veins.
- **Transparency:** n/a
- **File format:** .glb as AR-026 and .png markers
- **Deliver to:** `assets/models/tiles/bands/<band>/` (rock_a, rock_b, rock_c, floor_a, floor_b per band), finds in `assets/models/tiles/finds/`, markers in `assets/ui/markers/hazards/`
- **Variants / states:** 4 bands x (3 rock variants + 2 floor variants) = 20 models. Finds (6 models, embedded in rock): guild cache, blueprint tube, map fragment, ready-made vault door, bone pile, silt-buried crate. Hazards (6 markers): damp patch, gas hiss, cracks, flood warning, loose ceiling, bad air. Preview sheet.
- **References (original only):** existing `assets/models/tiles/` and AR-026 and AR-051 delivery notes.
- **Notes:** Must tile and mix with the existing blocks at band boundaries.

- **Delivery:** Layer 1 (Drains) uses the existing wet slate baseline. Blender 5.3 script `tools/asset-pipeline/blender/depth_bands.py` exported 20 band tiles and six embedded finds. Verified 1 m footprints, 1.5 m blocks and 0.1 m floors. Six transparent 64 px hazard PNGs included. See `bands/model-preview.png` and `bands/hazard-preview.png`.
