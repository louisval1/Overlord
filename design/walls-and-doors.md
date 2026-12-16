# Walls and doors (canonical design)

> **Current design lives in [the GDD](GDD.md).** If this file disagrees with the GDD, the GDD wins. This file keeps the detail and the history.

Status: DRAFT for Louis. Owner: game designer. This page is the single source of truth for every wall, door, door state, door control and breach rule. The M4.5 spec (`design/m45-intruders-and-command.md` section 5a) is now a short summary that points here; the art request is `design/asset-requests/AR-048-wall-and-door-tier-variants.md` (AR-046 and AR-047 are superseded). Every number is a starting value that lives in `assets/data/defences.json`, never in code. Time: 10 ticks per second. Sizes are relative effort (XS, S, M, L), never days.

Sources read: the M4.5 spec, `live-defence-pass.md` and `dungeon-builder-pass.md` (doors, traps, layout), `design/m4-economy-and-needs.md` (Coin, Supplies, Loyalty), AR-025, AR-030, AR-046 to AR-048, and the code (`NavGrid`, `Walkability`, `MapData`, `StaffController`).

## 0. The idea in plain words

You decide where walls and doors go, and how each door behaves. A wall or door has a **tier** (how strong, how pricey) and, for doors, a **mode** (how your own crew and intruders get through it). A burglar does not just walk through: it weighs picking the lock, smashing, ramming, bribing, slipping in behind your crew, or going round, and takes the cheapest way it can manage. So your layout and your door settings together decide how long a thief needs, how loud it is, and whether a Lookout hears it in time.

**Pillar tie:** this serves the "layout does most of the work" rule (spec section 4, `live-defence-pass.md` 1.3). MDA target aesthetics: Challenge and Expression (build your own defence), with Discovery when a first-time player sees a burglar pick a quiet lock. Self-Determination: Autonomy (per-door choices that all have a use) and Competence (a door's cost, HP and noise are visible, so a break-in is understandable after the fact).

## 1. The catalogue: what exists, and what ships in M4.5

Legend: **V1** = ships in M4.5. **Later** = designed here, data row reserved, nothing builds it. **Cut** = not planned.

### 1.1 Doors (sit on a cell edge)

| Variant | Span | Material and look | Status | Why |
|---|---|---|---|---|
| Normal door | 1 m, 1 edge | Rough timber, rope | V1 | The cheap default and speed bump |
| Secure door | 1 m | Soot-iron bands, brick-red studs | V1 | A time tax with a good lock |
| Vault door | 1 m | Verdigris riveted iron slab | V1 | Cannot be picked; bait and prize |
| Double door | 2 m, 2 edges, 2 leaves | Two timber leaves, iron cross-bar | V1 | Two-lane traffic for busy corridors |
| Hidden door | 1 m | Looks like wall until Found | V1 | Secret loops; the Watch searches for them |
| Merrow Door (entrance) | 2 m arch | Fixed, from AR-030 | V1 (exists) | Not player-built, no tiers, never breached |
| Cell door | furniture | `cell_door` in `furniture.json` | V1 (separate) | Part of Holding Cells, not a barrier |
| Wide gate | 3 m | Open double-width gateway, no leaves | Later | Needs bigger rooms and carts (M7) |
| Portcullis | 1 m | Iron grille, lets sight and sound through, raised by lever | Later | Needs ranged defenders and a lever job |
| Grate or arrow-slit panel | 1 m | Wall piece with a see-through slot | Later | Needs ranged attacks to matter |
| Trapdoor or hatch | 1 cell (floor) | Between levels | Later | Needs stacked levels (the `level` field is reserved) |
| Revolving or secret-lever door | 1 m | Triggered by a lever | Cut | A hidden door already covers the fantasy |

### 1.2 Walls (sit on a cell edge)

| Variant | Material | Status |
|---|---|---|
| `rough_rock` | Natural undug rock (AR-026) | V1, free, never placed |
| `timber_partition` | Planks and rope | V1 |
| `brick_wall` | Mortared brick | V1 |
| `reinforced_stone` | Dressed stone, iron ties | V1 |
| `vault_wall` | Thick plated stone | V1 (first on the cut list; art ready regardless) |
| Windowed wall (grate or slit) | see 1.1 | Later |
| Wall with moat or flood channel | n/a | Cut (flooding is M6+) |

Material equals tier: nothing else changes the look. There is one wall mesh per tier plus a **post** that covers any corner, T or end, and a **rubble** piece.

### 1.3 States

| State | Applies to | Visual | Status |
|---|---|---|---|
| Foundation (unbuilt ghost) | all | One shared low slab-and-stubs model, tinted | V1 |
| Closed | doors | Tier mesh | V1 |
| Open | doors | Leaf swung back | V1 |
| Locked | doors | Closed mesh plus a small lock badge (in-engine) | V1 |
| Sealed ("barred") | normal, secure, double | Heavy bar mesh | V1 |
| Damaged (under 50 percent HP) | all | Crack and darken tint, in-engine | V1 |
| Broken | doors | Splintered or torn mesh, always open | V1 |
| Rubble | walls | Low heap, walkable at half speed | V1 |
| Hidden (unfound) | hidden door | Reads as wall to intruders; faint marker for you | V1 |
| Found | hidden door | Visible seam, scratches, small lever | V1 |
| Jammed | doors | Stuck half-open | Later |
| Burned or flooded | all | n/a | Cut (no fire or flood before M6) |

### 1.4 What ships in M4.5, exactly

Five door tiers (normal, secure, vault, double, hidden), four built wall tiers plus natural rock, the states Foundation, Closed, Open, Locked, Sealed, Damaged, Broken, Rubble, Hidden, Found, and **four door modes** (Auto, Open, Locked, Sealed) with a per-door role list (section 3). Everything marked Later keeps a data row or is not mentioned in data at all.

## 2. Values table (starting numbers, `defences.json`)

Noise is a radius in cells. Locked HP and lock apply to the whole piece (per leaf for double). "Crew speed" applies when the door must swing (Auto, Locked); a door held Open has speed 1.0. Seal bonus HP is +10 and sealing is not possible on vault or hidden doors.

**Doors** (`defences.json.doors.<tier>`)

| Tier | Cost Coin + Supplies | Build s | HP | Lock | Pickable | Noise pick / bash / open | Visible to intruders | Sealable | Crew speed | Blocks (closed) | Repair Coin + Supp, s |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `normal` | 12 + 1 | 4 | 12 | 10 | yes | 1 / 6 / 1 | yes | yes | 1.0 | move, sight, light | 5 + 1, 6 |
| `secure` | 30 + 3 | 8 | 30 | 40 | yes | 2 / 8 / 1 | yes | yes | 0.8 | move, sight, light | 12 + 2, 8 |
| `vault` | 90 + 8 | 16 | 90 | 100 | no | n/a / 12 / 3 | yes, and bait | no | 0.5 | move, sight, light, noise | 36 + 4, 12 |
| `double` | 40 + 4 | 8 | 20 per leaf | 30 per leaf | yes | 1 / 7 / 2 | yes | yes, both leaves | 1.0, 2 lanes | move, sight, light | 16 + 2, 8 |
| `hidden` | 40 + 3 | 6 | 25 | 20 once Found | yes once Found | 1 / 6 / 0 | no until Found | no | 0.7 | move, sight, light | 16 + 2, 8 |

**Walls** (`defences.json.walls.<tier>`), cost per edge

| Tier | Cost Coin + Supplies | Build s | HP | Bash noise | Intruders can | Blocks | Repair Coin + Supp, s | Crew can pass |
|---|---|---|---|---|---|---|---|---|
| `rough_rock` | n/a | n/a | not breakable | n/a | never | move, sight, light, noise | n/a | digging only |
| `timber_partition` | 4 + 1 | 2 | 15 | 7 | bash | move, sight, light | 2 + 1, 4 | rubble only |
| `brick_wall` | 10 + 1 | 4 | 40 | 9 | bash | move, sight, light | 4 + 1, 8 | rubble only |
| `reinforced_stone` | 25 + 3 | 8 | 100 | 11 | bash, ram | all four | 10 + 2, 12 | rubble only |
| `vault_wall` | 60 + 6 | 14 | 250 | 14 | ram in practice | all four | 24 + 3, 18 | rubble only |

Repair cost is `repair_cost_fraction` (0.4) of tier cost, rounded up, Supplies first; the Runner repair job sits below building. Refund on removal: 100 percent unbuilt, 50 percent built. The ranking is transitive: each tier costs more, takes longer to build, holds longer, and makes more noise when smashed. The cost curve is roughly 2.5x per tier on purpose, so a layout of all-vault pieces is a late-game luxury, not an opening move (Coin starts low in M4).

**Economy check** (sink view; Coin and Supplies are only sinks here, the faucet is the existing wage and Ransom economy): one normal door plus two timber edges costs 20 Coin and 3 Supplies, about one Runner-hour of wages, so a first defence is affordable on day 1. A sealed ring of brick around a Hoard (12 edges) is about 120 Coin, which is the day 3 to 4 budget; a vault ring is 720 Coin, which only Ransom income pays for, intentionally.

**Later rows** (not in data in M4.5): portcullis (45 + 4, HP 50, lock 60, sight and noise pass, ram only), wide gate (60 + 5, 3 m, HP 30 per leaf), grate panel (20 + 2, HP 25), hatch (35 + 3, HP 30).

## 3. Per-door controls

**Louis: "individual door control will need to be programmed: auto close, locked, stay open etc."** Each door (each leaf of a double, set together) has one **mode** and one **who may pass** list. Walls have no controls.

### 3.1 The four modes (V1)

| Mode | What the door does | Lock rating that applies | Crew passage | Intruders |
|---|---|---|---|---|
| **Auto** (default for normal, double, hidden) | Closed. Opens when an allowed crew member is within 1 cell, closes `auto_close_seconds` (2) after the last one has gone through | `lock * auto_lock_fraction` (0.5): latched, not locked | Free, plus `door_swing_delay` 0.3 s | Must pick or bash; can tailgate (3.4) |
| **Open** ("stay open") | Held open. Nothing blocks, sight passes | none | Free, speed 1.0 | Walk straight through, zero cost |
| **Locked** (default for secure and vault) | Closed and locked | full `lock` | Allowed roles only, `unlock_seconds` (1) per passage, then relocks | Pick or bash at full lock |
| **Sealed** ("barred") | Barred from inside, 3 s to bar, 1 s to unbar | pick impossible | Nobody passes (crew too) | Bash, ram or bribe only; +10 HP |

Stay Closed is not a separate mode: Locked with all roles allowed is the same thing. Broken doors have no mode (open, no lock, nobody can seal).

```mermaid
stateDiagram-v2
    [*] --> Foundation
    Foundation --> Auto: built (tier default)
    Auto --> Open: player
    Auto --> Locked: player
    Auto --> Sealed: seal order
    Open --> Auto: player
    Locked --> Auto: player
    Sealed --> Auto: unseal 1 s
    Auto --> Broken: HP 0
    Locked --> Broken: HP 0
    Sealed --> Broken: HP 0
    Broken --> Auto: repair job
```

### 3.2 Who may pass (the key model)

**Recommendation: keys are roles, not items.** Each door has an `allowed_roles` list, default all five live and planned roles (runner, tinker, lookout, cutpurse, fixer). A role not on the list treats the door as a wall. Presets: **All crew**, **Defenders only** (lookout), **Key-holders** (the roles you tick). Why: items need an inventory, a Fixer chore and a lost-key bug class; roles reuse data the roster already has, give per-door expression, and leave "key items" open for a later heist (the spec's `crew_roles` data hook already exists).

| Who | Auto | Open | Locked | Sealed |
|---|---|---|---|---|
| Runner, tinker, cutpurse, fixer, lookout | if on list | yes | if on list | no |
| Carrier with a captive | as the carrier's role; captive rides along | yes | as the carrier | no |
| Captive (bound) | rides with carrier | rides | rides | no |
| Rival burglar | pick or bash, may tailgate | yes | pick or bash | bash only |
| Gilt-Hands spy | pick, may tailgate | yes | pick | bribe only |
| Watch patrol | bash (never picks), may tailgate | yes | bash or ram | bash or ram |
| Escaped captive | bash at half power, no pick | yes | as intruder | as intruder |

**Prisoner-escort pass:** no extra mode. A carrier already needs the door's role; if the door is Defenders only, only a Lookout carries through. A design warning appears when a Holding Cells zone's only route passes a door that blocks Runners.

### 3.3 How pathfinding treats each mode

Two grids as in the spec (crew `NavGrid`, intruder `NavGrid` with `IntruderWalkability`), both **edge-aware**.

| State | Crew grid | Intruder grid (extra seconds on that edge) |
|---|---|---|
| Open or Broken | passable, cost 1 | 0 |
| Auto, role allowed | passable, +0.3 s | breach cost (3.5), or 0 if tailgating |
| Locked, role allowed | passable, +1.3 s | breach cost at full lock |
| Locked or Auto, role not allowed | solid | breach cost |
| Sealed | solid | bash, ram or bribe cost |
| Hidden, unfound | passable for crew | solid (wall) |
| Foundation | passable (no block until built) | passable |
| Intact wall | solid | breach cost; rock never |

Note for the lead programmer: `NavGrid` today wraps `AStarGrid2D`, which can block cells but not edges. Edge barriers need either an `AStar2D` graph (connect or disconnect the two cells of an edge; a barrier edge gets a midpoint node whose `weight_scale` is the breach seconds) or a doubled-resolution grid. This is the main technical risk of the whole feature, so story M45-S03 starts with a one-page feasibility decision before any other work.

### 3.4 Tailgating and open doors

An Auto or Locked door that has just opened for crew stays open for `open_remaining` seconds (2 for Auto, `locked_open_window_seconds` 1.5 for Locked). An intruder that has **seen the door open** passes free if `distance_cells / speed <= open_remaining + tailgate_grace_seconds` (0.5). At speed 2.0 that is about 5 cells. This is a feature: a busy corridor door is a weak point, and a Lookout who escorts crew through it lets a burglar in. Counter: Locked doors (shorter window) or a net trap just behind the door.

### 3.5 Locked-in crew, sealed rooms and jams

- If every route to a unit's job is blocked by Locked, Sealed or role-limited doors, after `stuck_seconds` (10) it drops the job and shows an amber **Trapped** alert. You change the door with one click. Open decision 1 asks whether crew may unbar by themselves.
- A bribed crew member (spy's bribe, section 5.3) unbars a sealed door and loses 2 Loyalty. A Loyalty-under-20 turncoat (`live-defence-pass.md` 7) can unbar or unlock later (M6 hook; the code path is the same `door.set_mode` call, with a source tag `turncoat`).
- **Jammed** is Later (Fixer or Tinker clears it). **Broken** is V1: a bashed door stays broken and open until a Runner repairs it.

### 3.6 Group controls

V1: **copy and paste settings** (pick a door, Copy, then click others to Paste mode, roles and alarm). Tier defaults are in data (`control_defaults.<tier>`); the player may change the default for new doors per tier in the palette ("new normal doors start Auto"). S: **set all doors in a zone** (click a zone, choose a mode; walls are skipped). Later: schedule or night mode (`schedule` field reserved: a list of `{from_hour, to_hour, mode}`, for example Locked from hour 22 to 6), **alarm-on-open** (toggle: opening raises an amber ping), and "lock all on alarm".

### 3.7 UI

Click any door to open the **door panel** (with the tier art, HP bar and badges):

```text
+--------------------------------+
| SECURE DOOR            [x]     |
| HP [########--] 24 / 30  tidy  |
| Lock 40   Pick: hard   Noise 2 |
|--------------------------------|
| Mode:  (Auto)(Open)(Locked)(Bar)|
| Who may pass:                  |
|  [x]Runner [x]Lookout [x]Tinker|
|  [x]Cutpurse [x]Fixer          |
|  [All] [Defenders only]        |
|--------------------------------|
| [Copy] [Paste] [Repair] [Remove]|
| Upgrade to: [Vault 60C+5S]     |
+--------------------------------+
```

**Hotkeys** when a door is selected: A Auto, O Open, L Locked, B Bar (seal), C copy, V paste, R repair. These do not clash with tool keys 1 to 4 and unit groups 1 to 5 (spec risk 2), but the S09 input map must check C, V and R against existing actions.

**Icons** (new): door tiers (5), wall tiers (4), badges: sealed, locked, auto, open, damaged, broken, found, crew-only (see section 7).

**Event feed lines:** "Normal door barred (by Tam)", "Secure door picked at the Gauntlet" (amber, only if heard), "A burglar slipped in behind Tam" (tailgate, amber), "Vault door is breaking" (amber, every 5 s), "Door broken: repair queued", "Tam is trapped behind a locked door" (amber), "A door was unbarred" (amber, no position of the spy).

### 3.8 Interactions

- **Fog:** a closed door blocks an intruder's sight and so it never learns what is behind it; an Open door lets it see through and the room behind becomes known. This is the real cost of "stay open".
- **Traps:** crew never trigger traps; traps sit on corridor cells, not on door edges. A net trap one cell behind a Locked door is the classic "pick it and get netted" layout.
- **Captives:** carriers pass by their own role (3.2); a Holding Cells zone behind a Locked door that blocks the carrier's role is unreachable: warn.
- **Loyalty:** only the bribe hit (-2) and the later turncoat unbar touch Loyalty.
- **Suspicion (M6):** M4.5 writes nothing. M6 will read the door log: doors held Open on the visitor route, hidden doors Found, and Alarm-on-open events are the hooks.

## 4. Breach rules (canonical)

### 4.1 Who can do what (`defences.json.breach.types.<type_id>`)

| Type | `pick_skill` | `bash_power` HP/s per attacker | `ram_power` | `ram_min_units` | `max_attackers` | Bribe | `give_up_breach_seconds` | `noise_weight` |
|---|---|---|---|---|---|---|---|---|
| Rival burglar | 40 | 0.8 | 0 | n/a | 1 | no | 45 | 1.5 |
| Gilt-Hands spy | 50 | 0 | 0 | n/a | 1 | sealed doors | 60 | 3.0 |
| Watch patrol (3) | 0 | 1.5 | 4 | 2 | 2 | no | 120 | 0 |

### 4.2 Formulas

Variables: `L` lock rating, `m` mode fraction (Auto `auto_lock_fraction` 0.5, Locked 1.0), `skill` pick skill, `HP` current barrier HP, `seal_bonus_hp` 10 if Sealed, `T_a` 3 s.

- **Pick chance** (percent): `P = clamp(100 - L*m + (skill - 40) * 0.5, 5, 95)`; 0 if not pickable, Sealed, or skill 0. Expected time `T_pick = T_a / (P / 100)`. A failed attempt makes noise radius 2.
- **Bash:** `T_bash = (HP + seal_bonus) / (bash_power * min(units, max_attackers))`. HP drops live and the damage stays.
- **Ram:** needs `ram_min_units` adjacent: `T_ram = 6 + (HP + seal_bonus) / (ram_power * min(units, max_attackers))`; noise = bash noise + 4.
- **Bribe:** sealed doors only, needs crew within 6 cells on the far side, 4 s per try, 2 tries; chance normal 30, secure 20, double 20 percent. Success unseals silently and costs the bribed crew member 2 Loyalty. Failure: amber alert, spy seen for 30 s.
- **Method choice:** `cost = T_method + noise_weight * noise_radius`. Take the lowest cost whose `T_method` is at most the type's `give_up_breach_seconds`; a route's cost is walk time plus the barrier costs on it, so "bypass" is a cheaper route. If every route is over the limit the intruder **gives up** and leaves ("gave up" in the feed).
- **Tailgate:** see 3.4. Cost on that edge is 0 when the condition holds.
- **Heard:** a bash, ram or failed pick pings amber at that cell when an awake crew member is within the noise radius (Manhattan), and every 5 s while it continues. A successful pick pings only for crew adjacent. A closed vault door or reinforced wall halves the radius of sounds made on the far side.
- **Damage states:** under 50 percent HP is `damaged`; at 0 a door is `broken` and a wall `rubble`.

```mermaid
flowchart TD
    A[Intruder reaches a known barrier] --> B{Mode}
    B -->|Open or Broken| Z[Walk through, cost 0]
    B -->|Auto and door just opened| T{Can it arrive in time?}
    T -->|yes| Z
    T -->|no| C
    B -->|Auto, Locked, Sealed or wall| C[Price each method]
    C --> D[pick, bash, ram, bribe, or another route]
    D --> E{Cheapest under give-up limit?}
    E -->|yes| F[Do it, make noise, crew may hear]
    E -->|no| G[Give up and leave]
```

### 4.3 The breach table (mode Locked, full lock; moved here from the spec)

Time is for the whole breach at the starting numbers; chance is per attempt; alert says whether crew in radius get a ping. Rows marked **give up** are over the type's limit.

| Barrier | Rival burglar | Gilt-Hands spy | Watch patrol (3) |
|---|---|---|---|
| Normal door | pick 3.3 s, 90 percent, noise 1, alert if crew adjacent | pick 3.2 s, 95 percent, noise 1, none | bash 4.0 s, noise 6, alert |
| Secure door | pick 5.0 s, 60 percent, noise 2, alert if crew within 2 | pick 4.6 s, 65 percent, noise 2, none | bash 10.0 s, noise 8, alert |
| Vault door | give up (bash 112 s) | bypass or give up | ram 17.3 s, noise 16, alert |
| Double door (one leaf) | pick 4.3 s, 70 percent, noise 1 | pick 4.0 s, 75 percent, noise 1 | bash 6.7 s, noise 7, alert |
| Hidden door, unfound | wall: bypass | wall: bypass | search 8 s adjacent, 60 percent |
| Hidden door, Found | pick 3.8 s, 80 percent | pick 3.5 s, 85 percent | bash 8.3 s, noise 6, alert |
| Sealed normal (22 HP) | bash 27.5 s, noise 6, alert | bribe 4 s per try, 30 percent | bash 7.3 s, noise 6, alert |
| Sealed secure (40 HP) | give up (bash 50 s) | bribe, 20 percent | bash 13.3 s, noise 8, alert |
| Sealed double (30 HP per leaf) | bash 37.5 s, noise 7, alert | bribe, 20 percent | bash 10.0 s, noise 7, alert |
| Timber partition | bash 18.8 s, noise 7, alert | bypass | bash 5.0 s, noise 7, alert |
| Brick wall | give up (bash 50 s) | bypass | bash 13.3 s, noise 9, alert |
| Reinforced stone | give up | bypass | ram 18.5 s, noise 15, alert |
| Vault wall | give up | bypass | ram 37.3 s, noise 18, alert |
| Natural rock | never | never | never |

**Auto mode changes only the pick rows** (lock halved): normal 3.2 s at 95 percent (burglar and spy); secure burglar 3.8 s at 80 percent, spy 3.5 s at 85; double burglar 3.5 s at 85, spy 3.3 s at 90; Found hidden burglar 3.3 s at 90, spy 3.2 s at 95. **Open** is free. Bash, ram and Sealed rows do not change with mode.

**Reading it:** a normal door is a speed bump (about 3 s, nobody hears it); a Locked secure door is a time tax; a vault door shuts out thieves and only a Watch patrol of three gets in, loudly; the **weakest link wins** (a vault door in a timber wall is a timber wall; the placement tooltip names the weakest piece on the route). Your response time (a Lookout noticing and walking over, 10 to 15 s) is what the numbers are tuned against.

### 4.4 Fog and bait

Intruders try only barriers they have **seen**. A hidden door looks like wall until Found; rock is known wall. The first time a burglar sees a vault door, the room behind it becomes a probable goal (`intruders.json.vault_hint`), so a vault door pulls thieves down a long trapped approach or makes them give up after a noisy look.

## 5. Placement rules

1. A barrier sits on a **cell edge** between two dug floor cells. An edge with rock on a side is already wall ("Already rock"). Doors are no longer cell `fittings`; the old cell `hidden` flag is retired (hidden is a tier).
2. **Zones are not walls.** Painting a zone gives no blocking edge; removing a zone never removes or refunds barriers.
3. **Build:** pay up front, ghost appears (Foundation state), a Runner builds it from an adjacent cell in `build_seconds`; the ghost blocks nobody. A fully enclosed edge shows "No route for a builder".
4. **Upgrade or replace in place:** higher tier of the same kind pays `new - old`; lower tier or other kind (wall to door) pays full price and refunds 50 percent of the old. The old piece works until the new one is built, so there is no gap. Modes and roles carry over to a new door of the same family.
5. **Double door:** drag across two parallel edges in a line; both must be free or hold a wall. One piece, two leaves, each with its own HP and lock; mode, roles, seal and repair act on both; one leaf broken gives one lane (sealing is refused: "Repair first").
6. **M2 digging:** digging a cell beside a barrier changes nothing; digging out a cell next to a placed wall just leaves an edge. A barrier is never dug away; remove it with the remove tool (100 percent refund unbuilt, 50 percent built).
7. A placement that would cut crew off from the Table or a built zone (counting Open and Auto doors as passable, Locked as passable only for allowed roles) shows a **warning** but is allowed.
8. **Removal under an intruder:** it keeps its cell and carries on.

## 6. Data and code spec for the build thread

**Data file:** `assets/data/defences.json` (plus `_doc`, loader with fallback). Keys: `doors.<tier>`: `cost_coin`, `cost_supplies`, `build_seconds`, `hp`, `lock_rating`, `pickable`, `noise_pick_radius`, `noise_bash_radius`, `noise_open_radius`, `visible_to_intruders`, `sealable`, `crew_speed_mult`, `lanes`, `leaves`, `blocks` (list: move, sight, light, noise), `repair_seconds`, `repair_cost_fraction`, `default_mode`, `allowed_modes`, `default_roles`, `model_path` (per state: closed, open, sealed, broken, found, foundation). `walls.<tier>`: the same minus mode keys, plus `breachable_by`. `controls`: `auto_close_seconds`, `auto_lock_fraction`, `unlock_seconds`, `door_swing_delay_seconds`, `locked_open_window_seconds`, `tailgate_grace_seconds`, `trap_stuck_seconds`. `control_defaults.<tier>`: `{mode, roles}`. `seal`: `seconds`, `unseal_seconds`, `bonus_hp`. `search`: `seconds`, `p_found`. `breach`: the keys of 5a in the spec plus `types.<type_id>`. `states`: `damaged_fraction` 0.5, `rubble_speed_mult` 0.5. Feed text lines live in `command.json.feed_text`.

**Classes (`src/core/barriers/`):** `BarrierCatalog` (reads data), `BarrierRecord` (plain data: id, cell_a, cell_b, level 0, kind, tier, state, hp, mode, roles, leaf, found, alarm, schedule), `BarrierRegistry` (create, remove, upgrade, query by edge, by zone), `DoorControl` (mode changes, auto-close timers, role checks, source tag), `BarrierPassability` (one query: `pass_cost(unit_class, role, record) -> float or INF`), `BreachResolver`, `IntruderWalkability`, `BarrierPlacer` (validation, ghosts). Views in `src/view/` (`BarrierView`), UI in `src/ui/door_panel.gd`.

**Signals** (on `BarrierRegistry`): `barrier_added(id)`, `barrier_removed(id)`, `barrier_state_changed(id, old, new)`, `door_mode_changed(id, old, new, source)`, `door_opened(id, by_kind)`, `door_closed(id)`, `barrier_damaged(id, hp)`, `barrier_broken(id)`, `breach_started(id, method, unit)`, `crew_trapped(unit, door_id)`.

**Save fields (reserved, M8):** `barriers: [{id, a, b, level, kind, tier, state, hp, mode, roles, leaf, found, alarm, schedule}]`, plus the door's current `open_until_tick`.

**Tests:** unit (`tests/unit/defences/`): every row of 4.3 within 0.1 s; Auto uses half lock; Open costs 0; role not on the list is solid for crew; Sealed is solid for crew; tailgate condition; mode defaults per tier; upgrade and replace refunds; double door leaves independent; copy and paste of settings; broken and rubble pass everyone. Integration (`tests/integration/intruders/`): a burglar tailgates a Runner through an Auto door; a Locked secure door stops the same burglar for about 5 s; crew trapped by a Defenders-only door get the Trapped alert after 10 s; Open door lets the burglar see the room behind; 30 barriers, 10 intruders and 20 crew keep mean tick under 2 ms (logged). UI evidence in `production/qa/evidence/m45-barriers/`: palette, door panel in each mode, ghost, weakest-link warning.

**Acceptance (experiential):** a first-time player can tell normal, secure and vault apart at a glance and say why one costs more; sets a door to Locked and sees why crew take longer; understands "it slipped in behind Tam".

**Stories (sizes XS, S, M, L):** M45-S03 barrier registry and edge-aware nav (L, starts with the feasibility note on 3.3); M45-S03a placement tool (M); M45-S03b breach rules, now with mode and tailgate (L); M45-S03c palette and tooltips (M); **new** M45-S03d door control model and crew passage (M, depends on S03; S03b and S05 now depend on it); **new** M45-S03e door panel, hotkeys, mode badges (M, UI, depends on S03d and S03c); **new** M45-S03f copy-paste settings and set-zone-doors (S, first cut candidate along with schedule, which is Later). Dependency: S01 then S03, then S03d, then S03a and S03b in parallel, then S03c and S03e; S05 (intruder AI) waits on S03b and S03d; S14 (views) consumes AR-048 as it lands. Total M4.5 stories 19 to 22; the barrier cut list in the spec still applies, and S03f is added to it (order: a, b, S03f, c, d).

## 7. The final art list (AR-048 is the single request)

Every model is a 1 m span unless noted, 2.6 m tall, 0.12 to 0.35 m thick by tier, origin bottom-centre of the edge, facing -Z, under 1.8k triangles, `.glb`, plus the double door's leaves as single mirrored leaves.

| Group | Files (folder `assets/models/doors/` unless noted) |
|---|---|
| Normal (AR-030, keep) | `door_closed`, `door_open`, `door_sealed`; new `door_normal_broken` |
| Secure | `door_secure_closed`, `_open`, `_sealed`, `_broken` |
| Vault | `door_vault_closed`, `_open`, `_broken` |
| Double | `door_double_frame` (2 m), `door_double_leaf_closed`, `_open`, `_sealed`, `_broken` (one leaf, mirrored by Godot) |
| Hidden | `hidden_door_frame_closed`, `_open` (keep), new `hidden_door_frame_found` |
| Foundation (all barriers) | `barrier_foundation_1m` (shared), Godot tints it by tier |
| Walls (`assets/models/walls/`) | per tier `wall_<tier>_straight`, `_post`, `_rubble` for `timber`, `brick`, `reinforced`, `vault` (12 files) |
| Icons (`assets/ui/icons/barriers/`, 64 px) | `door_normal`, `door_secure`, `door_vault`, `door_double`, `door_hidden`, `wall_timber`, `wall_brick`, `wall_reinforced`, `wall_vault`, `badge_sealed`, `badge_locked`, `badge_auto`, `badge_open`, `badge_damaged`, `badge_broken`, `badge_found`, `badge_crew_only`, plus `atlas_barriers.png` |

Not requested: damaged tint, ghost tints, repair progress, jammed, portcullis, grate, gate, hatch, burned (all Later or Cut). Locked is the closed mesh plus the `badge_locked` icon floating at the door, so no new model. This replaces AR-046 (per-tier closed, open, foundation sets) and AR-047 (four different wall materials with foundations); the only AR-046 and AR-047 ideas dropped are per-tier foundations and the `wall_end` cap (the post covers it).

## 8. Open decisions for Louis

1. **When crew are trapped behind a sealed or locked door, may they open it themselves?** Options: never; only if you tick "crew may unbar" on that door; always after 10 s. Recommend the per-door tick (default off): keeps a seal meaningful and removes the frustration.
2. **Keys: roles or items?** Options: roles on the door's list; key items carried by crew; both later. Recommend roles now, items only if a heist feature needs them.
3. **Should Auto doors be only half as hard to pick as Locked ones?** Options: yes (0.5 fraction); no, same lock either way; Auto is not pickable at all. Recommend yes, which gives Locked a real reason to exist.
4. **Ship portcullis and grate panels in M4.5?** Options: no, later with ranged defence; portcullis only; both. Recommend no; art would idle until a ranged defender exists.
