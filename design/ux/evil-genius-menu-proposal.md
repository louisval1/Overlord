# Menu rework proposal: Evil Genius-style layout (draft for Louis)

Status: proposal, not approved. Date 2026-12-16. Layout, flow and interaction only.
All art, icons, names and look stay original Undercroft (slate, soot, candle-gold, verdigris).
Code read: `src/ui/hud.gd`, `command_bar.gd`, `staff_panel.gd`, `research_panel.gd`,
`furniture_palette_panel.gd`, `selection_card.gd`, `game_menu.gd`, `barrier_palette.gd`, GDD section 12.
Not read in full: `ui_chrome.gd`, `input_setup.gd` (key conflicts below must be checked).

## Research basis and its limits

The search tool returned result listings only; I could not open the pages. The Evil Genius
description below is therefore from general knowledge of the two games, cross-checked against
the titles of the sources, and is **medium confidence on exact icon names and counts**. Verify
against footage before art is briefed. Sources consulted (listings):
[PC Gamer EG2 guide](https://www.pcgamer.com/evil-genius-2-guide),
[EG2 base-building guide, GameSkinny](https://www.gameskinny.com/tips/evil-genius-2-base-building-guide/),
[Evil Genius wiki: Rooms](https://evilgenius.fandom.com/wiki/Rooms),
[VGC EG2 review ("dopey henchmen")](https://www.videogameschronicle.com/reviews/evil-genius-2-review-an-entertaining-sim-let-down-by-dopey-henchmen/),
[Wccftech EG2 review](https://wccftech.com/review/evil-genius-2-world-domination/),
[Gamasutra/Game Developer postmortem-style piece on EG's world domination layer](https://www.gamedeveloper.com/design/missed-it-by-that-much-or-when-great-games-go-bad-the-world-domination-part-),
[Evil Genius, Wikipedia](https://en.wikipedia.org/wiki/Evil_Genius_(video_game)).

## (a) Current structure

```
+-------------------------------------------------------------------------------+
| TOP BAR: Coin  Supplies          Day N HH:MM [Pause 1x 2x 3x] [Top-down][Menu]|
+--------------------+--------------------------------------+-------------------+
| LEFT DOCK (flows)  |                                      | RIGHT DOCK        |
|  Directive card    |            MAP                       |  InfoPanel (sel.) |
|  Zones list  (tab  |                                      |  Barrier palette  |
|   Zones only, or   |  (center windows: Crew/Hire&Jobs,    |  Door panel       |
|   Furniture palette|   Research, Prisoner screen)         |  Selection card   |
|   when furnishing) |                                      |  (disabled; folded|
+--------------------+--------------------------------------+   into CommandBar)|
| status line + placement cost line                                             |
+-------------------------------------------------------------------------------+
| BOTTOM BAR  [Dig][Zones][Defence][Crew]        <- 4 tabs                      |
|  [Select Z][Remove Del] | tab row: Dig X, Floor O + floor dropdown |           |
|    Zones: Zone T, Furniture F + 3-col zone-type grid (only >=1280 wide)        |
|    Defence: Wall B, Door N, Trap I | Crew: Hire&Jobs, Research (extras)        |
|    [Resize G][Delete zone] only while a zone is selected                      |
|  --- OR, when crew selected + Select tool: whole bar swaps to CommandBar ---  |
|  [armed hint] [portraits strip 12 max] [Move Attack Guard Patrol Hold Auto    |
|                                          Stance Done]                          |
+-------------------------------------------------------------------------------+
Esc: cancel armed tool -> close Crew window -> game menu (Resume/Save/Load/Settings)
```

Constraints: 1280x720 is the design size; 1024x600 is the floor. The zone-type grid hides below
1280 wide, so narrow windows lose the icon list and fall back to the text Zones list in the left
dock. Left dock height shrinks to fit above the toolbar and scrolls; Directive card is suppressed
under 700 px tall. Minimum text 18 px (project target; several labels in `command_bar.gd` are 12 px).

Clunk points seen in code: (1) the same task is reachable from three places (tab row, zone grid,
left-dock list); (2) the bottom bar changes meaning (tools vs unit commands) with no visible cause;
(3) Furniture is both a tool and a panel opened by selecting a zone; (4) Research and Hire & Jobs sit
as "extras" on the Crew tab; (5) the left dock changes content by tab, so the eye must hunt;
(6) crew commands sit far from the unit portraits' on-map location and need a mode switch;
(7) the bar grows in height with the content, shifting the status lines.

## (b) Evil Genius patterns worth adopting

| EG pattern (medium confidence) | Why it works | Mapped to Undercroft |
|---|---|---|
| One fixed corner dock of large category icons that never changes | Muscle memory, one place to look | Bottom-left icon column: Dig, Zones, Defence, Crew, Research (6th slot reserved for Heists/Map) |
| Category opens a flyout list beside the dock; second level for categories inside (rooms grouped by purpose) | Short lists, no tab strip | Flyout panel above the dock. Zones grouped: Work, Living, Storage, Prison |
| Room list is an icon grid with name, cost and size on hover or focus, locked ones greyed with reason | Scan by shape, details on demand | Replace both the text list and the 3-col grid with one icon grid plus a detail strip |
| Placement is a ghost with green/red validity and a cost readout; right-click or Esc leaves | Immediate feedback | Already close (place preview line). Keep, move cost line next to the cursor |
| Selecting a thing opens a context panel in a fixed spot with that thing's actions | Actions follow selection | One Context Panel bottom-centre: zone (Furniture, Resize, Delete), door, crew (orders), trap |
| Minion panel lists roles with counts; click a role selects/cycles its members; idle members flagged | Fast mass selection | Crew flyout: role rows with count and idle count; click selects all of the role, click again cycles |
| Contextual default order (right-click ground = move, right-click enemy = attack) | No arming step for the common order | Right-click order when crew selected; arming buttons stay for Guard, Patrol |
| Alerts as icon stack at screen edge; click jumps to the spot | Never lose an event | Event feed becomes icon stack under the top bar; Tab cycles (already in GDD) |
| Research and world map as full-screen-ish windows from the same dock | One entry model | Research window opened from the dock (already built); Heist cards later |

Good in EG: the dock is stable, room placement is forgiving, alerts are glanceable.
Clunky in EG (reviews of EG2 point at henchmen behaviour and dense management more than the bar):
deep sub-menus, minion micro-management with little feedback on why they idle, big icon-only
buttons with no text. We keep text labels beside icons and a "why idle" line in the Crew panel.

## (c) Proposed structure, 1280x720

Layout rules: dock fixed bottom-left (72 px buttons at 1280x720; 56 px at 1024x600). Flyout
opens to the right of the dock, bottom-aligned, max 400 x 420 (scrolls). Context Panel bottom-centre,
max 560 x 150. Select is the default state: Esc always returns to it, so there is no Select button.
Remove stays a dock-adjacent button plus Del.

### Idle (nothing selected, Select tool)
```
+------------------------------------------------------------------------------+
| Coin 120  Supplies 8/40        Day 3 09:40  [||][1x][2x][3x]   [Top-down][Menu]|
+------------------------------------------------------------------------------+
|[Directive card]                                                   [!] alert  |
|                                                                   [!] alert  |
|                             MAP                                               |
|                                                                               |
|                                                                               |
|  status line                                                                  |
| [Del Remove]                                                                  |
| [1 Dig    ]                                                                   |
| [2 Zones  ]                                                                   |
| [3 Defence]                                                                   |
| [4 Crew 5 ]  <- count badge + idle number (text, not colour only)             |
| [5 Research]                                                                  |
+------------------------------------------------------------------------------+
```

### Build-zone submenu (Zones pressed, a zone type picked)
```
|                                                                               |
|            MAP (ghost rectangle, green tick / red cross + cost at cursor)     |
|                                                                               |
| +--------------------------+                                                  |
| | ZONES      [Work][Living][Store][Prison]   <- group chips, Left/Right keys   |
| | [icon][icon][icon][icon]  icon grid, locked ones show a padlock + "Tier 2"  |
| | [icon][icon][icon][icon]                                                    |
| | Selected: Guild Hall  min 3x3  4c/tile  (detail strip, also on focus)       |
| +--------------------------+                                                  |
| [Del][1 Dig][2 Zones*][3 Defence][4 Crew][5 Research]                         |
```
Dig flyout: Dig (X), Floor (O) with floor swatches replacing the OptionButton. Defence flyout:
Wall (B), Door (N), Trap (I) as the same icon grid; the Barrier palette becomes this flyout's detail strip.

### Zone selected
```
|                           MAP (zone outline highlighted)                       |
|   +----------------------------------------------------+                      |
|   | CONTEXT: Guild Hall  (staffed 2/4, Needs: Table)  [warning icon + text]   ||
|   | [F Furniture] [G Resize] [Delete zone]   (Delete asks twice, shows refund)||
|   | Furniture cards (horizontal strip, scrolls) appear when F is pressed       ||
|   +----------------------------------------------------+                      |
```
Holding Cells: Context Panel adds [Prisoners] which opens the prisoner screen (no longer auto-opens).

### Crew selected
```
|                            MAP (selected crew ringed + role glyph)             |
|   +-------------------------------------------------------------------------+ |
|   | [face Ana Lookout Grit 3/5 Guarding] [face ...] [+3]   (portraits)      | |
|   | [Move M][Attack A][Guard][Patrol][Hold][Auto][Stance: Capture C][Done]  | |
|   | Right-click ground = Move, right-click foe = Attack     Esc = Done      | |
|   +-------------------------------------------------------------------------+ |
```
Dock stays visible and usable: picking a dock item deselects crew (tools never swap under the player).
Commands are shown only if a selected role can use them (existing rule kept).

### Crew panel (Crew pressed)
```
| +---------------------------------+                                          |
| | CREW                  [Hire & Jobs] |                                       |
| | Thugs      6  idle 2  [select all]  |  click row = select role, click again |
| | Lookouts   3  idle 0                |  cycles through members               |
| | Runners    4  idle 1  (on run: 2)   |  idle rows show text "idle", not just |
| | Idle: Ana - no path to Hall  (why)  |  colour                               |
| +---------------------------------+                                          |
```
Hire & Jobs and the roster stay as the centre window, reached from here. Research is its own dock button.

## (d) Current vs proposed

| Concern | Current | Proposed |
|---|---|---|
| Category access | 4 tab buttons in a centred bottom bar | 5 icon+label buttons in a fixed bottom-left column, keys 1-5 |
| Tools list | Row changes per tab, Select/Remove global | Flyout icon grid per category; Select implicit (Esc), Remove button + Del |
| Zone picking | Tab grid (>=1280 only) + dock text list + Zone tool | One flyout icon grid, grouped, detail strip, works at 1024 |
| Furniture | Tool + palette + opens on zone select | Context Panel action on a selected zone (key F kept) |
| Zone actions | Bar buttons Resize/Delete appear and disappear | Context Panel for the selected zone |
| Crew commands | Whole bottom bar swaps | Context Panel bottom-centre; dock never swaps |
| Mass select | Portrait double-click | Crew flyout role rows with counts and idle |
| Orders | Arm a button, then click | Right-click default order, arming kept for Guard/Patrol |
| Research | "Extras" button in Crew tab | Own dock button |
| Right dock | Info panel, barrier, door, card | Info text folds into Context Panel; right edge keeps alerts only |
| Esc | cancel tool, close Crew window, game menu | cancel armed/ghost, close flyout, deselect, close windows, game menu |

## (e) Accessibility requirements

- Every command has a key. Categories 1-5 (check conflicts with `input_setup.gd`, F1-F3 speed, Space pause, Tab alerts); existing tool letters kept. In a flyout: arrows move, Enter picks, Left/Right changes group chip, Esc closes. Context Panel actions have letter keys shown on the button text. All remappable in Settings (extend the existing remap list).
- Gamepad: focus ring traverses dock -> flyout -> context panel with d-pad; LB/RB cycles dock categories, A picks, B is Esc. Define the order explicitly with focus neighbours.
- Focus: every button `FOCUS_ALL` (today portraits and command buttons are `FOCUS_NONE`; must change). Keep the existing 3 px bright outline. Focus never lands on a hidden control; opening a flyout focuses its first enabled item and closing returns focus to its dock button.
- Not colour alone: locked = padlock glyph + text reason; invalid placement = cross glyph + text; idle/alarm = icon + word; role = glyph shape plus initial, not just the blue/amber square; armed command = outline plus the armed hint text, not only a modulate tint; warnings pair an icon with text.
- Text: 18 px minimum at text scale 1.0 (raise `command_bar` 12 px labels and the 12 px portrait text), scales 0.8x-1.5x from Settings; panels must reflow or scroll at 1.5x at both 1280x720 and 1024x600. Hit targets 44 px or more.
- Esc order, top first: (1) armed command or placement ghost; (2) open flyout; (3) selection (crew/zone); (4) centre window (Crew, Research, Prisoners); (5) game menu, which pauses. Right-click cancels only when no crew are selected (see choice 1).
- Motion: flyout open is a 100 ms slide, skippable and off under reduced motion; no flashing alerts, alert stack pulses at most once.
- Audio/haptic: each pick, invalid action and alert has a UI sound event through the audio event system; refusals read out as status text.

## (f) New UI art for Codex (originals only; extend `design/asset-requests/AR-068-ui-chrome.md`)

1. Dock category icons, 64 px, states normal/hover/active/disabled: Dig, Zones, Defence, Crew, Research, plus a reserved Heists slot.
2. Dock frame and flyout frame (9-slice), flyout pointer notch, Context Panel frame, group-chip tab frames.
3. Remove, Resize, Furniture, Delete-zone, Prisoners icons for the Context Panel (reuse existing tool icons where they exist).
4. Zone-type icons for every zone id at 64 px (`assets/ui/icons/rooms/<id>.png`; several use furniture thumbnails today). Padlock, tier pip and "needs piece" glyphs.
5. Floor swatches (small tile thumbnails) for the Floor choice; wall/door/trap tier thumbnails.
6. Crew role glyphs (Thug, Lookout, Runner) as distinct silhouettes, an idle glyph, count badge frame.
7. Alert icon set check against `assets/ui/icons/alerts/` (add Crew idle, Unpaid, Prisoner escaped if missing).
8. Cursor skins for contextual orders: move, attack, invalid (extends `cursor_skin.gd`).

## (g) Implementation size and test impact

| Piece | Size |
|---|---|
| Dock + flyout framework (replaces tabs/toolbar rows in `hud.gd`) | L |
| Zone icon grid with groups and detail strip (merges list, grid, barrier palette) | M |
| Context Panel for zone/door/trap (move Resize/Delete/Furniture/Prisoners) | M |
| Crew context bar move + focusability + right-click orders | M |
| Crew flyout (role counts, idle reasons, cycle select) | M |
| Key map, remap list, focus order, Esc chain | S |
| Alert icon stack | S |
| Art hookup | S |
| **Whole rework** | **L** (best staged: dock+flyout first, then context panel, then crew) |

Tests that reference the tabs and would change:
`tests/integration/main/command_bar_test.gd` (line 27, `current_tab() == "build"`),
`main_clarity_test.gd` (58, 60 `show_tab`), `main_layout_test.gd` (25), `main_staff_panel_test.gd`
(34 `show_tab(&"crew")`; its `Tab_jobs` is the Staff panel's own tab and is unaffected),
`tests/qa/qa_scenarios.gd` (about 11 lines pressing `Tab_build/rooms/defence/crew`, lines 28-217),
plus `src/main.gd` (4 refs) and `staff_panel.gd` (5 refs, toolbar-button wiring and "close on tab switch").
Cheapest path: keep `show_tab`/`current_tab` as thin shims mapping old ids (build, rooms, defence,
crew) to dock categories while tests migrate, so QA scenarios change in one pass. Screenshot evidence
needed per screen at 1280x720 and 1024x600 (`production/qa/evidence/`).

## (g2) Fluidity and UI art pass (added at Louis's request)

Motion (all through one `UiMotion` helper so timings live in data, plus a Settings "Reduce motion" toggle that sets every duration to 0):
- Flyouts slide 12 px and fade in over 120 ms (ease-out), close in 90 ms (ease-in); the dock button eases to its active state.
- Buttons: hover lifts 1 px with a soft glow (80 ms), press sinks and darkens (50 ms), disabled does not respond. Same curve everywhere.
- Context Panel slides up from the bottom edge when a selection appears and slides away on deselect; content swaps crossfade (100 ms) instead of popping.
- Zone grid items scale 1.0 to 1.04 on focus; tab/group chips slide an underline between chips.
- Alert icons slide in once from the right, pulse once, then rest.
- No motion blocks input: every transition is interruptible and input works mid-animation.

Style: one shared Undercroft UI skin (slate panels, soot borders, candle-gold accents, verdigris for positive states), one corner radius, one 9-slice frame set, one icon outline weight. Every button state (normal, hover, pressed, focus, disabled) is drawn, not tinted.

UI art pass requested from Codex through the asset queue (extends section f): frame set, button state sheets, group-chip tabs, dock and category icons, zone icons, with each piece reviewed against the art direction before acceptance. Until art lands, the build uses the current placeholder skin through the same theme so art drops in without code changes.

## (h) Open choices for Louis

1. **Right-click.** Today right-click is the global Cancel (`input_setup.gd`). EG uses it as the default order.
   A) Contextual order when crew are selected, cancel otherwise; Esc always cancels. B) Keep as Cancel.
   Recommend A: removes the arm-then-click step for the commonest order; the cursor skin and hint line make it learnable.
2. **Dock position.** A) Bottom-left vertical column like EG. B) Keep a bottom-centre horizontal row.
   Recommend A: fixed corner for muscle memory and more map width; B is less change and keeps today's anchoring.
3. **Furniture.** A) Only via the selected zone's Context Panel (F kept). B) Also a standalone Furniture category.
   Recommend A: furniture belongs to a zone; one path, fewer buttons. B suits players who plan before zoning.
4. **Scope of first slice.** A) Full rework in three stages. B) Dock + flyout + zone grid only, leaving Crew bar as is for now.
   Recommend B first: it fixes the most-used and most-duplicated flow (zone picking at 1024 wide) and is testable alone; do the crew move next.
