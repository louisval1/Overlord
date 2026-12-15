# AR-024: Runner status icons

- **Status:** delivered
- **Delivery:** `assets/ui/status_icons/atlas.png` (512 × 64) contains, left to right, `sleeping.png`, `eating.png`, `hungry.png`, `building.png`, `mining.png`, `tending.png`, `walking.png`, and `idle.png` (64 × 64 each). All are sRGB PNGs with alpha. Triangle counts are N/A for each 2D icon and the atlas.
- **Intended use:** A small billboard icon above each Runner showing what they are doing right now. Must read at the game's widest zoom-out. Placeholders (coloured shape plus letter) are in use until this lands; keep the same eight meanings.
- **Dimensions:** 64 × 64 px each, one atlas of 8 icons in a row (512 × 64), plus the eight as separate files
- **Grid footprint:** n/a
- **Perspective:** 2D UI flat (billboarded in 3D)
- **Color palette:** Undercroft palette from design-bible (dark outline, warm lamp amber, bone white, brick red for hunger). Each icon silhouette must differ from the others in greyscale.
- **Transparency:** alpha blend, transparent background
- **File format:** .png (sRGB)
- **Deliver to:** `assets/ui/status_icons/` (`atlas.png` and `<state>.png`)
- **Variants / states:** sleeping (Zz), eating (bowl and spoon), hungry (empty bowl, red), building (hammer), digging/mining (pick), tending (oil drop over crate), walking (boot), idle (ellipsis)
- **References (original only):** thieves'-guild chalk marks, tavern signs, bone and tallow candle
- **Notes:** Priority when several apply: sleeping > eating > hungry > building > mining > tending > walking > idle.
