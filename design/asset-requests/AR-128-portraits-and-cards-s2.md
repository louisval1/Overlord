# AR-128: Crew portraits, cards, events and screens in S2

- **Status:** delivered
- **Priority:** P2
- **Intended use:** The 77 crew and intruder portraits (plus _64 versions), directive and event cards, prisoner art, status board and full screens.
- **Dimensions:** same as the existing files (keep every file name, size and 9-slice margin so it drops in)
- **Grid footprint:** n/a
- **Perspective:** 2D UI flat. Style S2, stylised and painted (design/art-direction-s2.md): chunky soft shapes, saturated warm colour, visible brush texture, strong rim light. Ornate crimson and gold frames over dark blue-violet, as in the UI of the reference
- **Color palette:** S2 palette; frames crimson `#B5322F` and gold `#E8A93A` on dark blue-violet; text stays readable (contrast on the dark fill)
- **Transparency:** as existing (transparent where the existing file is)
- **File format:** PNG (sRGB), same pipeline as the existing files
- **Deliver to:** assets/ui/portraits/, assets/ui/cards/, assets/ui/events/, assets/ui/prisoners/, assets/ui/screens/, assets/ui/branding/, assets/ui/status_board/, assets/ui/directives/ (overwrite same names)
- **Variants / states:** as existing (normal, hover, pressed, disabled)
- **References (original only):** design/art-s2/s2-stylised-painted-scene.png and s2-stylised-painted-characters.png
- **Notes:** Replaces the realistic-era and cartoon-gold versions. Do not touch assets/ui/dock/ (AR-096 owns the dock and flyout skin; match its look). Check at real game size against the S2 rooms: the UI must frame the scene, not compete with it. Portraits must match the S2 unit models Louis picked (expressive faces, rim light); keep each character recognisable. The 64 px versions are downsized from the new art. Roster of names: assets/data/portraits.json.

## Delivery
All 220 PNGs in scope use new S2 art. No original paintings were retained. Derived files are the 19 `portraits/*_64.png`, 45 `status_board/avatars/*_1x.png`, six district cards (`brass_quay`, `gilded_reach`, `hollow_bank`, `lantern_mile`, `saltmarket`, `tallow_row`) from their new briefings, `prisoners/atlas.png` and `status_board/avatars/contact-sheet.png`. Verified dimensions and alpha, retained 16 px directive and 24 px prisoner margins, and inspected the [preview](../art-s2/ar-128-preview.png) and native-size samples over the S2 reference. No Godot run.
