# AR-034: Holding Cells furniture: cot, shackle post, cell door, interrogation chair

- **Status:** requested
- **Intended use:** The four furniture pieces placed inside a Holding Cells zone. Cot and shackle post each give one captive slot; the cell door is the required piece that makes the zone work; the interrogation chair is visual now (M6 interrogation hook). Must read at a glance which piece is which at the widest zoom-out, and which is occupied.
- **Dimensions:** Cot 0.8 × 1.8 × 0.45 m (footprint 1 × 2 tiles, iron frame, straw tick, one folded blanket); shackle post 0.3 × 0.3 × 1.4 m with a floor ring and 2 chains (footprint 1 × 1, chains hang 0.5 m); cell door 1.0 × 0.15 × 2.4 m iron bars in a stone frame (footprint 1 × 1, spans the cell opening; open swing 90 degrees); interrogation chair 0.7 × 0.7 × 1.2 m, high back, wrist straps (footprint 1 × 1)
- **Grid footprint:** cot 1 × 2; shackle post 1 × 1; cell door 1 × 1; interrogation chair 1 × 1. Centred pivot that rotates cleanly in 90 degree steps
- **Perspective:** 3D model, viewed by orthographic camera at isometric angle (≈35° down, 45° around)
- **Color palette:** soot black `#1A1A1F` iron; wet slate `#2A2F36` stone and frames; brick red `#8A3B2E` blanket; parchment `#C9B48A` straw tick; verdigris `#4F8A7B` rust and green damp on the chains; candle gold `#E0A84A` NOT used
- **Transparency:** none
- **File format:** .glb (one file per piece and state)
- **Deliver to:** `assets/models/rooms/holding_cells/furniture/` (`cot.glb`, `cot_occupied.glb`, `shackle_post.glb`, `shackle_post_occupied.glb`, `cell_door_closed.glb`, `cell_door_open.glb`, `interrogation_chair.glb`); script `tools/asset-pipeline/blender/holding_cells.py` (shared with AR-033)
- **Variants / states:** cot empty / occupied (a blanketed shape, no face); shackle post free (chains loose) / occupied (chains taut, slumped shape); cell door closed / open; interrogation chair as is. Occupied states are state art, not placed by the player
- **References (original only):** medieval cell furniture, ring bolts, strap chairs from guild trials. No other games' assets
- **Notes:** No text, no gore, no torture detail: restraints only, tone is "watchful, grim" not horrific. Under 900 triangles per piece, origin bottom-centre, facing -Z, metres. Pieces must sit together side by side without overlap (cot beside cot, post beside door).
