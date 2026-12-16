# AR-090: More crew idles and social poses

- **Status:** delivered
- **Priority:** P3
- **Intended use:** Crew look alive between jobs (autopilot life): eating, drinking, reading, sleeping on a bunk, gambling, mending, scratching a map, chatting in pairs, sharpening a blade, being interrogated, being held in a cell.
- **Dimensions:** 1.8 m tall, as AR-062/AR-081
- **Grid footprint:** n/a
- **Perspective:** 3D model, orthographic isometric camera
- **Color palette:** wet slate `#2A2F36`, soot black `#1A1A1F`, brick red `#8A3B2E` (danger, sparingly), verdigris `#4F8A7B` (information), candle gold `#E0A84A` (interactive). Watch light `#CFE3F0` only on Watch things.
- **Transparency:** n/a
- **File format:** .glb as AR-081 (same rig and scale)
- **Deliver to:** `assets/models/units/crew/`
- **Variants / states:** Poses eat, drink, read, sleep, gamble, mend, chat_a, chat_b, sharpen, held, interrogated x 5 roles (runner, thug, tinker, cutpurse, fixer) = 55 models. Preview sheet per role.
- **References (original only):** existing assets in the same folders, `design/design-bible.md` §14, GDD §16. Original only.
- **Notes:** Reuse the AR-081 pipeline/script so proportions match exactly; sleep should lie flat for the bunk. File names `<role>_<pose>.glb`.
- **Delivery:** 2026-12-16. 55 static AR-081 rigged GLBs (1,078–1,610 triangles) and five labelled <role>_social.png sheets. Rebuild with Blender 5.3 crew_social.py -- batch1 then -- batch2.
