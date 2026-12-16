# Recreation: a mental break from the workday (Louis, 2026-12-16)

> **Current design lives in [the GDD](GDD.md).** If this file disagrees with the GDD, the GDD wins. This file keeps the detail and the history.

Status: DRAFT, decided for Louis except the 3 choices in section 9. Creative director pass 2026-12-16: item list cut to 9 lean pieces, Rat Pit added as a recreation piece and the Lookout training site, darts refined, two Undercroft pieces added (Dumb-Show Booth, Quiet Lamp niche), role likes added. Builds on `m4-economy-and-needs.md` (needs, Loyalty), `gate-tuning.md` section F (unmet needs cost Loyalty), `zones-and-furniture.md` (zones, furniture), `floors-and-hallways.md` (floors, hallway decor, noise), design bible section 5 (retraining) and `m45-intruders-and-command.md` section 4 (fight rolls). Sizes are XS to L. Every number is a starting value in data. Loyalty stays the single happiness stat: Recreation is a **need that feeds Loyalty**, not a second mood meter. The feature sits behind one data switch (`staff.json.needs.recreation_enabled`, default false) and stays off until the gate says KEEP.

## 1. The Recreation need

Display name **Recreation** (Runner info panel and icon label). It is an activity need like Food and Rest, so it cannot be mistaken for a second happiness stat. Range 0-100, start 100, per Runner.

| Item | Value | Notes |
|---|---|---|
| Decay | 40 per awake day | Not while asleep (like Rest). From 100 to the seek line takes about 1.6 awake days |
| Grace | no decay and no Loyalty effect before day 3 (`recreation_grace_days`) | Time to build the room; keeps the first session untouched |
| Seek (forced) | Recreation < 35 | Leaves the current job, like Food and Rest |
| Seek (idle) | Recreation < 70 and the Runner has no job | Idle time is free, so a bored idle Runner takes a break early. Failed idle searches cost nothing |
| Break length | until Recreation 90 or 90 s, whichever first | A typical 35 to 90 break is 40 to 110 s at 1x depending on the piece, about 8 percent of a Runner's time |
| Recover | per piece, `recreation_per_minute` (1 minute = 1/10 day at 1x) | Section 4 |
| Work speed | Recreation < 20: x0.9 (small, product with Food and Rest) | Worst case with Food 0 and Rest under 10 is x0.225, same ladder as today |
| Priority | Food, then Rest, then Recreation | `begin()` tries them in that order. Recreation never overrides an active player order (move, guard, capture); it waits until the order ends |

Return to work: the session releases the job; it reopens on the board and the Runner returns to it or to autopilot, as after eating (design bible section 8, "returns to its previous job and autopilot").

Failure: no Crown and Rat, no free place, no route, or a forced break search that fails retries every `retry_hours` (1) and the Runner keeps working. A failed **forced** search sets `no_unwind_today` (section 2).

**Data keys, `staff.json.needs`:** `recreation_enabled` false, `recreation_decay_per_awake_day` 40, `recreation_seek_below` 35, `recreation_idle_seek_below` 70, `recreation_break_until` 90, `recreation_max_break_seconds` 90, `recreation_low_below` 20, `recreation_low_mult` 0.9, `recreation_grace_days` 3, `recreation_room` "crown_and_rat", `recreation_repeat_decay` 0.75, `recreation_repeat_floor` 0.4, `recreation_rate_cell_weight` 0.1, `social_overlap_seconds` 10, `social_bonus_per_other` 0.1, `social_bonus_max` 0.3, `ale_min_supplies` 5, `liked_piece_mult` 1.25.

## 2. Loyalty link (mirrors gate-tuning F)

Keys in `staff.json.loyalty`: `bored` -1, `no_unwind` -1, `social` +1, `care_floor` -6 becomes **-8**.

- **Bored:** Recreation < 35 at day change adds `bored` to `care_term` (joins hungry -2 and tired -1).
- **Nowhere to unwind:** set `no_unwind_today` when a forced search failed today. At day change adds `no_unwind` -1 (smaller than no bed or no meal: it is not a survival need). Several failures in a day count once.
- **Care OK:** the +1 `care_ok` now needs Food, Rest **and** Recreation all fine.
- **Cap:** `care_floor` rises from -6 to -8, because the worst day gains two more terms (-1 and -1). Without the raise a crew that is already starving would hide the new rule. Still one bad day cannot wipe out a crew (8 of 50).
- **Good break (social):** if a Runner finished a break at a social piece overlapping at least one other Runner for at least 10 s, set `social_today`. At day change +1 Loyalty, **once per day**, added after `care_term` and outside the floor (positives are never capped by it).
- Day-change order: wages, Loyalty (`pay_term + care_term + social`), hallway decor (+1 max, FH-H3), informer check, candidate refresh. Flags clear after the Loyalty step.
- Readable: Runner info line shows `Went without a break` and `Had a good laugh`; the Recreation bar sits under Rest.

**Worked example (day 5, paid):**
1. Everything fine, and a game of Crowns and Rats with a mate: +1 paid, +1 care OK, +1 social = **+3**.
2. Food 55, Rest 60, Recreation 20, no room: bored -1, no unwind -1, paid +1 = **-1**.
3. Worst day: Food 20 no seat (-2, -2), Rest 20 slept on the floor (-1, -2), bored -1, no unwind -1 = -9, capped at -8, paid +1 = **-7**.

An un-built room costs Loyalty slowly: -1 a day from day 3 means 50 to the warning line (40) in 10 days and to informer (15) in about 35. The nudge is firm but not an emergency.

## 3. The room: The Crown and Rat

Zone type id `crown_and_rat`. Name: **The Crown and Rat** (kept by the creative director pass: it comes straight from the crew's own knucklebones game, Crowns and Rats, lore bible 6.1, reads like a tavern sign, and now also echoes the Rat Pit inside it).

**Lore (design intent, for the narrative director to polish).** A low merchants' cellar the crew call the Crown and Rat, after the game that never ends there. Thieves who spend all day in the dark and all night listening for boots need one room where nobody counts the take, nobody talks about the job and the only thing at stake is a few chalk marks on a post. Candle's Law keeps it honest: a split is a promise, so no tally is ever gambled, only your own pocket coin and your pride; and no blood without need, so a quarrel goes to the Pit, never to a knife. It is the place a Wick learns the slang, an old Candle tells the Old Candle stories again, and a new Lookout learns to take a punch.

**Tone test for every piece (creative director).** Each piece must be (1) something a household of thieves would drag into a cellar from stolen or salvaged stuff, (2) one clear silhouette at far zoom, under 1.4 m, (3) buildable as a placeholder from boxes and cylinders, and (4) different from every other piece in what it does, not only in how it looks. Pieces that failed: the card nook (a second table game next to the dice table; its booth back sits on the 1.4 m line), the wall bench (the same quiet job as the mending bench, and the hallway already has benches), the tally slate (decor with no job; the chalk tallies moved onto the Rat Pit posts), the minstrel corner (a paid outsider in a secret lair breaks "one door, one mouth"; replaced by the crew's own Dumb-Show Booth).

| Property | Value |
|---|---|
| Min size | 3x3, no max (a zone gives nothing by itself; pieces give places). The Rat Pit needs a room at least 4x4, in practice 4x6 or bigger to fit the required table |
| Cost per tile | 5 Coin, 0 Supplies (same as Bunks and Kitchen) |
| Default floor | `barge_plank` (free, old barge timber). Plank's Bunks-only Rest bonus does not apply here |
| Blocked floors | `wet_slate` (damp spoils the ale). Earth, brick, chequer, cobble and flagstone are allowed |
| Floors (levels) | One plane today; allowed on every level a zone is allowed. Must connect to the Table by floor |
| Tier | 0, `unlocked` false until gate KEEP |
| Required piece | `dice_table` (no table, no games: panel says "No Crowns and Rats table: place one") |

## 4. Furniture (9 pieces, `furniture.json` zone type `crown_and_rat`)

All floor mount except the overhead lanterns. All pieces are walkable (zones pass rule). Places = slots, one per cell group like beds. Rates are Recreation per minute of play before multipliers. No piece is taller than 1.4 m. "Auto" social means every place counts as social when at least one other Runner is there (audiences).

| Piece (display name) | Size | Cost (Coin + Supplies) | Places | Per minute | Social | Noise | One line |
|---|---|---|---|---|---|---|---|
| `dice_table` (Crowns and Rats Table, required) | 2x1 | 15 + 1 | 4 | 70 | yes | 2 | The crew's knucklebones game, played on a scarred slab; the all-rounder |
| `rat_pit` (The Rat Pit) | 4x4 | 45 + 3 | 2 fighters + 6 watchers | 60 fighter, 85 watcher | yes (watchers auto) | 4 | A roped square of sawdust: settle it with fists, not knives. Lookout training site (4.2) |
| `dart_lane` (Plume Board) | 3x1 | 20 + 1 | 2 | 65 | yes | 2 | Darts at an old Watch shield nailed to a coffin lid; hit the plume, win the round |
| `ale_barrel` (Ale Barrel) | 1x1 | 25 + 2 | 2 | 100 | no | 3 | Stolen ale on a rack; 1 Supplies per drink, **Tipsy** after (4.1) |
| `puppet_booth` (Dumb-Show Booth) | 2x2 | 30 + 2 | 4 | 55 | auto | 2 | Hand puppets act out a fat Counting House clerk and a plumed Blue, and the Blue always loses. No words, max 1 per room |
| `candle_stools` (Story Circle) | 2x2 | 22 + 1 | 4 | 55 | yes | 1 | Low stools round a candle cluster; Old Candle stories that grow with each telling |
| `mending_bench` (Mending Bench) | 2x1 | 12 + 1 | 2 | 40 | no | 0 | Mend boots, whet blades; the cheap quiet piece |
| `lamp_niche` (Quiet Lamp Niche) | 1x1 | 18 + 1 | 1 | 45 | no | 0 | A hooded lamp of the Temple of the Quiet Lamp where a Candle lights a stub for someone Gone to the Lamp |
| `string_lanterns` (Horn Lanterns) | 1x1 overhead | 14 + 0 | 0 | 0 | no | 0 | `adds.lamps` 1 (existing lit-speed rule); top at or under 1.4 m |

**Recreation by crew role (data only).** A Runner's role can like pieces: rate x `liked_piece_mult` (1.25). The pick score uses the liked rate, so a mixed crew drifts to its own corners without any new rule. Key `staff.json.roles.<id>.recreation_likes`.

| Role | Likes |
|---|---|
| Runner | `ale_barrel`, `puppet_booth` |
| Lookout | `rat_pit` (fighter or watcher), `dart_lane` |
| Tinker | `mending_bench`, `lamp_niche` |
| Cutpurse | `dice_table`, `dart_lane` |
| Fixer (off until switched on) | `candle_stools`, `puppet_booth` |

**Rules**
- **Pick:** a break goes to the free place with the lowest `path_length - 0.1 x effective_rate`, so a piece 40 per minute better is worth 4 extra cells of walking. Ties by room id. `effective_rate` includes the like multiplier.
- **Social:** at a social piece the rate gets +10 percent per other Runner there, max +30 percent. Overlap of 10 s sets `social_today` for both.
- **Variety (diminishing returns):** `repeat_mult = max(0.75^n, 0.4)`, n = breaks already finished today at the same piece id by that Runner. A second dart session pays less, so crews spread across pieces.
- **Dark room:** lamps work as elsewhere; a dark room recovers at x0.5.
- **Noise** is `noise_points` of the pieces in use. Exposed as `RoomNoise.active(room_id)`; M6 Suspicion will read it. Today it has two effects: awake crew **inside the room** do not hear step noise (floors-and-hallways V1b), and the panel shows "Loud" at 6 points or more. A bout in the Rat Pit plus a dice game is Loud. Intruders never learn the room's layout from noise (fog of knowledge). Place it away from the entrances anyway.
- **On duty:** a Lookout on a Guard order or Watch duty does not drink, spar or take a break. Their Recreation still decays, so they take one afterwards.
- **No double job:** a Runner already eating or asleep is not interrupted; the break waits.
- **Booth and pit limits:** `max_per_zone` 1 for `puppet_booth` and `rat_pit`.

### 4.1 Ale

Needs `Supplies >= ale_min_supplies` (5), so meals always win the last Supplies. It costs `drink_supplies` 1 on arrival (like a meal). After the break the Runner may become **Tipsy** (Louis, 2026-12-16: a chance that grows per drink). Each Runner counts drinks per day (`drinks_today`, reset at day change). Chance of Tipsy by drink number is `tipsy_chance_by_drink` = [0, 0.35, 0.7, 1.0] (first drink safe, fourth and later certain); the roll uses the sim's seeded RNG so tests are deterministic. When Tipsy: work x0.85 for 8 game hours (`tipsy_hours`), a swaying status icon and the info line `Tipsy`. Drinking again while Tipsy only refreshes the timer; the repeat multiplier still applies. A Tipsy Runner may not take a fighter place (no drunk brawls; it keeps the pit readable).

### 4.2 The Rat Pit (recreation piece and Lookout training site)

**Lore.** A square of old cistern floor ringed with rope cut from a chapel bell-pull and four barrel-stave posts covered in chalk tallies. Candle's Law says no blood without need, so the old guild sent every quarrel to the Pit: fists only, first to yield, and it ends there. Lookouts learn their trade in it, and everyone else bets their own pocket coin on them.

**Decision: a piece, not a second zone.** One zone, one unlock, one noise source, and it can share a room with the dice table. Training a Lookout at a piece matches how a Tinker trains in the Cartographer's Crypt. `max_per_zone` 1.

**Places.** 2 `fighter` places on the inner 2x2, 6 `watcher` places on the outer ring cells (`slot_kinds` in `furniture.json`). The ring stays walkable.

**Bouts.**
- A **bout** runs while both fighter places are held (two Runners on a break, a trainee and a partner, or two trainees). Fighter rate 60, watcher rate 85: watching is the bigger treat, fighting is the bigger risk.
- A lone fighter works the straw dummy at `bag_rate_per_minute` 35 and is not social.
- Watcher places are only offered to the pick while a bout is on. When the bout ends, the watchers' breaks end (counted as finished).
- **Anyone can brawl for fun.** Any Runner on a break may take a fighter place, except a Tipsy one. They get Recreation and risk a bruise; only Lookouts grow from it.
- **Bruises (the visible trade-off).** At the end of each bout every fighter rolls `bruise_chance` 0.15 (seeded RNG). **Bruised:** work x0.9 and Grit -2 in M4.5 fights for `bruised_hours` 8, a status icon and the info line `Bruised`. Not stackable, a new bruise refreshes the timer. Sparring the night before a raid is a real choice.
- **Purse (betting tie-in with Coin).** The crew bet their own wages; that is flavour only. The player can switch **Fight purse** on in the room panel: each bout that starts with at least one watcher costs `pit_purse_coin` 2 Coin from the guild, and watchers get x1.3 for that bout. If Coin is short there is no purse for that bout (no debt). It is a Coin sink, never a faucet (see choice 2).

**Lookout training (plugs into M45-T1).** Retraining a Runner to Lookout (design bible section 5) uses the Rat Pit as its job room.
- Keys `staff.json.training.lookout`: `room` "crown_and_rat", `piece` "rat_pit", `minutes` 4, `coin` 20, `supplies` 2, `partner_mult` 1.5, `pit_fight_on_finish` 3, `fallback_piece` "guard_post", `fallback_minutes_mult` 1.5.
- The trainee holds a fighter place for the whole `retrain` job (off duty, paid up front, cancel refunds half, as M45-T1). It is work, not a break: no Recreation gain and no `social_today`.
- **The trainee spars:** while the other fighter place is held (a Runner brawling for fun, a Lookout on a break, another trainee) the clock runs x1.5, about 2.7 minutes instead of 4. Alone, the trainee works the dummy at x1.0. A training spar is a bout, so watchers can come and watch, and the trainee rolls for a bruise when the job ends.
- On finish: role Lookout, wage switches at once, `pit_fight` = 3.
- **Fallback:** if no unlocked Crown and Rat with a Rat Pit exists (for example before recreation is switched on), a Lookout can train at a hallway `guard_post` at x1.5 minutes (6) with no `pit_fight` on finish (see choice 3).
- A hired specialist Lookout starts at `pit_fight` 0: money buys the role now, the Pit makes them better later.

**Skill growth and defence (M4.5 tie, small on purpose).**
- `pit_fight` is a per-Runner number, 0 to `pit_fight_max` 10, shown as `Pit-hardened +n` on the info panel.
- A Lookout who finishes a bout with a partner (fun, or as the partner of a trainee) gains `pit_fight_per_bout` +1, at most `pit_fight_per_day_max` 1 per day. Roles that grow are listed in `pit_growth_roles` ["lookout"]; Runners and others brawl for fun only.
- In M4.5 combat the defender's fight is `roles.<id>.combat.fight + pit_fight`. A fully pit-hardened Lookout is 65 instead of 55: against a burglar that is +5 percentage points to hit (`hit_chance = clamp(50 + (my_fight - their_fight) / 2, 10, 90)`). Worth building, never a must.
- Bruised Grit -2 applies to the current and max Grit for the timer (a Lookout at 10 fights at 8).
- Keys in `staff.json.roles.lookout.combat`: `pit_fight_max` 10, `pit_fight_per_bout` 1, `pit_fight_per_day_max` 1; in `staff.json.needs`: `bruise_chance` 0.15, `bruised_hours` 8, `bruised_work_mult` 0.9, `bruised_grit_minus` 2, `pit_purse_coin` 2, `pit_purse_watcher_mult` 1.3, `bag_rate_per_minute` 35; `pit_growth_roles` in `staff.json.training`. Save fields: `pit_fight`, `bruised_until_tick`, `pit_fight_gained_today`.

## 5. Formulas

- Gain per tick: `rate_per_minute x like_mult x piece_social x repeat_mult x light_mult x purse_mult / (ticks_per_day / 10) x ticks`. `like_mult` is 1.25 for a liked piece, else 1. `purse_mult` is 1.3 for a watcher in a purse bout, else 1.
- Decay per tick: `recreation_decay_per_awake_day / ticks_per_day` (awake only).
- Break ends at `recreation_break_until`, at `recreation_max_break_seconds`, when the room goes away, or (watchers) when the bout ends.
- Work multiplier: existing ladder x0.9 if Recreation < 20, x0.85 if Tipsy, x0.9 if Bruised.
- Training progress per tick: `1 x (partner_mult if the other fighter place is held, else 1)`; done at `minutes`.
- Defender fight: `roles.<id>.combat.fight + pit_fight`; Grit while Bruised: `grit - bruised_grit_minus`.

## 6. Edge cases and balance

- **Time cost:** a break is about 8 percent of a Runner's day, worth about 0.3 Coin of the 4 Coin wage. The idle rule means a crew with no jobs pays nothing for breaks.
- **Capacity:** 60 Runners need about 4 busy places at once. Variety and social piece choice, not raw places, are the pressure.
- **Cost per Loyalty point:** wages buy nothing past +1 (paid). Hallway decor: 4 points of banners and benches (about 32 Coin) is +1 a day, capped. Recreation: a 3x3 room (45 Coin) plus Crowns and Rats Table, Mending Bench and lanterns (41 Coin) is 86 Coin for 6 places and turns a -2 day into a +1 to +3 day for everyone. It is the strongest Loyalty lever per Coin on purpose, because it also costs crew time and Supplies; Loyalty has no benefit beyond the informer line, so there is no runaway.
- **Stacking:** social +1 and hallway decor +1 are separate, so the best day is +1 paid, +1 care OK, +1 social, +1 decor = +4. Decor stays capped at +1.
- **Sinks:** Coin: floor, pieces, fight purse, training fee, lost work. Supplies: ale 1 per drink, training 2. A 10-crew pub where a third of breaks are ale is about 2 to 3 Supplies a day against about 11 a day on meals and 20 a day per Hoard station; real, not crushing. There are no new faucets.
- **No Table or Table dark:** nothing changes; breaks do not need the Table.
- **Room deleted mid-break:** session aborts, retries in an hour, no flag set. Mid-training: the job cancels with the half refund (M45-T1).
- **Pit edge cases:** a fighter called to a Guard order leaves at once and the bout ends (no bruise roll for the one who left). Two trainees spar each other at x1.5 each. A Runner who is Bruised may still fight (refreshes the timer). `pit_fight` survives a role change away from Lookout but only counts in combat for roles that fight.
- **Degenerate:** parking Runners at the barrel is capped by the variety multiplier, `ale_min_supplies` and Tipsy; farming social Loyalty is capped at +1 a day; one Runner alone cannot be social; farming `pit_fight` is capped at +1 a day and 10 total, and every bout risks a bruise.
- **Removal:** a place in use blocks removal, same as beds and seats.

## 7. Data and code

- **`rooms.json`:** `crown_and_rat` with `min_size`, `cost_per_tile`, `default_floor`, `blocked_floors`, `slot_key` "recreation_slots", `slot_label` "Places", `purpose`, `size_rule`, `art` (zone kit), `unlocked` false.
- **`furniture.json`:** the 9 pieces; per-piece keys `tipsy_chance_by_drink`, `display_name`, `recreation_per_minute` (pit: `fighter_per_minute`, `watcher_per_minute`), `social` (true, false or "auto"), `noise`, `drink_supplies`, `tipsy_hours`, `max_per_zone`, `slot_kinds`, `training_for` ("lookout" on `rat_pit`), and `adds.recreation_slots` / `adds.lamps`. `reason_texts`: `no_dice_table`, `ale_low_supplies`, `pit_room_too_small`.
- **`staff.json`:** keys in sections 1, 2 and 4.2; `roles.<id>.recreation_likes`; `training.lookout`; `texts` for the info lines (`Went without a break`, `Had a good laugh`, `Tipsy`, `Bruised`, `Pit-hardened +n`).
- **`hud.json`:** Recreation label, `Loud`, `Tipsy`, `Bruised`, `Fight purse`.
- **Code (`src/core/`):** `staff/staff_member.gd` (recreation, `tipsy_until_tick`, `bruised_until_tick`, `pit_fight`, `no_unwind_today`, `social_today`), `staff/staff_config.gd` (new keys), `staff/needs.gd` (decay, `is_bored`, work multiplier), `staff/need_seeking.gd` (third branch, session kind `&"fun"`, piece pick with likes, social overlap, repeat counts, watcher offer only during a bout), new `staff/rat_pit.gd` (bout state, bruise roll, purse, `pit_fight` gain), `staff/loyalty.gd` (`care_term`, `social`, flag clear), `staff/status_icon.gd` (bored, unwinding, tipsy, bruised), `rooms/room_catalog.gd` and `furniture/furniture_catalog.gd` (per-piece rate lookup, slot kinds), `furniture/furniture_validator.gd` (`max_per_zone`, room size for the pit). New `staff/room_noise.gd`. Training hooks live with M45-T1 (`training.lookout` site lookup); the combat read of `pit_fight` and Bruised Grit sits in the M4.5 fight roll (S08).
- **Tests (`tests/unit/staff/`, `tests/unit/furniture/`):** decay awake-only; grace; forced versus idle seek; Food and Rest win priority; order blocks a break; pick score with likes; variety floor; social overlap sets the flag once; ale blocked under 5 Supplies; Tipsy multiplier; Tipsy cannot fight; watcher places only during a bout; bruise roll with a fixed seed; purse charged once per bout and skipped when Coin is short; `pit_fight` +1 per day cap and max 10; training x1.5 with a partner; fallback at the guard post gives no `pit_fight`; `care_term` worked examples above; flags clear. Integration: 6 Runners, 4 places, 2 days, Loyalty and Coin as expected; a Runner retrained to Lookout at the pit with a sparring partner finishes in about 2.7 minutes and fights at 58.
- **Evidence (`production/qa/evidence/recreation/`):** palette with 9 pieces; room panel with Places x of y and the Fight purse toggle; Runner info line with Recreation and `Pit-hardened`; unwinding, bored, tipsy and bruised icons at two zooms; a dice game with 3 Runners; a bout with watchers; a Loud room.

## 8. Stories (XS to L, slotted in `production/milestones/gate-tuning-stories.md` as GT-11 to GT-18)

| ID | Story | Size | Depends on |
|---|---|---|---|
| GT-11 | Recreation data, Needs, Loyalty rules (flag off) | S | GT-10 |
| GT-12 | Crown and Rat zone and 9 pieces as data (locked) | S | GT-01 |
| GT-13 | Seeking, likes, variety, social, break session | M | GT-11, GT-12 |
| GT-14 | Ale, Tipsy, noise hook | S | GT-13 |
| GT-15 | UI: palette, panel (with Fight purse), info lines, status icons | M | GT-13, GT-08 |
| GT-16 | Art wiring (AR-053) and evidence | S | AR-053 |
| GT-17 | Balance run and smoke check, switch on | XS | GT-14 to GT-16, GT-18 |
| GT-18 | Rat Pit: bouts, watchers, bruises, purse, Lookout training site and `pit_fight` | M | GT-13, M45-T1, S08 |

GT-11 and GT-12 are safe to land now: the switch is off and the zone is locked, so the retest build (GT-09) is unchanged. **Blocked until gate KEEP:** turning on `recreation_enabled`, unlocking the zone and GT-13 to GT-18. The M4.5 first playable slice is untouched: `pit_fight` defaults to 0 and Bruised never happens with the switch off, so the M4.5 fight roll is unchanged.

## 9. Decisions for Louis

Settled by this pass (say if you disagree): the room name stays **The Crown and Rat**; "nowhere to unwind" costs **-1 with a 3-day grace** (it is not a survival need, unlike a bed or a meal); the Rat Pit is a **piece** inside the room, not a second room.

1. **Ale barrel in or out? (decided: in, Tipsy chance grows per drink)** In: Supplies sink, a Tipsy work penalty, noise. Out: simpler, no drink penalty. Recommend **in**, with the small penalty.
2. **How does betting touch the guild's Coin?** (a) Fight purse: the guild pays 2 Coin a bout for a better show (a sink, pick); (b) house cut: the guild takes 1 Coin a bout from the crew's bets (a small new income); (c) flavour only, no Coin. Recommend **(a)**: the economy has no new faucets on purpose, and Candle's Law says the guild never profits from its own crew's pockets.
3. **Where do Lookouts train before the Crown and Rat unlocks?** (a) At a hallway guard post, slower (6 minutes) and with no Pit-hardened bonus (pick); (b) nowhere: hire Lookouts until the Pit exists. Recommend **(a)**: retraining lands in M4.5 and should not wait on the recreation gate, while the Pit stays the better place to train.

## 10. Art

One request: `design/asset-requests/AR-053-recreation-room.md` (10 furniture glb including `ale_barrel_low`, 4 zone-kit glb, 2 previews, 5 icons).
