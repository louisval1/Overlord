# AR-036: Traps: bell tripwire and net trap with states

- **Status:** requested
- **Intended use:** The two traps of M4.5, placed on corridor floor cells. The bell tripwire is the cheap alarm; the net trap is the capture trap that makes a corridor pay. The player must see each is armed, fired or needing reset at a glance, and the intruders must be able to see a fired trap (they avoid it).
- **Dimensions:** Bell tripwire: two 0.15 m wall posts at opposite cell edges, cord 0.9 m across at 0.25 m high, brass bell 0.12 m diameter hanging 0.3 m from one post. Net trap: floor frame 0.9 × 0.9 × 0.08 m with a folded net on a rope-and-pulley arm 1.6 m high at the wall edge; sprung net draped 0.9 × 0.9 × 0.5 m over a 0.4 m mound
- **Grid footprint:** 1 × 1 tile each
- **Perspective:** 3D model, viewed by orthographic camera at isometric angle (≈35° down, 45° around)
- **Color palette:** soot black `#1A1A1F` iron and frame; parchment `#C9B48A` rope and net cord; candle gold `#E0A84A` the bell (and a gold flash mesh for the fired state, emissive); brick red `#8A3B2E` a small flag on the net pulley arm; verdigris `#4F8A7B` rust; wet slate `#2A2F36` floor plate
- **Transparency:** alpha cutout for the net mesh holes; otherwise none
- **File format:** .glb (one file per state)
- **Deliver to:** `assets/models/dungeon/traps/` (`bell_tripwire_armed.glb`, `bell_tripwire_fired.glb`, `net_trap_armed.glb`, `net_trap_sprung.glb`, `net_trap_ghost.glb`); script `tools/asset-pipeline/blender/traps.py`
- **Variants / states:** bell armed (cord taut, bell still), fired (cord slack, bell tilted, gold flash mesh hideable); net armed (net folded up on the arm), sprung (net on the floor), ghost (a thin outline version for placement preview and unbuilt state)
- **References (original only):** tavern tripwire bells, fowler's nets, cellar pulleys, rope-and-weight traps. No other games' assets
- **Notes:** No text, no blades or blood: these are alarm and capture, not harm. Under 600 triangles per file, origin bottom-centre, facing -Z, metres. The two traps must differ in silhouette (bell: thin posts and cord; net: low frame and tall arm) so the player never confuses them at wide zoom.
