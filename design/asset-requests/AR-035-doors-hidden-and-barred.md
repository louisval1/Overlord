# AR-035: Doors: hidden door and barred door with states

- **Status:** requested
- **Intended use:** The two door types of M4.5, placed on corridor cells. The hidden door must look exactly like tunnel wall until found; the barred door must read at a glance as closed, open or sealed (a unit has barred it), because Seal door is a player order. State changes are shown by swapping files.
- **Dimensions:** Both fit a 1 m wide, 2.4 m tall corridor opening. Hidden door: slab 1.0 × 0.25 × 2.4 m flush with the wall; open swing 1.0 m wide pivoting door. Barred door: iron-banded plank leaf 1.0 × 0.12 × 2.2 m in a stone frame 1.2 × 0.3 × 2.4 m; bar 1.2 m long cross-bolt, 0.1 m thick
- **Grid footprint:** 1 × 1 tile (door occupies the corridor cell; the leaf sits on the cell edge facing -Z, rotated in 90 degree steps)
- **Perspective:** 3D model, viewed by orthographic camera at isometric angle (≈35° down, 45° around); readable at all 4 rotations (the door cell edge faces any of 4 ways)
- **Color palette:** wet slate `#2A2F36` frame and the hidden door's face; soot black `#1A1A1F` iron bands and the dark gap; rough timber (brick red `#8A3B2E`, desaturated) plank leaf; candle gold `#E0A84A` a single faint scratch mark on the hidden door (found state only); verdigris `#4F8A7B` rust on hinges
- **Transparency:** none
- **File format:** .glb (one file per state)
- **Deliver to:** `assets/models/dungeon/doors/` (`hidden_door_concealed.glb`, `hidden_door_found.glb`, `hidden_door_open.glb`, `barred_door_closed.glb`, `barred_door_open.glb`, `barred_door_sealed.glb`, `barred_door_broken.glb`); script `tools/asset-pipeline/blender/doors.py`
- **Variants / states:** hidden: concealed (indistinguishable from wall slab at game zoom except by a seam of 2 px darker line), found (visible seam and gold scratch), open; barred: closed, open, sealed (cross bar down, bolts visible), broken (bar split, leaf hanging)
- **References (original only):** catacomb false walls, smugglers' stone doors, cellar iron-banded doors, counterweighted slabs. No other games' assets
- **Notes:** No text. Under 700 triangles per file, origin bottom-centre, facing -Z, metres. Concealed and plain wall must differ only by a seam so the player who built it can still find it on inspection. No glow on the sealed state (the order marker in AR-037 carries the signal).
