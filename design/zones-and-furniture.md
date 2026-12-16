# Zones and furniture (Louis design change)

> **Current design lives in [the GDD](GDD.md).** If this file disagrees with the GDD, the GDD wins. This file keeps the detail and the history.

Status: DRAFT for Louis. Replaces "a bigger room gives more" (`tiles_per_slot`,
`tiles_per_station`, oil/Supplies cap per tile) and the fixed 3x3 Table. All numbers are
starting values in data. Still at the playtest gate: no M4.5, no new room types.

## 1. Zones
- You paint a rectangle of any size, at least 2x2 (Table and Kitchen 3x3). No maximum.
- Zone types = the 5 existing rooms: Table, Bunks, Kitchen, Cistern, Hoard.
- Cost per tile: 5 Coin (Table 10), no Supplies. Runners build the floor as today.
- **A zone gives nothing by itself.** Size only gives space to place furniture.

## 2. Furniture
Footprint is in tiles (W x D). Costs are Coin + Supplies, paid when you place it.

| Zone | Piece (glb) | Size | Cost | Adds |
|---|---|---|---|---|
| Table | map_table **(required, 1)** | 2x1 | 0 + 0 | Hiring and wages work |
| Table | chair, wall_map, portrait | 1x1 | 5 + 0 | Looks only |
| Bunks | bunk **(required)** | 1x2 | 20 + 2 | +2 beds (a double-decker bunk) |
| Bunks | footlocker, candle_shelf | 1x1 | 5 + 0 | Looks only |
| Kitchen | hearth **(required, 1)** | 2x1 | 30 + 3 | Kitchen can serve meals |
| Kitchen | trestle_table | 2x1 | 15 + 2 | +2 seats |
| Kitchen | bench | 2x1 | 10 + 1 | +2 seats; must touch a table |
| Cistern | oil_tank **(required)** | 2x2 | 60 + 6 | +200 oil cap, +1 tending station |
| Cistern | hand_pump | 1x1 | 25 + 2 | +1 tending station; needs a tank |
| Cistern | oil_drum_rack | 1x1 | 15 + 1 | +50 oil cap |
| Hoard | chest_closed **(required)** | 1x1 | 15 + 1 | +50 Supplies cap, +1 sorting station |
| Hoard | crate_sacks | 1x1 | 10 + 1 | +25 Supplies cap |
| Hoard | appraisal_cage | 2x1 | 25 + 2 | +1 sorting station; needs a chest |

State art, not placed by you: bunk_occupied (someone sleeps), chest_open (being sorted),
coin heaps sparse/half/full (Hoard fill). bunk_private, vault_door, skull_niche, candles,
lamp_rack, pot_rack, barrel_sacks, counterweight: later decor, not in this pass.

**Placement rules**
- Only inside a zone of the matching type, only on built floor, no overlap.
- Rotate in 90 degree steps (R key). Furniture is walkable in this pass (no path rework).
- Required piece: a zone without it does nothing and the panel says why
  ("No oil tank: place one").
- Placing pays up front and leaves a ghost. A Runner builds it as one `build` job
  (6 s, data). It works only when built.
- Remove: unbuilt 100% refund, built 50% (same as rooms). A bed or seat in use cannot be
  removed until the Runner leaves. Removing a zone removes its furniture with refunds.
- No zone resizing in this pass: remove and repaint.

## 3. Player flow
1. Pick a zone type, drag a rectangle on dug floor (cheap, Coin only).
2. Runners build the floor.
3. Click the zone: a **furniture palette** opens with only that zone's pieces and costs.
4. Place a piece; R rotates; red ghost = not allowed (reason shown).
5. A Runner builds it; the panel number goes up.
6. Keep adding pieces until the zone is full, or paint a bigger zone.

Room panel: `Bone Bunks 5x6` / `Beds: 2 of 5 in use (5 bunks)` /
`Space: 10 of 30 tiles used`. Missing required piece shows first, in red.

## 4. Code changes
- New `furniture.json` (pieces per zone type: size, costs, adds, required, needs) and catalog.
- Furniture registry per room (cells, rotation, built) plus a placement validator.
- Beds/seats: `need_seeking` counts bunk/table/bench cells, not `tiles / tiles_per_slot`.
- Stations, oil cap, Supplies cap: `station_service`, oil store, Supplies cap sum furniture.
- Construction: one build job per piece; removal and refunds.
- `rooms.json`: drop `tiles_per_slot`, station tile rules, Table `max_size`; new zone cost.
- Tool controller: furniture tool + rotate; map view draws placed glbs (drop `prop_per_slot`).
- Room panel and palette UI; hiring checks the map table is built.

## 5. Stories (rough days)
1. Furniture data, catalog, validator, unit tests (1.5)
2. Registry, placement tool, rotate, ghost (2)
3. Build jobs, removal, refunds (1)
4. Beds and seats from furniture (1)
5. Stations and caps from furniture (1)
6. Zone cost, Table any size, map table gate (0.5)
7. Palette and panel UI, screenshots (1.5)
8. Fix old tests, playthrough check (1)

**Total about 9.5 days (two weeks with slack).**

## 6. Codex assets (new request AR-025)
- Confirm footprints and a centred pivot that rotates cleanly: bunk 1x2, map_table 2x1,
  hearth 2x1, trestle_table 2x1, bench 2x1, oil_tank 2x2, appraisal_cage 2x1.
- **Tileable 1x1 floor per zone type** (floors are now stretched, which breaks at any size).
- Second bunk skin (bunk_b), kitchen stool 1x1, small oil tank 1x1 (cheap early option).
- Bench and table that line up when placed side by side.
- Wall pieces for any zone size (straight wall 1 tile, corner) per zone type.

## 7. Recommendation: after the retest
Finish gate tuning A-E, retest, then do zones first thing after the gate.
- Roadmap: +2 weeks before M4.5; doing it now delays the retest and mixes two changes, so
  we could not tell which one fixed Louis's problems.
- Saves: there is no save system yet, so nothing to migrate (cheaper now than later).
- Tests: slot, station and cap tests are rewritten; the tuning E bed-cell fix is replaced.
- Risk: art (tileable floors) may lag; keep coloured slabs until it lands.
