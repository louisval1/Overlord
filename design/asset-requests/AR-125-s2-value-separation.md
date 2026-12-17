# AR-125: Separate rock, floors and walls by value (S2)

- **Status:** delivered
- **Why:** the director, on an in-game shot: "everything seems to blend in together". Unexcavated
  rock renders as the lightest, busiest thing on screen. `design/art-direction-s2.md` rule 2 and
  `design/art-s2/s2-stylised-painted-scene.png` want the opposite order.
- **Target order, darkest to brightest:** rock, floors, walls, then lit furniture and units (not yours).
  Mean sRGB luminance of the painted albedo atlas, roughly: rock 35-45, floors 55-70, walls 90-110.
  Wall top caps brighter than wall faces so room outlines read.
- **Rock** (`assets/models/tiles/`, incl. `rock_variants/`, `bands/`): deep cool purple-slate
  (`#2F2838` to `#4A3F55`), calmer and larger shapes, low internal contrast. Soft, hard, bedrock and
  ore stay tellable apart; ore and finds keep their bright accents.
- **Floors** (`assets/models/floors/`): dark blue-violet slate, visibly cooler and darker than walls.
- **Walls** (`assets/models/walls/`): warm grey-lavender, clearly lighter than floors and rock.
- **Keep:** file names, node names, dimensions, triangle counts, one material per model, metallic 0.
  Edit the s2_rock / s2_floors / s2_walls scripts and re-export; no new geometry.
- **Deliver:** the files, plus `design/art-s2/ar-125-values.png`: an isometric test scene with rock
  around a floored, walled room, and the measured mean luminance per group in the Delivery note.
- **Machine note:** the director may be gaming. CPU only, Blender `-t 4`, few samples, no Godot.

- **Delivery:** Re-exported and checked 82 GLBs. Mean sRGB luma (0–255, Rec. 709 weights, equal weight per unique albedo atlas) was **42.9 rock**, **67.4 floors** including band floors, and **105.0 walls**. Inspected two CPU renders and refined the contrast. [Final room render](../art-s2/ar-125-values.png).
