# AR-096: Menu skin and dock icons (Evil Genius-style menu rework)

- **Status:** requested
- **Priority:** P1 (the new dock and flyouts run on code-drawn placeholders; art drops in by file name)
- **Intended use:** The bottom-left tool dock, its flyouts (Dig, Zones, Defence, Crew), the zone context panel and the crew role rows. Louis asked for better menu art with a fluid, consistent Undercroft style. Layout, flow and motion are in `design/ux/evil-genius-menu-proposal.md` (sections c and g2). Original art only; do not copy any other game's UI.
- **Dimensions:** icons 64 x 64 px (RGBA); frames are 9-slice PNGs, 96 x 96 px with 24 px corner slices; swatches 48 x 48 px.
- **Grid footprint:** n/a
- **Perspective:** 2D UI flat. Style: S2, stylised and painted, which Louis chose for ALL game art (this replaces the earlier style D). Saturated colour, soft exaggerated shapes, strong rim light, so frames, buttons and icons read as chunky hand-painted iron, bone, stone and leather. Reference, including menus: `design/asset-requests/refs/s2-stylised-painted-scene.png` (also `/mnt/project-files/unit-directions/s2-stylised-painted-scene.png`). Keep it consistent with the other restyle requests.
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, candle gold `#E0A84A`, verdigris `#4F8A7B`, brick red `#8A3B2E` (see `assets/ui/` existing chrome for weight and ornament level).
- **Transparency:** transparent background, soft inner shading, no baked text.
- **File format:** PNG (sRGB)
- **Deliver to:** `assets/ui/dock/<id>.png` (the loader checks this folder first; see `src/ui/ui_skin.gd`)
- **Variants / states:**
  1. Dock category icons, 64 px, one file each: `dock_dig`, `dock_zones`, `dock_defence`, `dock_crew`, `dock_research`, plus `dock_heists` (reserved slot). Distinct silhouettes at 40 px.
  2. Button state frames (9-slice): `button_normal`, `button_hover` (slightly lifted, gold edge glow), `button_pressed` (sunk, darker), `button_focus` (bright outline for keyboard focus), `button_disabled`, `button_active` (candle-gold fill, used for the open category).
  3. Panel frames (9-slice): `panel_dock`, `panel_flyout` (with a small pointer notch on the dock side), `panel_context` (bottom-centre zone/crew panel), `chip_normal` / `chip_active` (zone group tabs Work, Living, Store, Prison).
  4. Context panel icons, 64 px: `ctx_furniture`, `ctx_resize`, `ctx_delete_zone`, `ctx_prisoners`.
  5. Floor swatches, 48 px tile thumbnails, one per floor in `assets/data/floors.json`: `floor_<id>.png`.
  6. Crew role glyphs, 48 px, distinct silhouettes (not colour alone): `role_thug`, `role_runner`, `role_lookout` plus `role_idle` (a small sleeping or waiting mark) and `count_badge` (9-slice).
  7. Padlock and tier pip for locked zones: `lock`, `tier_pip`.
- **References (original only):** Undercroft mood: soot-dark slate, bone and iron trim, candle-gold highlights, verdigris accents; hand-forged ledger-and-lockbox feel. Keep one outline weight and one corner radius across all pieces.
- **Notes:** Claude wires the frames into the theme (`dock_theme.tres`); you only deliver the PNGs. Provide a contact sheet `assets/ui/dock/dock-sheet.png` for review. Claude reviews each piece against this request and the art direction, then accepts or sends it back with specific fixes.
