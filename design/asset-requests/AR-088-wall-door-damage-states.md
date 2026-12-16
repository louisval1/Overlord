# AR-088: Wall and door damage states (cracked, breached, repaired)

- **Status:** delivered
- **Priority:** P2
- **Intended use:** Intruders breach walls and doors (GDD 8, breaching) and Runners repair them. Today only intact and broken/rubble exist. Players need to read progress: a wall under attack, nearly through, then repaired-scar.
- **Dimensions:** 1 m wall segments as AR-050 walls; door pieces as existing doors
- **Grid footprint:** 1 x 1 per segment
- **Perspective:** 3D model, orthographic isometric camera
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things.
- **Transparency:** n/a
- **File format:** .glb as existing walls and doors (under 2k triangles, origin bottom-centre)
- **Deliver to:** `assets/models/walls/damage/` and `assets/models/doors/damage/`
- **Variants / states:** Walls (straight) in tiers timber, brick, reinforced, vault x states cracked, half_breached, scarred (repaired, visible patch) = 12 models. Doors normal, secure, vault x states dented, splintered, scarred = 9 models. Plus 4 small 2D markers 64 px: hammering, lockpicking, ramming, bribing (breach-method badges). Preview sheet.
- **References (original only):** existing assets in the same folders, `design/design-bible.md` §14, GDD §16. Original only.
- **Notes:** Must swap 1:1 with the intact model (same footprint and pivot). Vault wall should crack least. Include a Blender script in `tools/asset-pipeline/blender/`.

- **Delivery:** 12 walls and 9 doors with matching intact bounds (828-1552 triangles). Four transparent 64 px badges in doors/damage. See walls/damage/preview-sheet.png and tools/asset-pipeline/blender/damage.py.
