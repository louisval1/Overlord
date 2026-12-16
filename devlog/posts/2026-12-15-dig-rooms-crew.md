---
title: Digging in: map, rooms and the first crew
date: 2026-12-15 16:20
tags: milestone, gameplay
summary: Milestones 1 to 3. A map you can look around, rock you can dig, rooms you can place and little people who do the work themselves.
cover: shot-m2-placed.jpg
---
Everything starts with a hole in the ground. Milestones 1 to 3 were about making that hole feel good.

## Milestone 1: a place to look at

A 64 by 64 map of soft rock, hard rock, bedrock and ore veins, with a small cavern already dug out. The camera sits at an isometric angle and you can pan, zoom and rotate it in 90 degree steps. Hover a tile and it glows; click and you see what it is.

It is made of plain placeholder blocks. That is fine: the question for Milestone 1 was only "does moving around feel right?"

## Milestone 2: dig and build

You drag across rock to mark it for digging, and drag out rooms. Bad placements turn red and say why. Removing a room refunds part of its cost.

![A room placed on the map.](shot-m2-placed.jpg "Real build screenshot: Milestone 2, placing a room.")

## Milestone 3: the crew

Here the game starts to move on its own. Hire **Runners**, the guild's all-round workers, and they walk the map and pick jobs by priority. Dig a patch and a Runner goes and digs it. You do not micromanage; you set priorities and watch.

![Runners at work.](shot-m3-walk.jpg "Real build screenshot: a Runner on its way to a job.")

![Close-up of the Runner models.](shot-runners.jpg "Early Runner models, up close (placeholder art, to be replaced).")

Under the hood, 20 Runners can path around the map without jams, and an automated test suite checks the rules every time something changes.
