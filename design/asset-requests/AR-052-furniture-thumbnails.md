# AR-052: Furniture thumbnails (build-menu cards)

- **Status:** delivered
- **Delivery note:** Replaced all 35 furniture thumbnails, including 14 additional catalog IDs, with transparent 128 × 128 PNGs. Checked both bunk decks and all silhouettes in the [64 px preview](AR-052-preview.png).
- **Intended use:** Picture on each furniture card in the build menu that opens when a zone is selected. It must read at a glance as the piece (bunk, table, chest) at about 64 px on screen. Current files are auto-rendered placeholders from the models (tools/render_furniture_thumbs.gd); replace them with hand-made icons.
- **Dimensions:** 128 x 128 px, one PNG per piece
- **Grid footprint:** n/a
- **Perspective:** 3D model rendered by orthographic camera at isometric angle (about 35 deg down, 45 deg around), or 2D icon in the same view; piece centred with a small margin
- **Color palette:** Undercroft palette, same style as the existing icons (AR-031 / AR-032): dark outline, warm bone and amber, teal accents
- **Transparency:** alpha blend; transparent background, no frame (the card draws it)
- **File format:** .png (sRGB)
- **Deliver to:** `assets/ui/furniture_thumbs/<piece_id>.png` (the cards load by piece id; no code change needed)
- **Variants / states:** one image per piece id in `assets/data/furniture.json`: appraisal_cage, bench, bunk, candle_cluster, candle_shelf, candle_stand, candle_stand_bone, candle_stand_fences, chair, chest_closed, crate_sacks, footlocker, hearth, lamp_rack, lamp_rack_fences, map_table, portrait, trestle_table, wall_map, wall_sconce, wall_sconce_cellar. New pieces added to furniture.json need one too.
- **References (original only):** the matching models in `assets/models/rooms/*/` and their model-preview.png sheets
- **Notes:** The bunk is a double-decker (two beds): the icon should show both decks. Missing files fall back to a coloured square in game.
