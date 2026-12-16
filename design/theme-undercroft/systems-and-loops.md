> **Status note (2026-12-15):** Read `dungeon-builder-pass.md` and `live-defence-pass.md` first. They override this file: building is the main game, heists are supply-run cards, and raids are live on the map with no abstract strip or after-action. Roles are Runner, Tinker, Lookout, Cutpurse.

# The Undercroft: Systems and Loops (expansion draft v0.1)

> **Current design lives in [the GDD](../GDD.md).** If this file disagrees with the GDD, the GDD wins. This file keeps the detail and the history.

Audience: Louis. Status: proposal for your review, not merged into the design bible. Nothing in the existing files has been edited. Section 15 lists what would need to change if you adopt this.

Everything here assumes you pick **The Undercroft** from `design/theme-options.md`. Numbers are **starting tuning knobs**, not truths: they live in data files (per the coding standards) and you will change them after playtests. Where a number matters, it is written once in a table so you can find it later.

## How to read this document

- Each system has a "Why it is fun" note. If you cannot feel the fun in one sentence, the system is a candidate to cut.
- Formulas come with a small variable table. "Percent" means 0 to 100, not 0 to 1.
- Out of scope, always: multiplayer, tactical combat micro, direct unit control, cutscenes. Every fight in this document resolves as numbers with a short text report.
- Complexity warning, said once and honestly: this is the **full** vision. It is far bigger than a solo dev plus AI can ship by M9. Section 13 splits it into a minimum viable Undercroft and the rest, so you can build the first part and treat the rest as a menu.

---

## 1. The loop stack

A strategy game works when four loops of different lengths feed each other. A short loop gives you something to do right now. A long loop gives you a reason to care. If the short loop is boring, nobody reaches the long one. If the long loop is missing, the short one gets repetitive.

### 1.1 Moment to moment (seconds)

**What the player does:** points at things. Drag a dig area, drag a room, click a person, click a visitor at the door, press a button to seal a door.

**Why it is fun:** every action shows its result at once: a tunnel opens, a thief walks in, a candle lights. This is the M2 and M3 promise ("is digging and placing rooms fun on its own?") and it stays the heart of the game.

```mermaid
flowchart LR
    A[Spot something to fix] --> B[Point or drag to order it]
    B --> C[Crew walk over and work]
    C --> D[See the result at once]
    D --> A
```

### 1.2 Minute to minute (a few minutes)

**What the player does:** keeps the guild fed, paid and hidden while one task grows. A visitor knocks, a person gets tired, oil runs low, a room needs a neighbour.

**Why it is fun:** small juggling puzzles with clear signals. Each need has an icon, and the player is never more than one click from the fix.

```mermaid
flowchart LR
    A[Alert icon appears] --> B[Read the cause in the panel]
    B --> C{Fix now or later}
    C -->|Now| D[Spend coin or move crew]
    C -->|Later| E[Problem grows slowly]
    D --> F[Meters settle]
    E --> A
    F --> G[Next visitor or job arrives]
    G --> A
```

### 1.3 Session (about an hour)

**What the player does:** completes one **heist cycle**: scout a target, plan a crew, run the job, fence the loot, spend the coin, then answer the Watch's reaction.

**Why it is fun:** it is the classic caper rhythm: plan, tension, payoff, consequence. The payoff (coin) funds the next build, and the consequence (Suspicion) forces the next defence.

```mermaid
flowchart LR
    A[Scout a target] --> B[Pick crew and approach]
    B --> C[Heist resolves]
    C --> D[Loot to the Hoard]
    D --> E[Fence buys loot]
    E --> F[Spend coin on rooms and crew]
    C --> G[Suspicion rises]
    G --> H[Watch reacts]
    H --> I[Defend and lie low]
    F --> A
    I --> A
```

### 1.4 Campaign (many hours)

**What the player does:** climbs six districts and three room tiers, researches three branches, balances eight factions, and finally steals the Crown Ledger.

**Why it is fun:** the guild visibly grows from a damp cellar into a machine, and every new district changes the rules a little (new loot, new Watch habits, new fences).

```mermaid
flowchart LR
    A[Reclaim the catacombs] --> B[Win the Sinks]
    B --> C[Open the Canal Docks]
    C --> D[Take Market Row]
    D --> E[Survive the Plague Ward]
    E --> F[Infiltrate the Gilded Quarter]
    F --> G[Plan the Crown Ledger heist]
    G --> H[Win or go endless]
```

### 1.5 How the four loops feed each other

| Loop | Output it hands up | Input it needs from below |
|---|---|---|
| Moment | A built room, a person in the right place | None |
| Minute | A stable, fed, paid, hidden base | Built rooms |
| Session | Coin, loot, Suspicion changes, new recruits | A stable base |
| Campaign | New districts, tiers, factions | Completed session cycles |

---

## 2. The Heist system

**Why it is fun:** the player is a planner, not a fighter. The fun is choosing a target, reading the odds, picking people whose skills fit, and then reading the result. The risk is real because the people on the job are named characters the player has grown to like. This is also the main way the game gets exciting without any tactical combat: all the drama happens in the plan and in the aftermath report.

### 2.1 Heist lifecycle

Six stages. Only Plan and Crew need real attention. Scout is optional but pays back. Execute and Escape resolve as numbers. Aftermath is where the long consequences live.

```mermaid
flowchart LR
    A[Scout] --> B[Plan]
    B --> C[Crew assignment]
    C --> D[Execute]
    D --> E[Escape]
    E --> F[Aftermath]
    F --> A
```

| Stage | What happens | Player decision | Time (game) |
|---|---|---|---|
| Scout | A Lookout or Fixer watches the target. Each scouting day adds Scout Points (max 5) and may reveal a bonus (a guard's drinking habit, an unlocked window). | Spend days scouting or go in blind. | 1 to 5 days |
| Plan | Pick approach (stealth, con, force) and optional gear. The Long Table shows the odds. | Which approach, which gear, accept the risk. | Instant, game paused |
| Crew assignment | Fill five slots (see 2.3). Empty slots score zero. | Who goes, who stays home (and does their day job). | Instant |
| Execute | The crew leaves by an entrance and the job resolves (2.6). The player sees a one-line progress text and can recall the crew only in the first 20 percent of the trip. | Recall or continue. | 4 to 12 game hours |
| Escape | A second, shorter roll if the job went badly: can the crew get out? Lookouts matter most here. | None (auto), unless a Fixer has a bribe in hand. | Part of Execute |
| Aftermath | Loot arrives, Suspicion changes, wounded and captured are listed, loyalty shifts, a short report appears. | Pay ransoms, move loot, plan a response. | Next day |

An important rule: **crew on a heist are not at home.** Their day jobs (digging, hauling, guarding the door) stop. That is the real cost of a heist, and it makes the player feel the guild's thin spots. This is also why a good heist needs a good base.

### 2.2 Target types (10 examples)

Each target has a base difficulty (D0, 0 to 100), a base street value (V0, coin if sold at fair price), a noise rating (how much Suspicion a clean job still makes), and a preferred approach. Loot tier is explained in section 5.

| # | Target | D0 | V0 | Noise | Loot tier | Best approach | Flavour |
|---|---|---|---|---|---|---|---|
| 1 | Market stall till | 15 | 60 | 4 | Trinkets | Stealth | Starter job. Teaches the system. |
| 2 | Fishmonger's strongbox | 22 | 110 | 5 | Trinkets | Stealth | Easy, smells awful, morale joke. |
| 3 | Silk barge | 35 | 400 | 14 | Goods | Stealth or Con | Moves on a schedule, scoutable. |
| 4 | Tavern payroll run | 40 | 320 | 12 | Goods | Force | Fast, loud, hits the Docks. |
| 5 | Chapel relic | 48 | 650 | 12 | Valuables | Stealth | Clergy faction cares. |
| 6 | Wine merchant's cellar | 52 | 700 | 15 | Valuables | Con | Needs a fake buyer. |
| 7 | Alchemist's reagent vault | 60 | 900 | 18 | Valuables | Stealth | Feeds Alchemy research. |
| 8 | Noble's jewelled gala | 70 | 1,800 | 22 | Treasures | Con | Needs a good Face. |
| 9 | Counting House payroll coach | 78 | 2,600 | 35 | Treasures | Force | Huge reward, huge noise. |
| 10 | Counting House vault door (rehearsal) | 85 | 0 + Ledger clue | 25 | Clue | Stealth | Campaign chain, see section 14. |

Targets are **offered**, not unlimited. Each district shows 3 to 5 open targets at a time; new ones appear from informants, research, faction contracts, and scouting. This is the "operation target list" form of the world: abstract, no procedural map.

### 2.3 Crew composition and roles

A heist has five slots. The role names match the five core staff roles in section 6.

| Slot | Natural role | What it does for the crew |
|---|---|---|
| Lead | Cutpurse | Runs the job. Sets the tone. If the Lead is captured, the whole crew loses nerve. |
| Key | Tinker | Locks, alarms, disguises, forged papers. |
| Eyes | Lookout | Spots trouble early, covers the escape. |
| Face | Fixer | Talks the crew past guards, bribes, cons. |
| Hands | Runner | Carries the loot. More Hands means more loot can be moved. |

Rules:
- A person in their natural slot scores at **full** skill. In another slot, they score at **60 percent** (fit factor 0.6). This lets a small guild improvise, but it rewards specialists.
- Crew size is at most 5. At least a Lead is required.
- Slot weights depend on approach (2.4). That is what makes choosing the crew a puzzle: the same five people are good at one approach and weak at another.
- Relationships matter (section 6.7): two rivals in one crew reduce crew score; two friends improve it slightly.

### 2.4 Approach choices

| Approach | Loot multiplier | Suspicion multiplier | Wound chance (on failure) | Capture chance (on failure) | Needs | Feel |
|---|---|---|---|---|---|---|
| Stealth | 0.8 | 0.5 | Low (10 percent) | High (50 percent) | Key and Eyes strong | Quiet, patient, small profit |
| Con | 1.0 | 0.7 | Low (15 percent) | Medium (35 percent) | A strong Face, disguises | Clever, depends on one person |
| Force | 1.4 | 1.8 | High (50 percent) | Low (20 percent) | Lead and Hands strong | Big loot, big noise, injuries |

**Trade-off in plain words:** Stealth is the safest for Suspicion but earns the least and punishes a failure with captured crew. Force pays the most but screams your name across the district. Con sits between and bets everything on one talker, so losing the Face to injury or capture hurts a lot.

Slot weights per approach (each column sums to 1.0):

| Slot | Stealth | Con | Force |
|---|---|---|---|
| Lead | 0.25 | 0.20 | 0.35 |
| Key | 0.30 | 0.15 | 0.15 |
| Eyes | 0.30 | 0.10 | 0.10 |
| Face | 0.05 | 0.45 | 0.10 |
| Hands | 0.10 | 0.10 | 0.30 |

### 2.5 Risk and reward formulas

**Crew score** (0 to 100):

`C = sum over slots of ( weight[approach, slot] * skill[person] * fit[person, slot] )`

Then add gear and relationship modifiers: `C_total = C + gear + bond`.

**Difficulty** (0 to 100+):

`D = D0 + 0.4 * pressure[district] + guard_mod - 3 * scout_points`

**Success chance** (percent):

`P = clamp( 50 + (C_total - D), 5, 95 )`

**Outcome bands.** Roll `r` from 0 to 99:

| Band | Condition | Meaning |
|---|---|---|
| Clean success | `r < 0.6 * P` | Full loot, Suspicion at "clean" rate |
| Messy success | `0.6 * P <= r < P` | 85 percent loot, normal Suspicion, a wound chance |
| Failure | `P <= r < P + (100 - P) / 2` | No loot, extra Suspicion, wounds and captures roll |
| Disaster | the rest | No loot, big Suspicion, capture, and a burn roll (2.7) |

**Loot value** (coin-equivalent before fences):

`Loot = V0 * approach_loot_mult * outcome_loot_mult * (1 + 0.1 * (hands_skill / 50 - 1))`

with `outcome_loot_mult` = 1.0 clean, 0.85 messy, 0 otherwise. The Hands term lets a strong Runner add or remove up to about 10 percent.

**Suspicion made:**

`S = noise * approach_susp_mult * outcome_susp_mult`

with `outcome_susp_mult` = 0.5 clean, 1.0 messy, 1.5 failure, 2.5 disaster. District Suspicion rises by `S`, global by `0.4 * S` (section 3).

**Expected value** (shown on the Long Table as "Worth it?"):

`EV = P/100 * Loot_avg - (1 - P/100) * Loss_est`, where `Loss_est` is the average ransom plus healing cost.

| Symbol | Type | Range | Description |
|---|---|---|---|
| D0 | int | 10 to 90 | Target's base difficulty |
| pressure[district] | float | 0 to 100 | Watch pressure from section 3 |
| guard_mod | int | -10 to +20 | Event and Watch ladder modifier |
| scout_points | int | 0 to 5 | Scouting days completed |
| C_total | float | 0 to 125 | Crew score plus gear (max +15) plus bond (-10 to +5) |
| P | float | 5 to 95 | Success chance in percent |
| V0 | int | 60 to 2600 | Street value from the target table |
| S | float | 0 to about 88 | Suspicion made by the job |

**Output range note:** `P` is clamped so no job is ever certain or hopeless. That keeps surprise alive and avoids the "pick the 99 percent job forever" strategy. `S` is unbounded above in theory, so the meters (section 3) are capped at 100.

### 2.6 Execute and Escape

Execute is the single roll above. **Escape** is a second roll only for failure and disaster, and only if the crew has at least one Eyes slot filled:

`P_escape = clamp( 40 + eyes_skill * 0.5 - 0.2 * pressure[district], 10, 90 )`

If the escape roll fails, the wound and capture rolls are made at 1.5 times their listed chances. This is why Lookouts are never wasted: they turn a disaster into a bad day.

### 2.7 Failure outcomes

| Outcome | When | Effect | Player options |
|---|---|---|---|
| Wounded | Failure or messy success, per crew member | Injury (section 6.5): out of action for days, maybe permanent. | Pay a healer (Cartographer's Crypt with Alchemy research reduces cost). |
| Captured crew | Failure or disaster, per crew member | The person is jailed. Each day in jail they may talk (see 4.6). | Pay ransom (coin), break them out (a new heist), bribe a Watch clerk, or abandon them (loyalty hit across the guild). |
| Burned safehouse | Disaster only, roll `15 + 0.3 * pressure` percent | The entrance the crew used becomes **Compromised** (section 7.1). | Seal it, collapse it, or turn it into a trap. |
| Heat spike | Any failure | Suspicion at the failure and disaster rates. | Lie low. |
| Faction anger | If the target belongs to a faction | Reputation drops (section 10). | Apologise with coin or a favour. |

### 2.8 Worked example: the silk barge

**Setup:** target 3 (silk barge), D0 = 35, V0 = 400, noise 14. District: Canal Docks, current pressure 30. Scout points: 3. No guard modifier. Stealth approach.

Crew (skill 0 to 100, natural slot so fit = 1.0):
- Lead: Mara, 60
- Key: Pip, 55
- Eyes: Tam, 70
- Face: Joss, 40
- Hands: Brin, 45

Crew score: `C = 0.25*60 + 0.30*55 + 0.30*70 + 0.05*40 + 0.10*45 = 15 + 16.5 + 21 + 2 + 4.5 = 59`.
Gear (a good lockpick set): +5. No bonds. `C_total = 64`.

Difficulty: `D = 35 + 0.4*30 + 0 - 3*3 = 35 + 12 - 9 = 38`.

Success chance: `P = clamp(50 + (64 - 38), 5, 95) = 76 percent`.

Bands: clean if r under 45.6, messy 45.6 to 76, failure 76 to 88, disaster 88 to 100.

The roll is 52: **messy success.**
- Loot: `400 * 0.8 * 0.85 * (1 + 0.1*(45/50 - 1)) = 272 * 0.99 = about 269` coin-equivalent of silk goods.
- Suspicion: `14 * 0.5 * 1.0 = 7`. Canal Docks +7, global +2.8.
- Wound rolls at the "messy" level: Pip is cut on a hook and is out for three days.

The Aftermath screen reads like a short story: "The barge was lighter than hoped, Pip took a hook to the arm, the Docks watchmen are asking questions." The player now decides: sell the silk at once or hold it for Market Row's demand to rise (section 5).

---

## 3. Suspicion and the Watch

**Why it is fun:** Suspicion is the invisible hand on the player's shoulder. It never says "stop"; it says "you can, but the bill is coming." It converts every greedy choice into a future defence project, and it ties the world (heists) to the base (raids) in a way the player can see and manage.

### 3.1 The model: global plus per district

- **Global Suspicion G** (0 to 100): how much the city suspects "the guild is back".
- **District Suspicion d[i]** (0 to 100) for each of the six districts: how much that district's Watch is on edge.
- **Watch pressure** in a district combines both:

`pressure[i] = 0.7 * d[i] + 0.3 * G`

This means a loud heist hurts the district where it happened most, but any heist raises the whole city a little. A player can "farm" a quiet district only for so long.

### 3.2 Sources and decay

| Source | District change | Global change | Notes |
|---|---|---|---|
| Heist, per section 2.5 | +S | +0.4 S | Biggest source |
| Compromised entrance used by fence | +6 | +2 | Per visit |
| Captured thief talks | +8 | +4 | Daily while jailed (4.6) |
| Turncoat informs | +10 | +5 | One time |
| Gilt Hands rumour event | +5 | +2 | Random event |
| Informant tip purchased | -5 | -2 | Coin sink |
| Bribe Watch captain | -10 | -4 | 150 coin per use, rep cost |
| Lying low (no heist in district for 24 hours) | -3 per day | n/a | Baseline decay |
| Normal decay | -1 per day | -1.5 per day | Slow |
| Raid repelled | -15 in district | -8 | Reward for good defence |

Decay formula, applied each game day: `d[i] = max(0, d[i] - decay_i)` where `decay_i = 3` if no heist in district `i` in 24 hours, otherwise `1`. `G = max(0, G - 1.5)`.

### 3.3 The Watch response ladder

The ladder is read from `pressure[i]` in each district. Each rung adds to the one below. The UI shows a small thermometer with rungs, so the player sees the next one coming.

| Rung | Pressure | What the Watch does | Effect on the player |
|---|---|---|---|
| 0 Quiet | under 20 | Nothing special | None |
| 1 Patrols | 20 to 34 | Extra beat walkers | Heist difficulty +5 in that district |
| 2 Checkpoints | 35 to 49 | Stops at bridges and cellar doors | Fence arrivals -30 percent from that district, loot moves slower |
| 3 Informant crackdown | 50 to 64 | Watch buys and plants informants | Daily chance an entrance is Compromised rises (7.1), more plants among recruits (+15 percent) |
| 4 Search party | 65 to 84 | Probes cellars and sewers | Each 2 days, one hidden entrance in that district is tested (see 3.4) |
| 5 Full raid | 85 and above | Armed assault | Raid resolution (3.5) starts after a warning |

```mermaid
flowchart LR
    A[Quiet] --> B[Patrols]
    B --> C[Checkpoints]
    C --> D[Informant crackdown]
    D --> E[Search party]
    E --> F[Full raid]
    F --> G[Pressure falls if raid repelled]
```

### 3.4 Search party test

Every two game days at rung 4, the Watch tests one entrance in the district:

`P_found = clamp( 15 + 0.5 * (pressure - 65) + 20 * known_flag - secrecy_bonus, 5, 90 )`

| Symbol | Type | Range | Description |
|---|---|---|---|
| pressure | float | 65 to 100 | District pressure |
| known_flag | 0 or 1 | 0 or 1 | 1 if a fence, spy or turncoat knows this entrance |
| secrecy_bonus | float | 0 to 40 | Entrance Secrecy rating (7.1) * 0.4 |
| P_found | float | 5 to 90 | Percent chance the entrance is found |

If found, the entrance becomes **Compromised**; the player gets a notice and can seal it, collapse it, or turn it into a trap.

### 3.5 Raid resolution without tactical micro

A raid is a **race along a route**, resolved as numbers with a live strip on screen showing the cold blue lantern advancing through the tunnels. The player acts during the warning and during the raid only through buttons, never by moving units.

**Raid steps:**
1. **Warning window.** Lookouts and the Watchers' Nook give warning time `W = 30 + 15 * nook_tier + 10 * lookouts_awake` seconds of game time (at 1x speed). Informants can add 60.
2. **Entry.** The raid enters at the weakest known entrance (a compromised one, else the one with lowest Secrecy).
3. **Route.** The route is the shortest tunnel path to the Guildmaster's Table, broken into **stages**: each tunnel section, door and room on the path.
4. **Stage resolution.** At each stage, the raid's force `F` is reduced and time passes.
5. **End.** If `F` reaches 0, the raid is repelled. If the raid reaches the Table with `F > 0`, the guild falls.

**Raid force at start:**

`F0 = 80 + 20 * raid_count + 0.5 * (pressure - 85)`

**Stage resolution:**

`F = F - trap_dmg - guard_dmg - terrain_dmg`

`stage_time = base_time + seal_delay + collapse_delay`

| Defence | What it does | Numbers | Cost |
|---|---|---|---|
| Lookouts on duty | Add `guard_dmg` by repelling Watchmen in the stage's room | `guard_dmg = 6 * lookout_skill / 50` per Lookout in the room | Wages |
| Traps | Reduce force at the stage | Tripwire 8, pit 14, dart wall 10, flood sluice 20 (one use, 3 days to reset) | Build coin, resets |
| Hidden-door seal | Blocks a doorway as seamless rock. The Watch must find it | Delay 25 seconds, plus 30 percent chance they give up that route and take a longer one | 40 coin plus Lamp Cistern oil |
| Collapse tunnel | Player-pressed button. Destroys a marked tunnel stage | Route is cut. Watch re-routes (+60 s) or fails | Repair cost 120 coin per tile and 2 days of Runner work |
| Evacuation order | Moves the crew and the Hoard out of the Table | Saves crew and 70 percent of loot if the raid wins, but only if the warning allowed | None |

Terrain damage covers narrow passages (`terrain_dmg = 5` for a one-tile corridor, since the Watch cannot fight in a crowd).

**Why it is fun without combat:** the layout is the weapon. A player with a long, winding route past three trap rooms and a collapsible bottleneck wins without a single unit moving. This answers the base-builder question the brief asks ("where do I put things?") with a real stake.

**Aftermath of a repelled raid:** pressure falls, captured Watchmen can be interrogated for info, the player gets an informant tip and a small loot drop. **Aftermath of a lost raid at an outer room:** that room is damaged, crew is wounded or captured, and Suspicion stays high. **Aftermath at the Table:** guild falls (lose condition).

**Variable table (raid):**

| Symbol | Type | Range | Description |
|---|---|---|---|
| F0 | float | 80 to 250 | Starting force (higher with each prior raid) |
| raid_count | int | 0 to 6 | Raids already faced this campaign |
| W | int | 30 to 150 | Warning seconds before first stage |
| trap_dmg | float | 0 to 20 | Sum of untriggered traps at the stage |
| guard_dmg | float | 0 to 15 | Lookouts present |
| stage_time | int | 5 to 120 | Seconds spent at the stage |

**Output range:** `F` can fall below 0, which means "repelled". Show it as "Raid broken". No minimum is needed because result is binary.

---

## 4. Loyalty and turncoats

**Why it is fun:** this is the "someone in your own house might talk" feeling from the pitch. Because Loyalty is per person, every named thief becomes a small story: the grumbler, the sentimental one, the one you never quite trusted. The player cares about caring for them.

### 4.1 One bar per person

- Loyalty L runs 0 to 100. It starts at 50 plus background modifiers (6.8) plus a trait shift (4.2).
- The UI shows L **only when it is low** (under 40), as a small warning icon (as the original risks section advises). Hover shows the main causes.
- Loyalty **replaces** the Morale need from M3/M4. Rest and Food still exist; Morale becomes Loyalty with extra rules.

### 4.2 Loyalty factors (daily change)

`dL = pay_term + care_term + share_term + bond_term + fear_term + trait_term + event_term`

| Term | Rule | Range per day |
|---|---|---|
| pay_term | Paid on time +1. Late 1 day -2, 2 days -4, 3 or more days -6. A raise gives +5 once. | -6 to +1 |
| care_term | Fed and rested +1. Hungry -2. Unrested -1. Injured and untreated -2. Treated +1. | -3 to +2 |
| share_term | After a successful heist, each participant +3. A bonus share paid by the player +2 more. Left home from a profitable job -1. | -1 to +5 |
| bond_term | A friend in the guild +0.5. A rival -0.5. A friend captured: -6 once, and -2 more per day until freed or abandoned. | -2 to +1 |
| fear_term | District Watch rung 3 or higher: -1. Raid within 3 days: -2. | -3 to 0 |
| trait_term | See 4.3 | -1 to +1 |
| event_term | Events (section 12) | varies |

Loyalty is clamped 0 to 100. Output is a small daily number because the player must be able to see it drift and react in time.

### 4.3 Ten personality traits

Each person has **one trait** at hire (two for rare recruits, a good and a bad). Traits are visible after a short time on the payroll (and earlier with vetting, 4.4). They give small numbers and a narrative handle.

| # | Trait | Plain effect | Why it matters |
|---|---|---|---|
| 1 | Greedy | Pay terms count double (good and bad) | Needs coin, rewards raises |
| 2 | Loyal to a fault | +10 start L, -50 percent chance to inform | A rock, but hates seeing friends hurt (bond terms double) |
| 3 | Coward | In a raid, a stage they guard does only half damage. -1 L per raid | Keep away from the door |
| 4 | Hothead | +10 percent heist Lead score if Force, rivalries start twice as easily | A star with a temper |
| 5 | Gossip | Raises Suspicion +1 per week while L under 60. Friends form faster | Charming, leaky |
| 6 | Pious | Clergy faction reputation +, refuses church targets | Constrains the plan |
| 7 | Idealist | Hates ransom abandonments (-8 L). Gains +1 L per day in a guild at Reputation above 60 with the Beggars | Cares about the cause |
| 8 | Gambler | 10 percent chance of a debt event per week. +5 percent loot luck | Fun and dangerous |
| 9 | Ambitious | Wants promotion, loses 1 L per day without a title. +10 percent skill gain | Fast learner, flight risk |
| 10 | Quiet | Hidden: low info leak chance, no visible L icon until L under 20 | Hard to read, hard to catch |

### 4.4 Vetting recruits

A recruit has hidden fields: `is_plant` (a Watch plant, a Gilt Hands spy, or honest), `cover` (how well they hide it, 20 to 80), and true trait. The **Fixer** (or a Cutpurse with a low-skill penalty) runs vetting.

| Vetting step | Cost and time | What it reveals | Chance a plant is detected |
|---|---|---|---|
| Glance at the door | Free | Visible tells (a tattoo, a Watch gait) | `10 + 0.3 * vetter_skill - 0.5 * cover`, min 2 |
| Interview | 1 day, a Fixer | Trait, background, one lie | `30 + 0.4 * vetter_skill - 0.5 * cover` |
| Test job | 3 days, a small task like a market theft | Skill, loyalty under pressure | `45 + 0.2 * vetter_skill - 0.4 * cover` |
| Watchers' Nook peephole check | Instant if a Nook exists | Matches against known Gilt Hands marks | +15 flat vs rival spies |
| Background check (contacts) | 50 coin | Honest or not, binary | 75 percent if a Fixer has contacts in the district |

Rule: the **more steps taken, the longer the recruit waits at the door**, and good recruits get impatient and may leave. This is an honest trade between safety and speed.

Plants stay hidden until their trigger: a plant gives away one entrance or reports Suspicion after `3 + d6` days unless caught.

### 4.5 Double agents

A caught spy (a rival or a Watch plant) can be **turned** instead of expelled. The Fixer makes an offer: coin, safety, or leverage. Success chance:

`P_turn = clamp( 40 + offer_value / 10 + fixer_skill * 0.3 - spy_loyalty * 0.4, 5, 90 )`

A turned spy is a **Double Agent**. They report to you what they feed their old boss, and you can send them **false plans**: each false plan costs 40 coin of invented paperwork and lowers the next rival-sabotage chance by 50 percent. A Double Agent is a liability if they are caught by their old boss (they are killed and you gain a tip but lose the asset).

### 4.6 Interrogation

Captured Watchmen, rival spies and turncoats can be questioned in the Watchers' Nook (a "quiet room" corner). A Fixer is needed. The player chooses a **method**:

| Method | Information gain | Loyalty cost across guild | Risk |
|---|---|---|---|
| Talk | Low (30 percent chance of a useful fact) | 0 | Slow (1 day) |
| Bribe | Medium (55 percent) | 0 | Coin cost 50 |
| Squeeze | High (80 percent) | -3 for every Idealist or Loyal-to-a-fault person | The Beggars' reputation drops |

Reverse case: **your** captured thieves may talk. Each day in jail, `P_talk = clamp(5 + (50 - L)/2 + 5 * Watch_rung, 0, 60)` percent chance they give up an entrance. A quiet-trait person halves this.

### 4.7 The mole hunt mini-loop

Triggered when a **leak** happens (an entrance becomes Compromised without a Watch search, or a heist is sabotaged by a rival). The player runs a short investigation. It is a puzzle in the staff panel, not a separate screen.

```mermaid
flowchart LR
    A[Leak detected] --> B[Gather clues]
    B --> C[Narrow suspects]
    C --> D[Set a test]
    D --> E[Watch for the leak]
    E --> F{Mole found}
    F -->|Yes| G[Confront and decide fate]
    F -->|No| H[Wrong accusation or wait]
    H --> B
    G --> I[Loyalty and Suspicion adjust]
```

Steps:
1. **Clues.** Each leak yields 1 to 3 clues (who knew the entrance, who was out that night, who has low L). The suspect list is everyone whose `leak_score` is highest: `leak_score = (60 - L) + 15 * knew_it + 10 * trait_gossip - 10 * trait_quiet`.
2. **Test (canary).** Feed a **different false detail** to each of up to three suspects (a made-up entrance rumour). Cost 20 coin each. The next Watch or Gilt Hands action that matches reveals the mole.
3. **Confront.** Options: expel (L of friends -4), turn them (4.5), put them on trial (gives the guild a one-time Loyalty +3 for justice, but an Idealist -3), or let them go quietly (Suspicion +4).
4. **Wrong accusation.** An innocent accused loses 20 L, and any friends lose 5.

**Why it is fun:** it is a small detective game that appears at the right moment, uses information the player already has, and pays off with a story. It must stay optional: if the player ignores it, the leak keeps costing Suspicion.

---

## 5. Economy

**Why it is fun:** the economy has two "price" personalities. Coin is steady and boring; loot is exciting and variable. The player's choice about **when and to whom to sell** gives a market game on top of the heist game, with no extra screens beyond a fence list.

### 5.1 Currency and resources

| Resource | Meaning | Stored? | Notes |
|---|---|---|---|
| Coin | The one currency. Replaces Funds | Yes | Can go negative briefly (debt) |
| Loot | Stolen goods, in the Hoard (not coin until sold) | Yes, capped by Hoard capacity | Has tier and category |
| Supplies | Food and building materials (existing) | Yes, capped by Hoard/Kitchen | Mess uses it |
| Lamp oil | Burned by the Lamp Cistern. Replaces Power | Yes, capped by Cistern | Runs lamps and hidden-door mechanisms |
| Debt | What you owe rival factions | Number per faction | Interest accrues (5.5) |
| Rep | Per-faction standing | See section 10 | Not spent |
| Intel | Tips from informants and scouting | Yes | Spent on scouting bonuses and bribes |

### 5.2 Loot tiers

| Tier | Example goods | Base value range (coin) | Weight in Hoard | Notes |
|---|---|---|---|---|
| Trinkets | Cheap jewelry, tools | 20 to 100 | 1 | Always sell fast |
| Goods | Silk, spices, wine | 150 to 500 | 2 | Category demand matters |
| Valuables | Relics, reagents, fine art | 500 to 1,200 | 3 | Few buyers, high price |
| Treasures | Gem sets, noble plate | 1,200 to 3,000 | 5 | One or two specialist fences |
| Crown pieces | Seals, ledgers, state jewels | Not sold normally | 8 | Used for the endgame or special deals |

Each loot item has a **category** for demand: Textiles, Wine and Food, Relics, Reagents, Metalwork, Gems, Paper. Categories drive the market (5.4).

### 5.3 Fence price formula

`price = base_value * fence_mult[fence, category] * demand[category, district] * (1 - cut[fence]) * haggle`

| Symbol | Type | Range | Description |
|---|---|---|---|
| base_value | int | 20 to 3,000 | Item value |
| fence_mult | float | 0.6 to 1.4 | How much this fence likes the category |
| demand | float | 0.6 to 1.6 | Market demand in the fence's district |
| cut | float | 0.10 to 0.35 | The fence's fee. Higher cut for safer fences |
| haggle | float | 0.9 to 1.15 | From the Fixer's haggling skill: `0.9 + fixer_skill / 400` |
| price | int | about 8 to 6,000 | Coin per item |

Fences (examples, the player meets them through visitors):

| Fence | District | Specialises in (mult) | Cut | Risk |
|---|---|---|---|---|
| Old Maud | Sinks | Anything small, 1.0 | 0.30 | Low |
| Tobias Quill | Market Row | Paper and Textiles, 1.3 | 0.20 | Medium, talks too much |
| Madame Verrin | Canal Docks | Wine and Food, 1.4 | 0.15 | Medium, smugglers watch her |
| Brother Anselm | Plague Ward | Relics, 1.4 | 0.25 | Low, clergy tie |
| The Gilded Cousin | Gilded Quarter | Gems and Metalwork, 1.3 | 0.10 | High, Watch likes her |

**Demand dynamics** (per category and district, mean-reverting):

`demand_next = demand + 0.04 * (1.0 - demand) - 0.08 * units_sold_today + event_shift`

So selling floods the market (-8 percent per unit), and it recovers by 4 percent of the gap each day. The Hoard lets the player **wait for better prices**: this is the Hoard's purpose.

Output range: `demand` is clamped to 0.6 to 1.6. `price` cannot be negative because all factors are positive.

### 5.4 Selling decisions

At each fence visit, the player sees a list: item, price, and a one-line risk note. The player can sell, hold, or ask a fence to **take a bigger lot at a discount** (-15 percent, instant). Selling to a risky fence adds a Suspicion chance: `P_trace = fence_risk * 0.2` per item over the Goods tier.

### 5.5 Debts and interest

The player starts the campaign in **debt** to a faction (see section 10: a Counting House loan for the first dig, or the Gilt Hands' "protection"). Rival factions also offer loans when coin is short.

`debt_next = debt * (1 + r_daily)` where `r_daily = r_base[faction] + 0.002 * overdue_days`

| Faction | r_base (daily) | If unpaid after 10 days |
|---|---|---|
| Counting House | 0.010 | Seizes the Hoard's best item, Suspicion +10 |
| Gilt Hands | 0.020 | Sabotages a heist, spies rise |
| Smugglers' League | 0.015 | Cuts your canal fence access |
| Dockers' Union | 0.008 | Strike event, no hauls from the Docks for 5 days |

Interest is capped at 3 times the original principal per loan so a player cannot be buried by a runaway curve. Paying early gives a small reputation boost.

### 5.6 Upkeep

| Upkeep | Rate (starting knob) | Notes |
|---|---|---|
| Wages | 4 coin per person per day (Runner), 6 (Tinker, Lookout), 8 (Cutpurse), 10 (Fixer) | Late pay triggers Loyalty (4.2) |
| Food | 1 Supplies per person per day | Kitchen converts Supplies to meals |
| Lamp oil | Cistern burns 1 oil per tile of lit room per 2 days, plus 2 per hidden-door mechanism per use | Out of oil: rooms go dark, work slows, mechanisms freeze |
| Door bribes | Variable | Bribes at the door, section 9 |
| Repairs | Variable | After collapses, floods, raids |

### 5.7 Sink and faucet table

| Faucets (coin in) | Typical size | Sinks (coin out) | Typical size |
|---|---|---|---|
| Loot sold to fences | Main, 200 to 2,000 per job | Wages | 5 to 8 per person per day |
| Faction contracts | 100 to 800 | Building and upgrades | 100 to 1,500 |
| Informant resale of tips | Small | Research | 50 to 400 per node |
| Ransom of Watch prisoners | Small | Ransom and bribes | 100 to 500 |
| Event windfalls | Occasional | Debt interest and repayment | 1 percent per day |
| Selling loot-adjacent info | Small | Repairs and traps | 120 per collapse tile |
| Loans | Burst | Oil and Supplies | Small but constant |

**Target balance (first hour):** faucets about 1.4 times the sinks if the player runs a heist every 10 minutes, about 0.8 times if they do not. That makes idle play slowly lose money, so the guild is pulled toward heists, but not violently.

```mermaid
flowchart LR
    A[Heists] --> B[Loot in Hoard]
    B --> C[Fences]
    C --> D[Coin]
    D --> E[Wages]
    D --> F[Rooms and upgrades]
    D --> G[Research]
    D --> H[Debt payments]
    D --> I[Bribes and ransoms]
    J[Loans from factions] --> D
    H --> K[Faction interest]
    K --> D
    L[Oil and Supplies] --> M[Lamp Cistern and Kitchen]
    D --> L
```

---

## 6. Staff depth

**Why it is fun:** attachment. A thief with a name, a past, a skill tree and a rival is a character the player will grieve over. M3 already treats staff as plain data (id, name, role, skill), and everything here sits on top of that.

### 6.1 Five core roles

| Role | Maps to M3 role | Day job | Heist slot |
|---|---|---|---|
| Runner | Worker | Dig, build, haul, clean, carry messages | Hands |
| Tinker | Scientist | Research and craft | Key |
| Lookout | Guard | Security, door duty, raid defence | Eyes |
| Cutpurse | Operative | Heists and operations | Lead |
| Fixer | New (fifth, optional) | Visitor handling, vetting, haggling, interrogation | Face |

### 6.2 Skill and XP

Every staff member keeps the M3 **aptitude** (0.8 to 1.2, rolled at hire) as a multiplier. On top of that, each role has a **skill level** (0 to 100) that grows by doing jobs.

`skill_next = skill + xp_gain * aptitude * (1 + 0.1 * mentor_flag)`

XP gain is 0.5 per finished job unit (a dig, a research point block, a heist, a vetting). A mentor in the same room (someone with skill 20 higher and a good relationship) adds 10 percent. Skill caps at 100.

### 6.3 Skill trees and specialisations

Each role has **two specialisations**. The person picks one at skill 40 (a small event on the staff card) and unlocks 2 further perks at skill 60 and 80. Perks are small and visible.

| Role | Specialisation A | Specialisation B |
|---|---|---|
| Runner | Digger: dig speed +20 percent, hard rock penalty halved. Perks: shoring (collapse risk -20 percent), tunnel sense (spots flood risk) | Hauler: carries 2x loot, fatigue -15 percent. Perks: heist Hands bonus, evacuation speed |
| Tinker | Locksmith: Key slot +10, traps cheaper. Perks: trap upgrades, hidden-door speed | Alchemist: reagents, healing. Perks: injury recovery +30 percent, poison traps |
| Lookout | Sentry: warning time +10 s, spots plants. Perks: vetting help, raid damage +20 percent | Shadow: tails visitors (section 9). Perks: stealth heist Eyes +10, escape +10 |
| Cutpurse | Safecracker: stealth Lead +10. Perks: vault jobs, fewer wounds | Brawler: Force Lead +10. Perks: capture chance -15 percent, wound -10 percent |
| Fixer | Haggler: fence price +5 percent. Perks: debt interest -10 percent, bribes cheaper | Spymaster: vetting +15, interrogation +20 percent. Perks: double agents, mole hunt clues +1 |

### 6.4 Fatigue and morale

- **Fatigue** (0 to 100) is the old Rest need under a new name: it rises while working and falls while sleeping in the Bone Bunks. At 70 or above, work speed is x0.8. At 90, x0.5 and wounds are more likely on heists (`+10` percent). Bunks tier increases sleep recovery.
- **Morale** is **Loyalty** (section 4). We do not keep two bars: there is Fatigue (body) and Loyalty (heart). Food is a third, small need that feeds both.

### 6.5 Injuries

When wounded, roll severity:

| Severity | Chance | Recovery | Effect |
|---|---|---|---|
| Scratch | 55 percent | 1 day | None after recovery |
| Wound | 30 percent | 4 days (halved with healer) | Skill -10 while healing |
| Maiming | 12 percent | 10 days | Permanent -5 skill, or -10 if untreated |
| Crippling | 3 percent | Never | Cannot go on heists. Becomes a **Retiree-in-waiting** who can still do desk work (Fixer, Tinker) |

Treatment needs the Bone Bunks (rest) and, for a Wound or worse, a Tinker with Alchemist specialisation or a purchased healer visit (60 coin).

### 6.6 Retirement

A person retires if: age passes 55 (they start at 18 to 45), a crippling injury happens, or Loyalty stays above 80 for 30 days and they ask for a "quiet end". Retirement choices:

- **Keep as trainer.** No work, but nearby juniors gain +10 percent XP (mentor effect). They cost 2 coin a day.
- **Pension off.** Reputation with the Beggars +3, a one-time 100 coin cost.
- **Let go.** Free, Loyalty of friends -3.

### 6.7 Relationships and rivalries

Pairs of people develop a **bond** value from -10 to +10 through daily contact: sharing a room, sharing heists, sharing meals.

| Bond range | Name | Effect |
|---|---|---|
| +7 to +10 | Close friends | Crew score +2 each if together on a heist. Captured friend: -6 L (4.2) |
| +3 to +6 | Friends | Faster XP together |
| -3 to -6 | Rivals | Crew score -3 if together on a job. Chance of a brawl event |
| -7 to -10 | Enemies | Cannot be assigned together by default, may sabotage |

Sparks are generated by shared success (+1), shared failure (+/- depending on who is blamed), pay disparity (rival +1 per day), and traits (Hothead pairs, Gossip spreads rumours). Bonds are shown in the staff panel as small lines. You do not control them directly; you control who works together.

### 6.8 Names and backgrounds

Names come from a data list per district. Each person has **one background**, which gives a small starting modifier and a story line on their card. Eight examples:

| Background | Start L | Skill tilt | Flavour |
|---|---|---|---|
| Orphan runner | +10 | Runner +5 | Raised in the old guild's tunnels |
| Ex-watchman | -5 | Lookout +10 | Knows Watch habits, may be a plant |
| Failed apprentice | 0 | Tinker +5 | Never finished with the Alchemists' Cabal |
| Dockhand | 0 | Hauler +5 | Strong back, drinks |
| Cast-off servant | +5 | Fixer +5 | Knows rich households |
| Gambler's child | -5 | Cutpurse +5 | Quick hands, debts |
| Defrocked acolyte | +5 | Relics knowledge | Pious trait likely |
| Smuggler's cousin | 0 | Stealth +5 | Contacts with the League |

The first dozen staff get **hand-written** short bios. The rest are assembled from name + background + trait phrases, so the text is cheap to produce (and AI can generate drafts that you edit).

---

## 7. Base-building depth

**Why it is fun:** this is where the base-builder promise lives. The player is not only putting rooms down, but also solving a **secrecy puzzle**: where can people walk, what can they see, and what happens if someone gets in? Layout turns into a story ("the day the Watch ran into my pit corridor").

### 7.1 Hidden doors and the entrance network

Each **entrance** is a map cell on the edge of the catacombs that connects to the city: a cellar, a sewer, a crypt, a canal gate. It is the only place visitors enter. The player digs to it and "opens" it with a hidden door.

| Entrance property | Meaning |
|---|---|
| Type | Cellar, sewer, crypt, canal gate (later) |
| District | Which district it opens into (decides which Watch pressure applies) |
| Secrecy (0 to 100) | How hard it is to find. Starts at 70, falls with use |
| Status | Hidden, Known (to some individuals), Compromised (the Watch knows) |
| Traffic | Visits per week; each visit lowers Secrecy a little |
| Door quality | Tier 1 to 3 (plain, mechanism, double seal) |

**Secrecy change:** per visit `-1` for a blindfolded visitor, `-3` for an unblindfolded one, and `-8` for a fence who is later caught. Secrecy rises `+1` per day unused, and `+10` when the player pays for a new disguise at the door. Compromise happens when Secrecy hits 0, or the Watch finds it (3.4), or a turncoat informs.

**Compromised entrance:** the Watch can use it for raids and checkpoints. The player can:
- **Seal it** (hidden-door seal, 40 coin): closes it, no visitors.
- **Collapse it** (cheap, permanent, costs 2 days Runner work to clear later).
- **Trap it** (turn the corridor behind it into a trap, 3.5). The Watch walks into it again and again.
- **Decoy it**: leave it open to feed false information with a double agent.

**Network design:** the player wants **at least three entrances** in different districts, so sealing one does not stop fences. More entrances means more places visitors might be followed or found. This is a real trade-off.

### 7.2 Secret rooms and what visitors may see

Each room can be flagged **Secret** (default: Table, Bunks, Hoard, Crypt, Nook) or **Public** (a Fence Parlour, an optional extra corridor). A visitor who walks along a path sees every cell within 3 cells along the route, with walls blocking sight. If a **non-trusted** visitor sees a Secret room, they learn it (leak):

- A fence who learns the Hoard can raise Suspicion if caught (`+8`) and may rob you.
- A plant who sees the Table reports it (Suspicion +10, Table location is "known" for raids).
- A **blindfold** hides everything (cost: the visitor loses patience, section 9).

This is the brief's rule ("a visitor who sees secret rooms raises Heat") made specific. It means the **route** from entrance to a visitor's destination matters more than any single room.

### 7.3 Tunnel layout puzzles

The base map is not just a pile of rooms; it is a graph. Good layouts solve these small puzzles:

1. **Decoy corridors.** Dead-ends that look like a branch. Visitors who wander into them are caught by a Lookout, but a long decoy costs digging time.
2. **Chokepoints.** One-tile corridors cut raid force by `terrain_dmg` (3.5) and are the best places for traps and collapse supports.
3. **Loops.** A loop gives the Watch a second route and a retreat for your crew. Loops are bad for defence and good for flow; the player decides.
4. **Public/private split.** One branch for fences (with a Fence Parlour near the entrance), another for the guild's core. Visitors never need to cross the core.
5. **Water side.** Rooms near canal rock cost more to flood-proof.

### 7.4 Flooding and structural collapse

- **Flooding.** Cells within 2 tiles of a canal marker are **Wet**. A flood event (storm, canal surge, Watch sluice) fills a Wet region at 1 tile per 5 seconds. Rooms in flooded cells stop working. A **Pump** upgrade to the Lamp Cistern drains 1 tile per 10 seconds. A hidden-door seal also stops water. A flood can be used as a trap (sluice, 3.5).
- **Collapse.** Every dug cell has a **support** value. Wide open spans (more than 5 tiles without a pillar) are at risk. `collapse_risk_per_day = 0.5 percent * unsupported_span_tiles` and rises after earth tremors. A Runner with the Digger perk can place **shoring** (cost 10 coin per tile) to cancel it.
- Collapse destroys 1 to 3 tiles, damages a room, and may wound anyone inside. Collapse can be **triggered** by the player to cut a raid route (3.5), at cost 120 coin per tile.

### 7.5 Trap rooms

A trap is not a room, but a **fitting** attached to a corridor or door cell, built by a Tinker (Locksmith) and reset by a Runner.

| Trap | Effect on force | Cost | Reset |
|---|---|---|---|
| Tripwire and bell | 8, adds +20 s warning | 15 coin | Instant |
| Pit | 14 | 40 coin | 1 day |
| Dart wall | 10 | 60 coin | Needs reagents |
| Flood sluice | 20, also blocks the route for 30 s | 120 coin | 3 days |
| Poison fog (needs Alchemy tier) | 18, plus wounds | 150 coin | 2 days |

**Friendly fire rule:** traps on a public route can hurt your own people. A Lookout on duty marks the trap's "safe window" and prevents it with a 70 percent chance. A misfire on a visitor gives Suspicion.

### 7.6 Room adjacency bonuses

Rooms touching (edge-adjacent) give bonuses. This rewards clever layout and is trivial to compute: for each pair of adjacent rooms, look up a small table.

| Room A | Room B | Bonus |
|---|---|---|
| Bone Bunks | Cellar Kitchen | Fatigue recovery +10 percent (quiet meals) |
| Cellar Kitchen | Lamp Cistern | Kitchen uses 20 percent less oil |
| Lamp Cistern | Cartographer's Crypt | Research +10 percent (light to read by) |
| Fence's Hoard | Watchers' Nook | Theft by plants and fences -50 percent |
| Watchers' Nook | Hidden entrance corridor | Warning time +10 s |
| Guildmaster's Table | Long Table | Heist planning gives +2 to C_total |
| Long Table | Bone Bunks | Crew leave and return 20 percent faster |
| Cartographer's Crypt | Fence's Hoard | Appraisals: fence prices +3 percent |

Rule: bonuses do not stack from the same pair, and a room touching **more than 3** others gets a "cramped" penalty (-5 percent) so the player is not forced to build one giant ball.

### 7.7 Room upgrade tiers

Eight rooms, three tiers each. Tier 1 is the base room, tier 2 needs a research node and coin, tier 3 needs another node and a specific neighbour. Costs are per room, not per tile, so upgrades are decisions, not chores.

| Room | Tier 1 | Tier 2 | Tier 3 |
|---|---|---|---|
| Guildmaster's Table | Plan table, 2 heists at once | Map wall: scouting +1 Scout Point per day, informants shown | War room: 3 heists at once, one free "recall" per week |
| Bone Bunks | 6 sleepers, basic recovery | 12 sleepers, recovery +20 percent | 20 sleepers, private nooks (bond growth +, recovery +40 percent) |
| Cellar Kitchen | Feeds 8, uses Supplies | Feeds 16, stew buffs Loyalty +0.5 per day | Feeds 28, a "feast night" event for Loyalty +10 |
| Lamp Cistern | Holds 200 oil, runs lamps | Holds 500, pump drains flooding | Holds 1,000, hidden-door mechanisms free to run |
| Fence's Hoard | Holds 40 loot weight | Holds 120, a vault door (theft -50 percent) | Holds 300, an appraisal cage (fence price +5 percent, Treasure tier safe) |
| Cartographer's Crypt | 2 researchers, base speed | 4 researchers, speed +25 percent | 6 researchers, speed +50 percent, a second research slot |
| Watchers' Nook | 2 lookouts, peepholes show the entrance | 4 lookouts, spots plants (+15 vetting) | 6 lookouts, "murder holes" (raid damage +20 percent), warning time +40 s |
| The Long Table | Plans 1 heist, shows odds | Plans 2, shows Suspicion forecast | Plans 3, shows the best-fit crew suggestion |

---

## 8. Research tree

**Why it is fun:** research gives the player long-term goals and a vocabulary of "what can I become?" It also gives Tinkers a purpose between heists. It matches the design bible's size (18 projects in 3 branches) and the data-file approach.

Three branches, six nodes each, researched at the Cartographer's Crypt by Tinkers. Costs are in Research Points (RP); 10 RP is about a day for one Tinker at skill 50.

### 8.1 Arcane Lore (the strange and the old: omens, sealed doors, the Saint's secrets)

| # | Node | Cost (RP) | Unlock |
|---|---|---|---|
| 1 | Reading the Bones | 30 | Informants reveal a hint on each heist target |
| 2 | Warding Chalk | 50 | Hidden-door tier 2 (mechanism) |
| 3 | Echo Listening | 80 | Watchers' Nook tier 2 |
| 4 | The Saint's Passages | 120 | Dig straight to the old Saint Merrow tunnels (new entrance type: crypt) |
| 5 | Veil of the Dead | 160 | Hidden-door tier 3, entrance Secrecy +20 |
| 6 | The Drowned Key | 220 | Unlocks the Ledger Vault clue chain (section 14) |

### 8.2 Alchemy (potions, reagents, fire, water)

| # | Node | Cost (RP) | Unlock |
|---|---|---|---|
| 1 | Lamp Oil Blends | 30 | Cistern: oil use -20 percent |
| 2 | Salves and Poultices | 50 | Injury recovery +30 percent, healer on staff |
| 3 | Smoke and Stink | 80 | Escape roll +10, poison fog trap (needs node 4) |
| 4 | Sleeping Draught | 120 | Guards at heists are less alert: Stealth D -5. Poison fog trap |
| 5 | Pump and Siphon | 160 | Cistern tier 2 pump, flooding trap tier |
| 6 | The Philosopher's Fire | 220 | Cistern tier 3, "burn the evidence" (a one-use, wipes a district Suspicion by 25, costs a safehouse) |

### 8.3 Craft (tools, locks, forgery, tunnels)

| # | Node | Cost (RP) | Unlock |
|---|---|---|---|
| 1 | Better Picks | 30 | Gear: lockpicks (+5 C_total) |
| 2 | Shoring Frames | 50 | Collapse risk -30 percent, Runner Digger perk early |
| 3 | Forged Papers | 80 | Con approach Face +10, fence trust |
| 4 | Trap Engineering | 120 | Pit and dart wall traps, trap reset free |
| 5 | Master Locks | 160 | Hoard tier 2 vault door, heist vault targets |
| 6 | The Seal Forge | 220 | Forged Counting House seals (needed for the Ledger heist) |

Rules: one project at a time per Crypt tier-slot, queueable. Nodes inside a branch are linear (1 then 2 then 3...), but branches **cross-link at nodes 4 to 6**: for example, Veil of the Dead needs Warding Chalk and Master Locks. Costs and unlock lines are data, not code.

---

## 9. Visitor systems

**Why it is fun:** the door is where the guild's secret is tested. Each knock is a small decision with a face on it: the fence you need, the recruit you want, the spy you suspect. The design is a "papers please" micro-moment with a hidden-information twist.

### 9.1 Scheduling

Visitors do not appear at random; they have **appointments** and **walk-ins**.

- **Door Book** (a UI panel): a calendar showing the next 3 days of **appointments** (fences who said they'd come, a recruit who was invited, a contract delivery) and rumours of walk-ins.
- **Arrival rate** per day:

`visitors_per_day = base + 0.04 * G + 0.5 * entrances_open + faction_bonus - 0.03 * checkpoint_penalty`

| Symbol | Type | Range | Description |
|---|---|---|---|
| base | float | 0.5 | Baseline arrivals per day |
| G | float | 0 to 100 | Global Suspicion (word has spread) |
| entrances_open | int | 1 to 6 | Hidden entrances in use |
| faction_bonus | float | 0 to 1.5 | Reputation-based extra visits |
| checkpoint_penalty | float | 0 to 30 | Rung 2 or above reduces visits |
| visitors_per_day | float | 0.5 to about 7 | Mean daily arrivals; draw from Poisson |

Fences are 50 percent of arrivals, recruits 20, informants 15, rival spies 10 (rising with Gilt Hands hostility), faction envoys 5.

### 9.2 Vetting at the door

When a visitor knocks, the Lookout at the door **sees** their visible tells. The Fixer, if present, offers an interview. The panel shows: name, claim ("fence for the Sinks"), a suspicion meter (fills with checks), and the choices.

| Step | Cost | What it reveals |
|---|---|---|
| Look through the peephole | Free | Visible mark, mood, an obvious Watch gait |
| Ask a question | 1 hour, Fixer | A lie or a truth |
| Ask for a token | Free | A fence must show a faction token: fake ones are detected at 50 percent |
| Search | Insulting, -rep with that visitor | Weapons, tools |

### 9.3 Player options

| Option | Effect | Cost | Risk |
|---|---|---|---|
| Admit | Visitor walks the real route to their destination. Sees what they see (7.2). | None | Leaks, Secrecy loss |
| Blindfold | Visitor learns nothing of the layout. Walks via the shortest route. | The visitor's patience falls 20 percent. Fences may refuse (30 percent) | Spies are not stopped, only blinded |
| Bribe | Pay the visitor to forget, or pay a rival envoy to vouch | 30 to 300 coin | The visitor can come back for more |
| Turn away | Door stays closed | Lose the deal. Recruits may go to the Gilt Hands | Insulted fences hold a grudge for 5 days |
| Follow | A **Shadow**-specialised Lookout tails the visitor home | Lookout away for a day | Finds who the spy reports to. A Watch plant gives you the Watch's agenda |

**Hidden information:** the visitor's true type is hidden. Good play reads small clues (a boot sheen too clean for a fence, a recruit who asks about the Table). A failed read means a fence is robbed, a spy gets in, or a good recruit is turned away. This is the "game inside the game" of the door.

### 9.4 Special visitors

- **Informants:** sell news. Price scales with usefulness: `price = 20 + 0.5 * tip_value`. Some are double sellers (sell to the Watch too), which you learn only after a leak.
- **Faction envoys:** appear at reputation thresholds. Offer contracts (section 10).
- **Gilt Hands spies:** if they leave unseen, a heist is sabotaged within 3 days (difficulty +15) unless a Double Agent muddies it.
- **Watch inspectors:** only appear at rung 3 or above. Admit one and the Watch learns the entrance (a bad choice), turn them away and Suspicion rises 3.

---

## 10. Faction relations

**Why it is fun:** eight factions make a web of favours. Every heist target belongs to somebody, every fence works for somebody. It gives the player reasons to choose targets beyond coin, and gives "betrayal" a flavour: the faction you helped is the one who shops you.

### 10.1 The eight factions

| Faction | Who they are | What they want | What they give |
|---|---|---|---|
| Counting House | Merchant princes, owners of the Ledger | Their debts paid, their vaults intact | Loans, jobs against rivals, final target |
| City Watch | Enforcers | A quiet city | Bribable officers, tip-offs (if corrupt) |
| Gilt Hands | Rival crew | Your catacombs | Truces, spies, sabotage |
| Beggars' Brotherhood | The poor, the eyes of the city | Dignity, food, revenge on the rich | Scouting bonus, free informants, safe doors |
| Smugglers' League | Canal runners | Open water, no customs | Canal gates, fence access, cheap oil |
| Dockers' Union | Port labour | Wages, strikes | Free haulers, strike protection |
| Order of Saint Merrow | Clergy of the drowned chapel | Their relics, their dead respected | Crypt access, healers, forged blessings |
| Alchemists' Cabal | Reagent guild | Formulae, trade secrets | Reagents, healers, poison supplies |

### 10.2 Reputation

Each faction has **Reputation** from -100 to +100.

| Range | Name | Effect |
|---|---|---|
| -100 to -60 | Hostile | Attacks heists, bounty on crew |
| -59 to -20 | Wary | No contracts, price penalties |
| -19 to +19 | Neutral | Business as usual |
| +20 to +59 | Friendly | Contracts, discounts |
| +60 to +100 | Allied | Perks, safe passage, joint heists |

Reputation changes by:
- Heist targets owned by a faction: `-4 * S/10` (clean jobs are forgiven, messy jobs are not).
- Contracts completed: +5 to +15.
- Favours (below): +/-.
- Betrayals: -30 or more.
- Decay toward 0 at 0.5 per day, so friendships need upkeep.

**Zero-sum pairs** create dilemmas: Smugglers' League and Counting House are enemies (+rep with one gives -0.3 times with the other). Gilt Hands and the Beggars are rivals. Watch and the Smugglers' League are enemies.

### 10.3 Contracts

Contracts are offers from a faction (via an envoy visit). Each has a target, a deadline (3 to 10 days), a coin reward, a rep reward, and a rep penalty if failed.

| Example contract | Faction | Reward | Penalty |
|---|---|---|---|
| Steal a rival's ledger | Counting House | 400 coin, rep +10 | Rep -8 |
| Smuggle three crates | Smugglers' League | 250 coin, canal fence discount | Rep -5 |
| Deliver a relic unharmed | Order of Saint Merrow | Healer for a month | Rep -10 |
| Strike support: haul with no loot | Dockers' Union | Free haulers 5 days | Rep -6 |
| Burn a Gilt Hands den | Beggars | Safe doors | Rep -5 |

### 10.4 Favours

A **favour** is a pocket of goodwill. The player can **call in** or **owe** one. Each favour is a token on the faction card. Calling one in: get a bribe discount, a safe house for a day, a free informant tip. Owing one means the faction can call it in on the player: a "small job" appears with a short deadline and a non-optional feel (decline for -10 rep).

### 10.5 Betrayals

Betrayals can come from the player or from the faction:

- **Player betrays:** sells a faction's secret, robs a friend, leaks a contract. Rep -30 with them, -5 with their allies, and a possible vendetta event.
- **Faction betrays:** at rep below -20, or when the player owes a long-overdue debt, the faction may sell the player out to the Watch (a "betrayal event": Suspicion +15 and a raid warning shortened).
- **Warning signs:** a faction shopping the player is always preceded by two earlier events (a rude envoy, a rate hike), so a clever player can patch things up. Surprise betrayals are unfair, and we avoid them.

---

## 11. Districts and operation targets

**Why it is fun:** the districts are the "world map" without the cost of a map. Each is a **list of operation targets** with its own Watch habits, fences and loot, so the player feels the city grow without us building a map. They also match the design bible's six regions (A12).

| # | District | Unlock | Flavour | Typical targets | Watch habit | Fence |
|---|---|---|---|---|---|---|
| 1 | The Sinks | Start | Slums above the catacombs | Stalls, fishmongers, tavern till | Lazy beat walkers | Old Maud |
| 2 | Canal Docks | 3 successful heists plus an entrance in the Sinks | Barges and warehouses | Silk barge, wine cellar, payroll run | Patrols tied to tide times | Madame Verrin |
| 3 | Market Row | Docks Suspicion under 40 and any Craft node 2 | Bazaar, paper and textiles | Merchant strongboxes, clerk bribes | Checkpoints at gates | Tobias Quill |
| 4 | Old Plague Ward | Arcane Lore node 4 (the Saint's Passages) | Quarantined streets, ruins, relics | Relics, reagent vaults, abandoned mansions | Few Watch, but sickness events | Brother Anselm |
| 5 | Gilded Quarter | Reputation 20 with the Counting House or 40 with the Beggars | Nobles, galas, guards | Gala jewels, payroll coach | Heavy patrols, informant-rich | The Gilded Cousin |
| 6 | The Counting House | Finish all other districts plus Craft node 6 | The vaults, the Ledger | The Ledger chain (section 14) | Everything | None |

Each district has its own Suspicion meter (section 3), its own list of 3 to 5 current targets (refreshing every 3 days), and its own random events (section 12). Unlock order is a recommendation: skipping is allowed if the player meets the condition.

---

## 12. Random events

**Why it is fun:** events make the base feel alive and give the player small stories that sometimes fork. They are cheap to build (a data table plus a text card) and expand the game's personality with no new systems. Each appears as a short card with two or three choices. Frequency: about one per 6 to 10 game minutes, never during a raid, and always with a **pause** option.

| # | Event | Trigger | Choices and effects |
|---|---|---|---|
| 1 | The Tide Rises | Storm or canal surge | Pump now (lose 30 oil, no damage) / Brace (30 percent chance flooding the lowest rooms) / Open a sluice (flood a trap corridor, free) |
| 2 | Drunken Thief | A Gambler or Dockhand has low Fatigue | Cover for them (Loyalty +3, Suspicion +2) / Dock their pay (Loyalty -3) / Fire them |
| 3 | The Tithe Collector | Debt overdue | Pay (reduce debt) / Stall (rep -3 with creditor, interest +) / Hide the Hoard (Hoard seized if found) |
| 4 | A Lost Child | A district child wanders through an entrance | Escort home (Beggars rep +8, Secrecy -5) / Keep them quiet (Idealists L -4) / Blindfold and release |
| 5 | Rats in the Stores | Supplies high and kitchen low tier | Poison them (cost 20 coin, Alchemy needed) / Cats (cost 10 and gain a mascot, Loyalty +1) / Ignore (lose 25 percent Supplies) |
| 6 | Cave-In Warning | A span at risk | Shore it (cost) / Evacuate the room / Gamble it holds (collapse chance 40 percent) |
| 7 | Rumours at the Tavern | A Gossip is in the guild | Silence the gossip (L -3) / Plant a counter rumour (cost 40, Suspicion -3) / Ignore (Suspicion +4) |
| 8 | A Debt Called | A faction favour is owed | Pay it (a short job) / Refuse (rep -10) / Counter-offer (coin) |
| 9 | Watch Captain's Offer | Suspicion above 40 | Take the bribe deal (Suspicion -10, rep with Watch rises, a future "owe" favour) / Refuse / Report him to the Counting House (Counting House rep +8, risky) |
| 10 | A Plague Scare | Plague Ward unlocked | Quarantine the Bunks (work slows 3 days) / Buy salves (Alchemy helps) / Carry on (30 percent chance a sick spell) |
| 11 | Brawl Below | Two rivals share a room | Break it up with a Fixer (Loyalty +, bond rises) / Let them fight (one gets hurt, bond falls) / Move one away |
| 12 | The Unmarked Cart | A fence offers an unseen load | Buy cheap loot (coin out, loot weight in, Suspicion +2 if sold) / Decline / Check it (might be Watch bait) |
| 13 | A Forgotten Vault | Digging breaks into old rooms | Explore (reward loot, 20 percent chance of a trap) / Seal it / Sell the location to a faction |
| 14 | Midnight Visitor | A stranger at the door at night | Admit (random good or bad) / Send a message to wait / Turn away |
| 15 | The Saint's Day | A festival day in the city | Lie low (Suspicion decay x2, no heists) / Run a festival heist (D -10, noise +5) / Throw a feast (coin out, Loyalty +5 all) |

Rules: events that need a trait or a state only appear if it matches. No event is a sure loss: every card has at least one choice that costs coin or time instead of chance. This keeps events as decisions, not dice.

---

## 13. Difficulty and complexity ramp

**Why it matters:** the biggest design risk in this document is overload. A first-time player facing 15 systems at once will quit. The solution is to **introduce one system at a time**, each when the previous one feels comfortable.

### 13.1 Complexity-introduction schedule

Times are game minutes of play in a first session. Systems may be skipped by a hand-made "Directive" chain that introduces them one at a time.

| Minute or milestone | System appears | Teach with |
|---|---|---|
| 0 | Dig, rooms (Table, Bunks), Runners | The first-minute Directive |
| 5 | Cellar Kitchen, Supplies, hunger | A hungry-Runner icon |
| 8 | Wages and coin | First payday popup |
| 10 | Lamp Cistern and oil | A "lamps flicker" warning |
| 12 | First entrance, first fence visitor | Door Book, admit or blindfold |
| 15 | First heist (Sinks, market stall) | A scripted easy target. Plan screen is simple (one approach) |
| 20 | Suspicion (global only) | Thermometer appears after the first heist |
| 25 | Loyalty icons, traits shown | Only when someone is under 40 |
| 30 | Recruits and vetting (glance only) | First recruit |
| 35 | Fixer role and interviews | Unlocked by a Directive |
| 40 | Research (Arcane Lore first) | The Crypt |
| 45 | The first big-score heist (silk barge) and approach choice | A real decision |
| 50 | Per-district Suspicion, ladder rung 1 and 2 | The thermometer splits |
| 60 | Watch search party, first raid defence (a small raid) | Tutorial raid with a safe margin |
| Session 2 | Debts, factions, fence demand | Faction card |
| Session 3 | Mole hunt, double agents | First leak |
| Session 4 and on | Flooding, collapse, tiers, endgame | As tier ups arrive |

**Rule of thumb:** never add more than **one new system per 10 minutes** in the first hour, and **always** give a safe margin on the first instance (a raid that cannot lose, a leak that is easy to find).

### 13.2 Minimum viable Undercroft versus full

Mapping onto the existing milestones (M2 to M9). Honest warning: M2 to M9 were sized for the bible's smaller game. The minimum viable Undercroft fits; the rest is a list of later expansions.

| Milestone | Existing goal (roadmap) | Minimum viable Undercroft adds | Full Undercroft adds (post-M9 or cut) |
|---|---|---|---|
| M2 | Dig and rooms | Reskin to 8 Undercroft rooms (names, costs). Entrance cell type is placed but inert | Adjacency bonuses, tier fields in data |
| M3 | Staff and jobs | Names, backgrounds as text, 5 role slots in data (4 live) | Traits, bonds |
| M4 | Funds, Power, needs | Coin, Supplies, Lamp oil (Power renamed), wages, Loyalty replaces Morale, simple Loyalty daily rule | Debts, interest, hoard weight |
| M5 | Research tree | Three branches, 18 nodes (section 8), tier 2 rooms | Tier 3 rooms |
| M6 | Visitors, Heat, security | Entrances, Door Book, admit and turn away and blindfold, Suspicion (global plus rung ladder), Lookouts, one traps type, raid resolution (3.5, simple) | Per-district Suspicion, bribe and follow, double agents, plants, mole hunt |
| M7 | World operations | Heists with 5 slots, 3 approaches, 10 targets, fences with price formula, 3 districts | Districts 4 to 6, faction contracts, favours, betrayals |
| M8 | Save and load | Every new system stores plain data (rule already in the bible) | Save migration for new data |
| M9 | Polish | Events (6 of the 15), tutorial Directives from 13.1, Crown Ledger heist as a 3-stage version | Remaining events, endless mode, full 5-stage Ledger |

**Recommendation:** treat M2 to M9 as building the minimum viable Undercroft, then decide with a playtest whether to extend. The kill condition in the brief (is digging fun by M3?) stays as is.

### 13.3 Player-facing UI each system needs

The bible gives a top bar, bottom bar and right panel. Here is what each system adds.

| System | UI element | Where |
|---|---|---|
| Coin, Supplies, Oil | Three counters | Top bar (replace Funds, Supplies, Power) |
| Suspicion | A thermometer with rung ticks, tooltip per district | Top bar (replaces Heat) |
| Loyalty | Small warning icon only when low | Over the person, staff panel |
| Door Book | Calendar and visitor queue | New panel from the bottom bar |
| Visitor at the door | Dialog with the five options and a suspicion meter | Pop-up panel (pauses) |
| Heist planner | Target list, five slots, approach toggle, odds readout | Long Table panel |
| Heist report | Short text card | Pop-up |
| Fence list | Prices, demand arrows | Panel from the Hoard |
| Research | Three-column tree | Panel (bottom bar) |
| Factions | Eight cards with rep bars, favours, contracts | Panel |
| Events | Event card with choices | Pop-up |
| Raid | A strip showing the route and force, plus action buttons | Overlay, bottom of screen |
| Overlays | Secrecy (what visitors can see), flood risk, support | Overlay menu (existing) |

**UI budget:** the panel count would grow from about 5 to about 12. Mitigation: group into four tabs (Base, People, City, Research) so the bottom bar never has more than 6 buttons.

---

## 14. Win, lose and endgame

**Why it is fun:** the final act pays off every system. The player uses research, loyalty, factions and layout in one grand plan. It is a set piece made from the same pieces the player already knows, not a new minigame.

### 14.1 Lose conditions

1. **A Watch raid reaches the Guildmaster's Table with force above 0.** The guild falls.
2. **Broke too long.** Coin below zero for 3 days: the crew walks out (staff leave at a rate of 25 percent per day). Debt seizure (5.5) comes first as a warning.
3. (Soft lose, optional) **Loyalty collapse:** over half the crew at Loyalty under 15 at once. Treated as a mutiny: lose.

### 14.2 The Crown Ledger heist (multi-stage)

Unlocked by: all districts visited, Craft node 6 (The Seal Forge), Arcane Lore node 6 (The Drowned Key), the Vault Rehearsal Hall (a special tier-3 build on the Long Table), and at least Neutral rep with the Counting House (or a plan that does not need it).

Five stages. Each is a separate heist-like resolution with its own crew and approach, and each stage's result sets modifiers for the next. Failure in any stage does not end the campaign; it costs time and sets the plan back.

```mermaid
flowchart LR
    A[Stage 1 Case the House] --> B[Stage 2 Forge the seals]
    B --> C[Stage 3 Dig to the vault]
    C --> D[Stage 4 Night of the heist]
    D --> E[Stage 5 Getaway]
    E --> F[The Ledger is yours]
```

| Stage | What happens | Key roles | Success effect |
|---|---|---|---|
| 1 Case the House | Scout points over 5 days, with a Double Agent inside if you have one | Eyes, Face | D -15 for stage 4 |
| 2 Forge the seals | A Tinker project plus a faction favour | Key, Fixer | Con approach available |
| 3 Dig to the vault | A tunnel is dug on the base map toward the Counting House (a build puzzle) | Runner, Digger | Stage 4 gets an entrance that avoids the main doors |
| 4 Night of the heist | The main roll. Crew of five picked from your best, each rehearsed in the Vault Rehearsal Hall (each rehearsal adds +3 C_total, max +15) | All five | Ledger obtained |
| 5 Getaway | The escape roll, with a Watch force sweep (like a mini raid at the exit) | Eyes, Lead | Ledger leaves the city |

**Win:** the Ledger is carried back to the Undercroft and the guild reads out its first entry. A text-and-portrait epilogue shows the consequences, no cutscene.

### 14.3 Endless mode

After the win (or chosen from the start), the guild stays alive against growing pressure:

- Each game year, `raid_count` increases by 1 on its own, so `F0` rises (3.5).
- Suspicion decay halves each year.
- New targets keep spawning at higher D0 and V0 (x1.15 per year).
- The factions escalate: debts offered are larger, betrayals more likely.
- A score is kept: coin earned, years survived, heists, crew lost.

Endless mode needs no new systems, only scaling numbers, which is why it is cheap and a good second goal.

---

## 15. Knock-on effects on the merged design

I have **not edited** any file. This is the list of changes if you adopt this expansion. Decisions for you are marked "Decision".

### 15.1 Design bible (`design/design-bible.md`)

| Section | Change |
|---|---|
| 1 Vision | Change the fantasy from a cover-front secret organisation to a thieves' guild in catacombs. Pitch text changes. |
| 2 Loop | Replace with the four-loop stack of section 1 above. |
| 3 Construction | Add hidden entrances (cell type), Wet and support values on cells, collapse and flood. Soft rock and hard rock stay. |
| 4 Rooms | 10 rooms become 8 Undercroft rooms plus entrance doors. The Cover Front lobby is removed and replaced by entrances. Training Room and Security Office roles are merged into Nook and Long Table. Three-tier upgrades are new. |
| 5 Employees | Four roles stay (renamed), add the Fixer, traits, bonds, backgrounds, injuries, retirement. Morale becomes Loyalty. |
| 6 Resources | Funds becomes Coin, Power becomes Lamp oil, add Loot, Debt, Reputation. Heat becomes Suspicion (global plus per district). |
| 7 Research | Branches renamed: Engineering, Science, Covert become Craft, Alchemy, Arcane Lore. Still 18 nodes. Fits. |
| 8 Visitors and security | Inspector, Journalist, Infiltrator, Raid Team become Fence, Recruit, Informant, Rival spy, Raid. "Sees" rule now routes through entrance paths. Guards fight automatically becomes numeric raid resolution. |
| 9 World operations | Operations become heists with 5 slots and 3 approaches. Six regions become six districts (a good match). |
| 10 Progression | Three facility tiers become room tiers 1 to 3. The Grand Project becomes the Ledger heist. Lose condition: "funds below zero for 3 days" stays. |
| 11 UI | Top bar changes (Coin, Supplies, Oil, Intel, Suspicion). Bottom bar gains Door Book, Factions. Theme palette changes (slate, soot, brick, verdigris, candle gold) vs. the bible's charcoal, navy, teal, amber. |
| 12 Save | Save list grows: loot, debts, reputation, bonds, entrances, traps, heists in flight. Every field must be plain data. |
| 13 Scope | Out-of-scope list unchanged. Add: "no tactical raid control" explicitly. |
| Assumptions | A11 and A12 and A13 change. A14 (4 to 6 hours to win) needs recheck: the full Undercroft is probably 8 to 12 hours. |

### 15.2 Roadmap (`production/roadmap.md`)

- **M4** ("Funds, Power, needs") is renamed "Coin, oil, wages, Loyalty". Power shutdown order becomes oil running out darkening rooms from lowest priority up.
- **M5** research data file is unchanged in size; only names change.
- **M6** is now **the largest milestone**: entrances, Door Book, Suspicion ladder, raid resolution. Consider splitting M6 into M6a (visitors and entrances) and M6b (Suspicion and raids). Decision.
- **M7** is also large: heists, fences, price formula, districts. Consider M7a (heists) and M7b (economy and factions).
- Everything in the "Full" column of 13.2 sits after M9. Add an M10 and M11 or mark them as optional.
- The risk list gains: "scope growth is now the top risk; overload for the first-time player".

### 15.3 M2 (dig and rooms)

- Room list data changes from the bible's list to the 8 Undercroft rooms. Names, costs and minimum sizes are data, so no code change.
- Add an inert **entrance** tile kind (or room-like marker). It must be placeable at the map edge, validated as connected, and have no rules yet.
- Validation: "connected to the rest of the base by floor" now means connected to the Table, not the Command Center. Rename only.
- Add optional **Secret** flag on rooms (data only).
- Cell data: leave room for `wet` and `support` fields without using them yet.
- Refund of 50 percent stays.

### 15.4 M3 (staff and jobs)

- Staff record gains optional fields: `loyalty`, `trait`, `background`, `fatigue`, `skill_by_role`. M3 sets defaults, does not use them. Good because it is plain data.
- Roles: Worker, Scientist, Guard, Operative become Runner, Tinker, Lookout, Cutpurse (display names only). Add Fixer as a declared role, flag off.
- Candidate system: 3 candidates at a time stays. In M6 the candidates become **recruit visitors** with hidden `is_plant`. The `skill` 0.8 to 1.2 stays as **aptitude**.
- Hire fee 100 Funds is renamed Coin. The roster cap of 30 is fine for the first game; the full design wants about 25 to 40.
- Priorities (High, Normal, Low, Off) stay and extend to new job types: haul loot, shore, vet visitor, reset trap.
- **Decision:** M3 job selection is global per job type. Heist crew assignment is the **one place** the player picks specific people. This is not "direct unit control" (people still act on their own), but it is a rule to confirm with you.

### 15.5 Open decisions for Louis

1. Do you accept that the full design is bigger than M9, and treat 13.2 as the plan?
2. Is "player chooses heist crew by name" acceptable under the "no direct unit control" rule? (Recommended: yes, it is planning, not control.)
3. Should losing a raid at the Table always end the game, or should a Tier 3 Table allow a costly "flight" instead? (Recommended: keep the brief's hard loss for now.)
4. Do you want per-district Suspicion at all in the first version? (It is the single biggest data addition; global-only is a cheaper start.)
5. Should the palette follow the Undercroft plate (slate, verdigris, candle gold) or keep the bible's charcoal, navy, teal, amber?
