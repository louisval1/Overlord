# Cursor Set Proposal

Status: proposal for Louis (game director). Owners: UX designer (flow, a11y), game designer view (what the player must know at a glance). Art style is art-director's call.

## Principle (game-designer view)

The cursor answers one question at a glance: "what will my next click do?" So: one silhouette per verb, never reused for two verbs. The player should be able to tell the tool from the cursor shape alone, in peripheral vision. Hover contexts (hostile, own crew) change the cursor only when the click would do something different from the active tool.

Priority when several apply (highest wins): busy > forbidden > armed command (Move/Attack/Guard/Patrol) > hover context (hostile/crew, Select tool and smart-order only) > active tool > default.

## 1. Cursor table

Hotspots are in a 32x32 image, (x,y) from top-left. "Keep" = file exists today.

| id | Depicts | Hotspot | Shows when |
|---|---|---|---|
| default | Plain arrow | 3,2 | Over HUD/menus/panels, fallback (Keep) |
| select | Arrow with small selection-box corner | 3,2 | Tool SELECT, empty ground (Keep) |
| dig | Pickaxe, head toward the tip | 4,4 | Tool DIG (Keep) |
| remove | Hammer-and-crossed-bar / demolish mallet (NOT a circle-slash) | 6,6 | Tool REMOVE. Today it wrongly uses `forbidden`, which clashes with invalid feedback. New |
| place_room | Corner-bracket rectangle with a plus | 16,16 | Tool PLACE_ROOM, over valid area. New |
| floor | Paint roller / brush with a tile swatch | 5,27 | Tool FLOOR painter. New |
| wall | Brick trowel over a short wall segment | 5,27 | Tool WALL. New |
| door | Door with arched top and a small hinge arc | 16,16 | Tool DOOR. New |
| furniture | Chair/crate silhouette on a grid diamond | 16,16 | Tool FURNITURE. New |
| trap | Spiked plate / jaw-trap silhouette | 16,16 | Tool TRAP. New |
| resize | Four-way arrow-corner (diagonal double arrow on a bracket) | 16,16 | Tool RESIZE, and over a room handle. New |
| build | Generic hammer | 4,4 | Fallback only for a future unlisted tool (Keep, demoted) |
| move | Boot print with arrow | 16,16 | Command Move armed (Keep file, not wired) |
| attack | Crossed swords | 16,16 | Command Attack armed (Keep file, not wired) |
| guard | Shield on a flag pole | 8,26 | Command Guard armed (Y key too). New |
| patrol | Looped arrow with numbered pin | 8,26 | Command Patrol armed; stays while waypoints are collected. New |
| capture | Open hand gripping a flag/chain | 16,16 | Smart order resolves to CAPTURE (select tool, units selected, hover capturable). New |
| hostile | Crosshair ring with small tick marks | 16,16 | Units selected, hovering a hostile intruder (smart order = ATTACK). New |
| crew | Hand-pointer over a small unit pip | 8,6 | Hovering own crew (click selects or inspects). New |
| forbidden | Circle with diagonal slash, centred | 16,16 | Invalid placement or refused command (see 2) (Keep) |
| busy | Hourglass / spinning ring | 16,16 | Loading, save/load, blocking modal. New |
| pan | Open hand | 16,16 | Camera pan available (edge scroll or pan key held). New |
| drag | Closed fist | 16,16 | Camera drag in progress (middle/space drag). New |

Notes:
- 15 new files, 5 kept and wired, 2 kept (default, build).
- Smart-order text in `_update_command_cursor` (the floating card text) stays: the cursor shape says the verb, the card text says the target. Neither replaces the other.
- Move on the smart-order path (units selected, hover walkable ground) uses `move` too; plain Select with nothing selected uses `select`.
- Right-click Dig clear-drag uses `dig` with no change.

## 2. Invalid-placement rule

1. Any tool whose click would be refused at the hovered cell swaps its cursor to `forbidden` (circle-slash, centred). The shape change is the primary cue and is colour independent.
2. In addition the ghost preview on the map tints red AND shows a hatched/striped fill, so colourblind players read it from pattern.
3. Same rule for armed commands refused by `armed_bad_cell` / `armed_no_target`: cursor goes `forbidden` while hovering a bad cell, and the refusal text key still shows as today.
4. `forbidden` is reserved for "not allowed here". Remove therefore gets its own art, so "demolish" is never confused with "blocked".
5. The tool glyph is lost while forbidden; acceptable because the toolbar highlight still shows the tool (fix the stuck Zone highlight separately).
6. Needs a programmer hook: cursor skin must receive a "cell valid" flag per frame (not designed here).

## 3. Accessibility

- Sizes: 32 (default), 48 (large). Offer 64 only if cheap. Setting lives in Accessibility options. Author each at 64 and downscale, so the 32 and 48 sets are crisp rather than stretched; ship as `cursor_<id>.png` (32) and `cursor_<id>_48.png`. Hotspot scales by 1.5 for 48.
- Contrast: every cursor has a 2 px near-black outer outline plus a 1 px light inner rim, so it reads on dark dungeon floor and bright lava or water.
- Not colour alone: each cursor has a unique silhouette, and no two tools differ by hue only. Valid/invalid is shape (circle-slash) plus pattern, never red versus green.
- Option "System cursor" falls back to the OS pointer for players who need OS-level scaling or high-contrast cursors.
- No cursor animation by default. `busy` may spin only when reduced motion is off; otherwise static hourglass.
- Hotspot at the visual tip or centre so click accuracy matches what is drawn (Fitts: no offset surprises).

## 4. File disposition

- Keep as is: `cursor_select`, `cursor_dig`, `cursor_default`, `cursor_forbidden`, `cursor_move`, `cursor_attack`, `cursor_build` (fallback).
- Possible art refresh to match S2 later: select, dig, move, attack, default.
- New (15): remove, place_room, floor, wall, door, furniture, trap, resize, guard, patrol, capture, hostile, crew, busy, pan, drag (16 counting drag; pan and drag may share one sheet).
- Code follow-up (not done here): `cursor_skin.gd` BY_TOOL needs entries for all tools; REMOVE must stop pointing at `forbidden`; it must also listen to CommandMode.changed and a hover-context signal.

## 5. Art brief (S2 style)

Reference: `design/asset-requests/refs/s2-stylised-painted-scene.png`.

- Stylised painted look: soft rounded shapes, no pixel-hard bevels, gentle painterly shading with 2-3 value steps.
- Saturated palette, one dominant hue per cursor family: build tools warm gold, commands cool blue, danger/hostile warm red, neutral grey-cream for default/select. Hue is a secondary cue only.
- Strong rim light from upper left on every glyph, a thin bright edge, so it pops against dark dungeon tiles.
- Dark 2 px outline outside the rim light for contrast on any background.
- Glyph fills about 70 percent of the 32 px canvas, transparent background, tip or centre on the stated hotspot.
- Consistent light direction and outline weight across all 22; test side by side at 32 and 48 on dark, bright and busy backgrounds.
- Delivery: PNG with alpha, master at 64, exports at 32 and 48.
