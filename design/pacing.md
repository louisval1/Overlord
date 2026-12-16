# Pacing: one timeline

Status: decided 2026-12-16 (Louis, "Coin trickle plus one timeline"). This table replaces the brief's
**Challenge** paragraph and the complexity ramp in `theme-undercroft/dungeon-builder-pass.md` section 4.
The Directives (M9 tutorial) and the intruder schedule (`assets/data/intruders.json`) follow it. When
they disagree, this file wins; change this file first.

**Clock.** One game day is 10 minutes of play at 1x (6,000 ticks at 10 ticks a second), so one hour is
25 seconds. Minute `m` of play is day `1 + m div 10`, hour `8 + (m mod 10) x 2.4`. Day 1 starts at 08:00.

**Rule.** One new idea at a time, the first instance is always safe, and building toys come before
people-management.

| Minute | Beat (what the player does) | New idea | Directive (plain words) | Intruders | In the build now |
|---|---|---|---|---|---|
| 0 to 3 | Enter by the Merrow Door, dig, place the Guildmaster's Table, hire a Runner | Dig, zones, hiring | "Dig out some space. Then raise the Table." (first-steps checklist) | none | yes |
| 3 to 7 | Dig and place the Bone Bunks and the Hoard; furniture goes in | Zones need furniture; rock types | "Give your crew somewhere to sleep." | none | yes |
| 7 to 10 | A fence visits the Hoard at 10:00 and 18:00 and pays Coin; first payday at the day change | Coin comes in, wages go out | "Keep the Hoard stocked; the fence pays." | none | yes (fence visit, wages) |
| 10 | **First test:** one burglar at 08:00 on day 2 walks the real layout | Watching the layout work | "Someone is coming. Lock the way to the Hoard." | burglar x1 | yes |
| 10 to 20 | Net trap, door and walls, two Lookouts (retrain a Runner at a Guard post), capture and Holding Cells | Defence, orders, capture | "Catch a burglar alive." | none | yes |
| 20 to 30 | Second burglar at 08:00 on day 4 (minute 30); ransom or recruit the first one | Prisoners | "Decide what to do with your guest." | burglar x1 (day 4) | yes |
| 30 and later | Spies, Watch probes and searches, supply runs, more door tiers | Later systems | per milestone | spy, watchman (kept as `schedule_later`) | no (held back) |

Moved later (not before minute 30): spies, the Watch, extra door tiers and the Bell tripwire, Loyalty
fallout, supply runs (M7), research (M5), events.

**What the build does today.** `intruders.json` `schedule` holds the two burglar rows; the spy and
the watchmen sit in `schedule_later` until the slice is judged. The door tool offers one tier and the
trap tool one trap (`placeable: false` in data). The Coin trickle is the guild tithe (`economy.json`
`stub_coin_per_hour`) plus the fence visit (`fence_visit`).
