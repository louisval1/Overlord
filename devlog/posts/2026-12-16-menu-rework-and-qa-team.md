---
title: A tidier menu, and a QA team that plays the game for us
date: 2026-12-16 14:40
tags: ui, qa
summary: The build menu now has four tabs and nine zone buttons, there is a Settings screen, and automated test players now walk the game and flag anything broken.
cover: shot-bar-tabs.jpg
---
The first playtests showed the same thing: the game had more tools than the screen had room for. This round was about making them easy to find.

## The menu

The bar at the bottom is now split into four tabs: **Dig**, **Zones**, **Defence** and **Crew**. Everything you can build has a home.

- The Zones tab shows a button for every zone type, with a small picture and a short name (Table, Bunks, Kitchen, Hoard, Crypt, Cells and so on). Types you have not unlocked yet are greyed out, so you can see what is coming.
- Tables are solid now, with seats beside them, so crew no longer walk through the furniture.
- A new **Settings** screen lets you make the text bigger, remap any key and change the command keys.
- The Crew window is narrower, so it no longer covers half the map.

![The tabbed build bar.](shot-bar-tabs.jpg "Real build screenshot: the tabbed bar. A painted plank floor shows in the Bunks zone.")

Some of the zone pictures are stand-ins for now (small furniture icons). Proper art for the rest is on its way.

## The QA team

Playtesting by hand is slow, and we cannot do it all day. So the project now has a small team of **automated test players**. They run in the background on every change:

- A **panel bot** opens every window at two screen sizes and checks that nothing runs off the edge or covers something else.
- A **soak bot** builds a small base, hires a crew and lets days go by, with raids sent in on a schedule. It watches for crew that are stuck, starving or standing idle, and for anything that slowly leaks memory.
- Each new feature gets its own steps. Recreation, Research and floors all have a check that fails the build if they stop working.

They have already earned their keep. They found crew who froze mid-meal when a fight broke out, and storage jobs that could not be reached once tables became solid. Both are fixed.

A game that tests itself is a game that can change quickly without breaking. The next posts cover what the crew do when the work is done (Recreation), the Tinkers' research tree and the new floor painting.
