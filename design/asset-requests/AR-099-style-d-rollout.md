# AR-099: Style D roll-out for all game assets (plan)

- **Status:** planned (not a job by itself; each batch gets its own request)
- **Intended use:** Louis wants every game asset to move from the cartoonish low-poly look to style D (detailed realistic), as in `design/unit-styles/style-d-in-game-mockup.png`.

| Batch | What | Models / images today |
|---|---|---|
| 1 | Units: Thug and Runner (AR-097), Tinker, Burglar, Spy, Watch (AR-098), then all other people and creatures (includes guardians) | about 335 models |
| 2 | Environment: floors, rock, tiles, walls, doors | about 110 models |
| 3 | Zone and room furniture, hallway pieces, dressing, lamps | about 250 models |
| 4 | Traps, loot, cosmetics, effects | about 65 models, 32 images |
| 5 | UI: chrome, panels, icons, portraits, thumbnails, screens, branding | about 780 images |

- **Rules:** one pilot per batch, shown in game, before the rest of that batch. Old files are replaced only after the new ones are accepted.
- **Non-unit batches (2-5):** run from a separate project thread.
- **Code side (Claude, not Codex):** lighting, shadows, candle glow and material settings, which the mockup look depends on; performance check with the higher-detail models.
