# AR-080: Guardian rooms: Kennel, Ossuary Niche, Flooded Trench

- **Status:** delivered
- **Delivery:** Kennel 2 x 2 (AR-065 idle mastiff shown for scale), Ossuary Niche 1 x 3, Flooded Trench 2 x 3 (three 2 x 1 channel segments). Delivered 17 furniture GLBs with 128 px thumbnails, three AR-025 floor tiles, three room icons and three model previews. Maximum 1,528 triangles. Both water materials export as BLEND. Run Blender 5.3 with `-b --factory-startup -P tools/asset-pipeline/blender/guardian_rooms.py -- first`, then repeat with `-- second`.
- **Priority:** P3 (M6)
- **Intended use:** Guardians live in rooms and fittings (dungeon-builder-pass guardians section): cellar mastiffs need a Kennel room, the Restless need an ossuary niche, canal eels need a flooded trench. Each needs a zone kit and pieces like the other rooms (AR-019 to AR-035 style).
- **Dimensions:** Kennel 2 x 2, Ossuary Niche 1 x 3, Flooded Trench 1 x 3 or 2 x 3 (say which in the note); pieces under 2k triangles
- **Grid footprint:** as above
- **Perspective:** 3D model, orthographic isometric camera
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things.
- **Transparency:** water surface alpha blend with a simple flat material
- **File format:** .glb, 128 px thumbnails in `assets/ui/furniture_thumbs/`, a room icon in `assets/ui/icons/rooms/`
- **Deliver to:** `assets/models/rooms/kennel/`, `assets/models/rooms/ossuary_niche/`, `assets/models/rooms/flooded_trench/`, plus zone floor tiles under `assets/models/zones/<room>/`
- **Variants / states:** Kennel: dog bed, water bowl, bone pile, chain post, kennel gate (open, closed). Ossuary Niche: carved niche, bone shelf, offering bowl, candle ledge, warding rune stone. Flooded Trench: water channel segment, sluice gate (open, closed), eel stone, stepping stones, rope rail. Plus a zone floor tile set for each, in the AR-025 style.
- **References (original only):** AR-025 zone kits, AR-073 props, existing guardians in `assets/models/guardians/`.
- **Notes:** Kennel must visibly hold a mastiff sized from the AR-065 model.
