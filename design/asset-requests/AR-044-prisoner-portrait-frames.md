# AR-044: Prisoner screen: portrait frames, silhouettes and outcome icons

- **Status:** delivered
- **Delivery note:** `assets/ui/prisoners/` contains `atlas.png` (512 × 384), with these regions listed left to right from top-left pixel coordinates. Triangles per piece are N/A throughout (2D PNGs).
  - (0, 0), 128 × 160 each — `frame_healthy.png`, `frame_hurt.png`, `frame_downed.png`, `frame_bound.png`. Place portraits at (12, 12) inside each frame.
  - (0, 160), 104 × 136 each — `portrait_burglar.png`, `portrait_spy.png`, `portrait_watchman.png`.
  - (0, 296), 48 × 48 each — `outcome_ransom.png`, `outcome_recruit.png`, `outcome_release.png`, `outcome_execute.png` (reserved).
  - (320, 160), 192 × 224 — `card_bg.png` with 24 px nine-slice margins.
- **Intended use:** The prisoner screen opened by clicking a Holding Cells zone: one card per captive with a portrait, a state, and three outcome buttons (Ransom, Recruit, Release). Portraits are faceless silhouettes, not individual art, so every captive of a type shares one portrait until narrative art exists (M9). The selection card in M4.5 reuses the same frame for units.
- **Dimensions:** Portrait frame 128 × 160 px (inner window 104 × 136 px); 3 silhouette portraits 104 × 136 px; 4 frame states (same size); outcome icons 48 × 48 px; card background 9-slice 192 × 224 px (corner 24 px)
- **Grid footprint:** n/a
- **Perspective:** 2D UI flat
- **Color palette:** wet slate `#2A2F36` frame body; candle gold `#E0A84A` frame trim (Healthy); brick red `#8A3B2E` trim for Hurt; soot black `#1A1A1F` portrait background; bone white `#E8E0CC` silhouette; verdigris `#4F8A7B` trim for Recruitable and Ransomable highlights; Watch light `#CFE3F0` a faint cold tint for the Watchman silhouette only
- **Transparency:** alpha blend, transparent background outside the frame
- **File format:** .png (sRGB)
- **Deliver to:** `assets/ui/prisoners/` (`frame_<state>.png`, `portrait_<type>.png`, `outcome_<kind>.png`, `card_bg.png`, `atlas.png`)
- **Variants / states:** frame states (4): `healthy`, `hurt`, `downed`, `bound`; silhouettes (3): `burglar` (hunched, sack), `spy` (slim, cloak, one gilt glove), `watchman` (plumed helmet); outcomes (3 now, 4 reserved): `ransom` (coin stack), `recruit` (open hand with a key), `release` (open door and footsteps), reserved `execute` (rope loop, drawn but unused until Suspicion lands)
- **References (original only):** guild registers, wanted placards without text, cameo silhouettes. No other games' assets
- **Notes:** No text, names or numerals anywhere (the game draws text in its own font). No gore: the `downed` and `bound` frames use a dark shroud overlay and a rope motif. Silhouettes must differ in greyscale. Frame trim colour is the only state signal, so each state also differs in trim pattern (solid, notched, cracked, knotted) for colour-blind readability.
