---
title: A thin slice you can finish, and screens that stay out of your way
date: 2026-12-16 03:30
tags: gameplay, ui
summary: The first 30 minutes now play as one burglar, two Thugs and a fence's visit. The interface got a layout pass so panels stop overlapping, and the dungeon finally shows its real floors and rock.
cover: shot-worker-building.jpg
---
After the raid playtest we cut the plan down to a **thin slice**: one short, finishable run that shows whether the idea is fun before we build more.

## The slice

- The first burglar arrives around **minute 25**, so there is time to dig out, build a Guildmaster's Table and bunks, and hire a crew first.
- Lookouts are now called **Thugs**: they are the defenders, and you can train a Runner into one at a hallway guard post.
- A **fence visits** in the evening and pays a little Coin, so the early game has an income before the first heist.
- A new **First steps** checklist and a **?** help panel list the controls, so a new player is never guessing.

![A Runner standing at the edge of a foundation and building the tile in front of it.](shot-worker-building.jpg "Real build screenshot: a worker mid-job, turned to face the tile it is building.")

Crew now **turn to face what they are working on** when they dig, build, repair or haul, not only the way they walk.

## Real floors and rock

Until now the dungeon was flat coloured blocks. The dug floors and the rock now use the real tile models, with several variants mixed so the walls do not look stamped.

![Dug floor and rock with the real models.](shot-terrain-art.jpg "Real build screenshot: dug flagstone floor and rock tiles.")

## Panels that do not overlap

Playtesting showed menus covering each other and tab labels clipped to "Roo". Panels on each side now live in a stack, so they flow instead of colliding. The Zones list scrolls when the window is short, tabs are always as wide as their text, and a new automated test checks every panel and button at two window sizes.

![The Rooms tab at 1024 by 600.](shot-docked-panels.jpg "Real build screenshot: Zones list, First steps and the toolbar all fit at a small window size.")

Next up: polishing the slice, then save and load.
