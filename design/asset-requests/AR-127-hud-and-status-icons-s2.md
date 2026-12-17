# AR-127: HUD, status, research and command icons in S2

- **Status:** delivered
- **Priority:** P2
- **Intended use:** Resource, alert, status, research, toolbar and command-order icons and badges.
- **Dimensions:** same as the existing files (keep every file name, size and 9-slice margin so it drops in)
- **Grid footprint:** n/a
- **Perspective:** 2D UI flat. Style S2, stylised and painted (design/art-direction-s2.md): chunky soft shapes, saturated warm colour, visible brush texture, strong rim light. Ornate crimson and gold frames over dark blue-violet, as in the UI of the reference
- **Color palette:** S2 palette; frames crimson `#B5322F` and gold `#E8A93A` on dark blue-violet; text stays readable (contrast on the dark fill)
- **Transparency:** as existing (transparent where the existing file is)
- **File format:** PNG (sRGB), same pipeline as the existing files
- **Deliver to:** assets/ui/hud/, assets/ui/status_icons/, assets/ui/icons/, assets/ui/research/, assets/ui/command/, assets/ui/toolbar/, assets/ui/markers/ (overwrite same names)
- **Variants / states:** as existing (normal, hover, pressed, disabled)
- **References (original only):** design/art-s2/s2-stylised-painted-scene.png and s2-stylised-painted-characters.png
- **Notes:** Replaces the realistic-era and cartoon-gold versions. Do not touch assets/ui/dock/ (AR-096 owns the dock and flyout skin; match its look). Check at real game size against the S2 rooms: the UI must frame the scene, not compete with it. Each icon must read at 32 px: bold silhouette, one dominant colour per icon.

## Delivery

Repainted 379 sprites, rebuilt 27 atlases and refreshed two preview sheets. Verified original dimensions, exact alpha masks and all 311 atlas placements. Kept 9-slice margins unchanged. Reviewed [64 px and 32 px samples](../art-s2/ar-127-preview.png) against the S2 scene offline. Skipped `command/model-preview.png` (3D model preview) and in-engine testing. Dock, cursors and import files were untouched.
