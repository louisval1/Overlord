# AR-116: Cursor set (one cursor per tool, command and hover context)

- **Status:** delivered
- **Delivery:** All 23 listed IDs exported at 32 and 48 px from 64 px masters. See [review sheet](review/AR-116-sheet.png). Patrol uses a gold waypoint dot to keep the glyph text-free.
- **Priority:** P1 (code is wired by file name; missing files fall back to the generic hammer or the nearest cursor)
- **Intended use:** Mouse cursor that follows the active tool, armed unit command and hover context. Full table, hotspots and priority rules: `design/ux/cursor-set-proposal.md` (section 1 and 2). Original art only.
- **Dimensions:** master 64 x 64 px, export `cursor_<id>.png` at 32 x 32 and `cursor_<id>_48.png` at 48 x 48 (RGBA). Hotspots as in the proposal table (in 32 px terms; scale by 1.5 for 48).
- **Grid footprint:** n/a
- **Perspective:** 2D UI flat. Style: S2, stylised and painted, saturated colour, soft exaggerated shapes, strong rim light. Reference: `design/asset-requests/refs/s2-stylised-painted-scene.png`.
- **Color palette:** build tools warm gold, commands cool blue, danger and hostile warm red, neutral cream for default and select. Hue is a secondary cue; every cursor needs a unique silhouette.
- **Transparency:** transparent background, 2 px near-black outline plus a 1 px light rim so it reads on dark and bright floors. Glyph about 70 percent of the canvas. No baked text.
- **File format:** PNG (sRGB)
- **Deliver to:** `assets/ui/chrome/` (the cursor loader checks this folder; see `src/ui/cursor_skin.gd`)
- **Variants / states (ids):**
  1. Tools: `select`, `dig`, `remove` (mallet, NOT a circle-slash), `place_room`, `floor`, `wall`, `door`, `furniture`, `trap`, `resize`.
  2. Armed commands: `move`, `attack`, `guard`, `patrol`.
  3. Hover contexts: `capture`, `hostile`, `crew`.
  4. System: `default`, `forbidden` (circle with slash, reserved for "not allowed here"), `busy`, `pan`, `drag`, `build` (generic fallback).
  5. Refresh the existing `select`, `dig`, `move`, `attack`, `default` to S2 so the whole set matches.
- **Reference sheet:** show all 22 side by side at 32 and 48 px on dark, bright and busy backgrounds.
