# AR-126: UI chrome in S2 (panels, buttons, tabs, bars, top bar)

- **Status:** delivered
- **Priority:** P1 (first thing every screenshot shows)
- **Intended use:** Panels, buttons, tabs, check boxes, progress bars, dividers, the top bar, tooltips and alerts.
- **Dimensions:** same as the existing files (keep every file name, size and 9-slice margin so it drops in)
- **Grid footprint:** n/a
- **Perspective:** 2D UI flat. Style S2, stylised and painted (design/art-direction-s2.md): chunky soft shapes, saturated warm colour, visible brush texture, strong rim light. Ornate crimson and gold frames over dark blue-violet, as in the UI of the reference
- **Color palette:** S2 palette; frames crimson `#B5322F` and gold `#E8A93A` on dark blue-violet; text stays readable (contrast on the dark fill)
- **Transparency:** as existing (transparent where the existing file is)
- **File format:** PNG (sRGB), same pipeline as the existing files
- **Deliver to:** assets/ui/chrome/ and assets/ui/panels/ (not the cursor_*.png, those are AR-116-cursor-set) (overwrite same names)
- **Variants / states:** as existing (normal, hover, pressed, disabled)
- **References (original only):** design/art-s2/s2-stylised-painted-scene.png and s2-stylised-painted-characters.png
- **Notes:** Replaces the realistic-era and cartoon-gold versions. Do not touch assets/ui/dock/ (AR-096 owns the dock and flyout skin; match its look). Check at real game size against the S2 rooms: the UI must frame the scene, not compete with it. Keep a 16 px safe content margin; Hud and UiChrome depend on it.
- **Delivery:** Updated 48 sRGB PNGs including the chrome preview. Verified original dimensions and exact alpha masks. Checked 16 px panel and 8 px button slices and top-bar tiling against the S2 scene in the [contact sheet](../art-s2/ar-126-preview.png). Reviewed outside Godot.
