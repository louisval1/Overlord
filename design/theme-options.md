# Overlord: Five Fantasy Theme Options

> **Current design lives in [the GDD](GDD.md).** If this file disagrees with the GDD, the GDD wins. This file keeps the detail and the history.

Louis, this document lays out five ways to give the game a fantasy identity in place of the retro-futuristic one. They all follow the same rules you set. The game is fantasy. There is no public cover business on the surface any more. Every visitor who comes down into your base has a reason to be there that makes sense in the story world. The important thing to know before reading: **the game underneath stays the same in all five.** You still dig, lay out rooms, hire staff who do jobs on their own, juggle resources, research upgrades, deal with visitors and run missions out in the wider world. What changes is the story around the base, the look, the names, and above all the **pressure meter**. That is the single number that rises as you get greedy or careless and brings trouble to your door. It plays the part "Heat" plays in the current brief. Each pitch below is written out in full so you can compare them side by side. At the end I recommend one (The Undercroft) and list exactly what would change in the game brief.

## The five at a glance

| | Gloomhold | The Undercroft | The Lantern Oath | Deepward | The Undermarket |
|---|---|---|---|---|---|
| **You are** | An exiled sorcerer | A thieves' guildmaster | Keeper of a monster-hunter order | Leader of exiled miners | A broker who runs neutral ground |
| **Pressure meter** | Lure: rumours of your treasure draw adventurers | Watch Suspicion, plus each staff member's Loyalty | Taint: a creeping corruption from the things you keep | Wakening: the deeper and louder you dig, the more the deep stirs | Truce: how close your guests are to drawing blades |
| **Tone** | Dark, a little wicked, playful | Sly, tense, streetwise | Gothic, solemn, eerie | Hardy, frontier, awe and dread | Intrigue, warm on the surface, knives underneath |
| **Originality** (how far from Dungeon Keeper and Evil Genius) | Low to medium: "evil lord under a hill" is the most familiar idea | High: a criminal network under a city is rare in base-builders | High: you are the good guys keeping monsters locked up | Medium to high: closest in feel to mining colony games, not to evil-lair games | Very high: hospitality and diplomacy as the core is almost unheard of |
| **Change to Milestones 2 and 3** (digging, rooms, staff, jobs) | Small: rename rooms, add traps later | Very small: Loyalty grows out of the Morale need that already exists | Small to medium: corruption spreads across tiles and rooms | Medium: rock layers get deeper and digging makes noise | Medium to large: guests need rooms and behave like a second type of staff |
| **Build effort overall** | Medium | Low to medium | Medium | Medium to high | High |

## What stays the same in every theme

Whichever theme you pick, the eight building blocks below do not change. Only their names and the pressure meter do. Work already done on Milestone 1 (map, camera, grid) carries over in full. Milestones 2 and 3 carry over almost entirely.

```mermaid
flowchart TD
    Core[Shared game core - identical in all five themes]
    Core --> Dig[Dig - drag to mark rock, workers carve it]
    Core --> Rooms[Rooms - drag rectangles, pick a type, furniture appears]
    Core --> Staff[Staff - hire, four or five roles, needs of rest food morale]
    Core --> Jobs[Jobs - staff pick work by priority, no micromanaging]
    Core --> Res[Resources - money, power, supplies, knowledge]
    Core --> Research[Research - unlock tiers of rooms and upgrades]
    Core --> Visitors[Visitors - people arrive with a reason, you gain or risk]
    Core --> Ops[Operations - send staff on missions off the map]
    Dig --> Skin[Theme skin changes only names, art, story and the pressure meter]
    Rooms --> Skin
    Staff --> Skin
    Jobs --> Skin
    Res --> Skin
    Research --> Skin
    Visitors --> Skin
    Ops --> Skin
    Skin --> G[Gloomhold - Lure]
    Skin --> U[Undercroft - Suspicion and Loyalty]
    Skin --> L[Lantern Oath - Taint]
    Skin --> D[Deepward - Wakening]
    Skin --> M[Undermarket - Truce]
```

The current brief has eight generic room roles. Each pitch below gives them a fantasy name: **command room, barracks, mess, power, storage, research, security, operations**. "Power" here means whatever magical or practical energy runs your rooms: a fire, a spring, a bound spirit.

---

## 1. Gloomhold

### Elevator pitch
You are a court sorcerer, cast out of the kingdom you once served. You rebuild your power in an old salt mine under the hills, growing a dark tower *downward* into the earth. The richer and more frightening you get, the louder the rumours, and the rumours bring adventurers hoping to make their name on you.

### Lore
**The world.** The kingdom of Ashveld is a tidy, rule-bound realm run by the Crowned Assembly. Magic is licensed, taxed and watched. You were its finest sorcerer until you tried something forbidden: speaking with the Old Pact, the nameless spirits sealed beneath the land. You were stripped of rank and exiled to the Barrow Fells, a wind-blasted moor full of abandoned salt workings.

**Your place in it.** You are a disgraced genius with something to prove. The Old Pact still whispers to you. If you build the right chambers and gather the right relics, you can finish the ritual you were stopped from completing. That ritual is the Black Spire, an upside-down tower of black glass grown into the deep rock.

**Powers in play.**
- **The Crowned Assembly** is the kingdom that exiled you. It does not send armies. It posts bounties.
- **The Adventurers' Compact** is a licensed guild of heroes who make their living from Assembly bounties and whatever treasure they can carry out.
- **The Old Pact** is the buried spirits who lend you power in exchange for relics and progress on the Spire.

**Why the base exists.** Gloomhold is your workshop, treasury and ritual site. It is underground because the Spire must reach downward toward the Old Pact, and because a moor offers no other shelter.

**Why each visitor comes.**
- **Heroes** come because the Compact rates every dungeon by its rumoured treasure. The higher your Lure, the more glory and gold they expect, and the stronger the party that signs up.
- **Bounty hunters** come for *you*, not your gold. The Assembly raises the bounty whenever your operations cause trouble on the surface.
- **Relic pilgrims** are ordinary folk who believe the relics you hoard are holy objects. They come to pray, leave offerings, and sometimes ask to stay and serve.

### Player fantasy
You are a clever, slightly theatrical villain who turns greed against the greedy. You set bait, watch heroes stumble through your halls, and scoop up what they drop. It is the pleasure of being underestimated and then proving everyone wrong.

### Core game loop
Dig and build to grow the hold. Gather relics through operations, which feeds both research and the Spire. Relics raise Lure. Lure brings richer offerings and bigger hero parties. Beating those parties pays well but costs staff and repairs. Choose how much Lure to risk.

```mermaid
flowchart LR
    A[Dig and build rooms] --> B[Staff work the rooms]
    B --> C[Gold, essence and research flow in]
    C --> D[Send Heralds on relic raids]
    D --> E[Relics raise Lure]
    E --> F[Heroes and pilgrims arrive]
    F --> G[Defeat heroes for loot or lose staff]
    G --> A
    E --> H[Spend relics on Black Spire progress]
```

### Pressure and escalation (first 60 minutes)
Lure starts at zero. It creeps up as you store treasure, then jumps each time an operation brings a relic home. Pilgrims appear around minute 15. The first small hero party arrives around minute 25, and a stronger one around minute 45. You can lower Lure by spending relics on the Spire or sending Heralds to spread false rumours.

```mermaid
xychart-beta
    title "Gloomhold Lure in the first hour"
    x-axis "Minutes" [0, 10, 20, 30, 40, 50, 60]
    y-axis "Lure" 0 --> 100
    line [0, 8, 22, 30, 48, 55, 70]
```

### Rooms
| Room | Generic role | What it does |
|---|---|---|
| The Exile's Sanctum | Command room | Your seat and the heart of the hold. If a party reaches the throne inside it, you lose. |
| Hollow Dormitory | Barracks | Bound servants and hired help rest here. |
| Brine Kitchen | Mess | Turns salt fish and supplies into food. |
| Witchfire Well | Power | A pit of green flame that powers every enchanted room. |
| Relic Vault | Storage | Holds gold and relics. Every full shelf adds a little Lure. |
| Scrying Library | Research | Adepts study relics to unlock new rooms and spells. |
| Warden's Gallery | Security | Guards post here. Later unlocks traps along the corridors. |
| Herald's Rookery | Operations | Ravens and agents leave from here on raids and rumour-spreading missions. |

### Staff roles
- **Hollowhands** are clay servants you animate. They dig, build, haul and clean.
- **Adepts** are apprentice mages who do research.
- **Wardens** are hired blades and bound sentinels who handle security.
- **Heralds** are agents who run operations: relic raids, false rumours, bribes.
- **Converts** are former pilgrims who stay on. They are cheap and willing but untrained, and can be trained into any role.

### Visitors
| Who | Why they come | What you gain | What you risk |
|---|---|---|---|
| Heroes | Compact bounty and treasure rumours | Loot and gear when they are defeated | Lost staff, damaged rooms, a party reaching the Sanctum |
| Bounty hunters | Assembly price on your head | Their gear, and a lower bounty for a while | They sneak past guards and head straight for you |
| Relic pilgrims | They worship your relics | Offerings (funds) and willing recruits | Each pilgrim who leaves tells others the way in, raising Lure |

### Win and lose
- **Win:** finish the Black Spire ritual. Build the final-tier Spire chamber, feed it relics, and hold out while the ritual runs and the last great party attacks.
- **Lose:** a party reaches the throne in your Sanctum, or your treasury stays empty too long and your servants crumble back to clay.

### Art style
The palette is deep plum `#2B1B2F`, black basalt `#16141A`, bone `#D8CBB0`, witchfire green `#6FCF6A`, with candle amber `#E3A345` for anything you can click. Materials are black basalt, white salt crystal, iron cages and tattered velvet. Lighting is pools of green witchfire against dark rock, with warm candle glints marking interactive objects. Your servants are small, hunched and round. Heroes are tall and upright with long weapons and bright tabards, so you can spot an intruder at a glance.

### Example 10-minute moment
You have just pulled a cursed crown out of a monastery raid. Lure jumps from 30 to 45. You know a party is coming, so you have your Hollowhands dig a long winding corridor between the entrance and the Relic Vault, and you set Warden posts at each bend. Pilgrims arrive first and drop offerings in the Vault, which pays for a second Witchfire Well. Then four heroes march in. Two fall at the first bend. One reaches the Vault and grabs a sack of gold, and your Wardens catch him at the exit. The last one flees. You collect a fine sword and a shield, but Lure stays high because the survivor will talk. You send a Herald to spread the story that the crown was a fake.

### Impact on Milestones 2 and 3
- **Digging and rooms:** no rule changes. Rename the rooms and swap the art. Relic Vault needs one extra hook: stored relics add to Lure. Traps come later with security (Milestone 6).
- **Staff and jobs:** the four existing roles map one-to-one (Worker to Hollowhand, Scientist to Adept, Guard to Warden, Operative to Herald). Converts are a fifth role added later.

### Future expansion
1. **Content pack 1, new regions:** each region is a fresh map with different rock. Examples are a frozen glacier hold, a sunken marsh hold and a volcanic hold, each with its own hero types.
2. **Higher tiers:** rooms like a Bone Orchard (turns fallen heroes into servants) and a Mirror Hall (fake treasure that soaks up Lure).
3. **New powers:** rival exiled sorcerers who compete for the same relics through off-map operations.
4. **Endless mode:** no Spire. Hold out against ever-stronger parties and track a high score.
5. **Sandbox mode:** unlimited gold, no heroes, pure building.
6. **Campaign:** a chain of maps telling your return to power, told through text panels between maps (no cutscenes).

### Risks
- **This is the closest pitch to Dungeon Keeper.** An evil lord in a dungeon fighting heroes invites comparison, and critics will make it. The Lure mechanic and the upside-down tower help, but this is the weakest on originality.
- Heroes fighting your staff pushes toward combat. Fights must be resolved automatically, with no tactical control, to stay within scope.

**Art plate:** An isometric cutaway of a black-basalt salt mine lit by pools of witchfire green (`#6FCF6A`) and candle amber, with hunched clay servants hauling relics past a velvet throne while a glass spire glints downward into deep plum shadow, in a wicked, theatrical mood.

---

## 2. The Undercroft

### Elevator pitch
You are the new guildmaster of a broken thieves' guild, rebuilding it in the forgotten catacombs under a rich merchant city. Grow your network, fence your loot and train your crew. Keep the City Watch from finding the way down, and keep your own people from selling you out. The final job is to steal the Crown Ledger, the book of every debt in the realm.

### Lore
**The world.** Varrow is a canal city that grew rich on trade and debt. It is ruled in practice by the Counting House, a council of merchant princes who lend money to everyone, the crown included. All those debts are written in one heavily guarded book, the Crown Ledger. Whoever holds it holds the kingdom by the throat.

**Your place in it.** Twenty years ago the old Thieves' Guild was crushed by the Watch and its leaders hanged. You were a child runner for the last guildmaster. Now grown, you have found the guild's old hideout: the bone-lined catacombs under the drowned chapel of Saint Merrow, sealed and forgotten. You mean to rebuild the guild, and this time beat the Counting House at its own game.

**Powers in play.**
- **The Counting House** is the merchant princes. They are rich, paranoid, and the owners of the Ledger.
- **The City Watch** is the Counting House's enforcers. Suspicion is how much they think a guild has returned.
- **The Gilt Hands** are a rival crew that grew up in the guild's absence. They want your catacombs, or your head.

**Why the base exists.** Thieves need a place the law cannot see: to plan, train, store loot, and hide people. The catacombs connect under half the city, so they are perfect. There is no shop front. The secret is the tunnels themselves, entered through hidden doors in cellars, sewers and crypts.

**Why each visitor comes.**
- **Fences** come to buy stolen goods. They are your main income. Each one has to be shown a way in.
- **Recruits** come because word has spread that the guild is back. Some are honest. Some are plants.
- **Informants** come to sell news about Watch patrols, Counting House shipments and rival plans.
- **Rival spies** from the Gilt Hands come disguised as recruits or fences, to learn your layout.
- **City Watch raids** come when Suspicion gets high enough. They are an armed search, not a visit.

### Player fantasy
You are the smartest person in a city that thinks you do not exist. You build a hidden machine of crooks, each with a job, and you watch them run heists while the rich go about their day overhead. It is the thrill of a perfect plan, with the nagging worry that someone in your own house might talk.

### Core game loop
Dig and build to expand the catacombs. Staff run heists through operations, bringing back loot, which fences turn into coin. Every heist raises Watch Suspicion. Every visitor is a chance to grow (new recruits, better tips) and a risk (a spy, a turncoat). Keeping your crew fed, rested and paid keeps their Loyalty high. Low Loyalty creates turncoats who tip off the Watch.

```mermaid
flowchart LR
    A[Dig and build catacomb rooms] --> B[Crew work the rooms]
    B --> C[Plan and run heists]
    C --> D[Loot comes in]
    D --> E[Fences buy loot for coin]
    C --> F[Watch Suspicion rises]
    F --> G[Spies and raids arrive]
    G --> H[Build security and lie low]
    E --> I[Pay crew to keep Loyalty]
    I --> A
    H --> A
```

### Pressure and escalation (first 60 minutes)
Suspicion starts at zero and falls slowly over time when you lie low. The first heists around minute 10 bump it. Informants appear around minute 15 and can lower it by tipping you off. The first rival spy turns up around minute 25. If Suspicion passes 60, the Watch sends a search party. Around minute 45, a big-score heist is offered that could double your coin or double your Suspicion. Loyalty runs alongside: it is the existing Morale need renamed, and it drops when pay is late or friends are caught.

```mermaid
xychart-beta
    title "Undercroft Watch Suspicion in the first hour"
    x-axis "Minutes" [0, 10, 20, 30, 40, 50, 60]
    y-axis "Suspicion" 0 --> 100
    line [0, 10, 18, 35, 30, 55, 65]
```

### Rooms
| Room | Generic role | What it does |
|---|---|---|
| The Guildmaster's Table | Command room | Your planning table, where the guild is run. If a raid reaches it, the guild falls. |
| Bone Bunks | Barracks | Crew sleep in old burial niches. |
| Cellar Kitchen | Mess | Stolen bread and cheap stew. Uses supplies. |
| Lamp Cistern | Power | An oil cistern feeding the lamps and the mechanisms of hidden doors. |
| Fence's Hoard | Storage | Holds loot until fences buy it. More space means you can wait for better prices. |
| Cartographer's Crypt | Research | Mapmakers and lockpick-smiths work out new tricks, routes and tools. |
| Watchers' Nook | Security | Lookouts and peepholes. Spots disguised spies and gives early warning of raids. |
| The Long Table | Operations | Heist planning room, where crews are sent out to jobs across the city. |

### Staff roles
- **Runners** dig, build, haul, clean, and carry messages.
- **Tinkers** do research: lockpicks, maps, disguises.
- **Lookouts** do security: spot spies, guard hidden doors, slow raids.
- **Cutpurses** run the heists out in the city (operations).
- **Fixers** are an optional fifth role, added later. They handle visitors, vetting recruits and haggling with fences.

### Visitors
| Who | Why they come | What you gain | What you risk |
|---|---|---|---|
| Fences | To buy stolen goods | Coin, the guild's main income | Each fence knows a way in. If one is caught, Suspicion rises. |
| Recruits | To join the returned guild | New staff without a hiring fee | Some are Watch plants or rival spies |
| Informants | To sell news for coin | Lower Suspicion, warnings of raids, heist tips | Some sell your secrets the other way too |
| Rival spies | Gilt Hands want your layout and plans | Caught spies can be turned into double agents | If they leave unseen, the rivals sabotage your next heist |
| City Watch raids | Suspicion crossed the line | Lookouts who stop a raid lower Suspicion | Captured crew, lost loot, and losing if the raid reaches the Table |

### Win and lose
- **Win:** steal the Crown Ledger. Build the final-tier Vault Rehearsal Hall, a full-size copy of the Counting House vault. Train your best crew in it, then run the great heist as a multi-stage operation.
- **Lose:** a Watch raid reaches the Guildmaster's Table, or the guild is broke for too long and the crew walk out.

### Art style
The palette is wet slate `#2A2F36`, soot black `#1A1A1F`, old brick red `#8A3B2E`, verdigris `#4F8A7B` (keeping a touch of the original teal), and candle gold `#E0A84A` for interactive items. Watch raids bring a cold lantern white-blue `#CFE3F0`. Materials are damp vaulted brick, bone niches, dripping wax, rope, canvas and rough timber. Lighting is small warm candle pools in a dark, damp space. When the Watch arrives, cold blue light sweeps through the tunnels, so a raid is readable at a glance. Your crew are low, hooded, rounded shapes. The Watch are tall and straight, with plumed helmets and long pikes.

### Example 10-minute moment
Suspicion is at 40 after you robbed a silk merchant's barge. Two visitors arrive at the crypt door: a fence offering a good price for the silk, and a young recruit with excellent lockpicks. You let the fence in, and coin flows. You send the recruit through the Watchers' Nook first. Your lookout spots a Gilt Hands tattoo, so you turn the spy into a double agent who will feed false plans back to the rivals. Meanwhile one of your cutpurses, unpaid for two days, has low Loyalty. A small warning icon flickers over her head. You pay the crew and add a second Cellar Kitchen. Her Loyalty steadies just as an informant arrives to warn that the Watch is sweeping the east sewers. You seal that hidden door for the night.

### Impact on Milestones 2 and 3
- **Digging and rooms:** no rule changes at all. Rename the rooms and reskin. Optionally, a later "hidden door" room type controls where visitors can enter.
- **Staff and jobs:** the four roles map one-to-one (Worker to Runner, Scientist to Tinker, Guard to Lookout, Operative to Cutpurse). **Loyalty is the existing Morale need** with one extra rule: very low Morale means the person may inform on you instead of only quitting. That is a small addition.
- Suspicion is the brief's Heat with a new name, and the brief's "visitor sees secret rooms" rule becomes "an untrusted visitor learns your layout". Almost all existing design carries over.

### Future expansion
1. **New districts:** each one is a new map under a different part of the city, such as the docks, the noble quarter or the old plague ward. Each has its own visitors and rock (sewer brick, marble crypts, flooded tunnels).
2. **Higher tiers:** forgers, poison-makers and a smuggling canal room for boats.
3. **New factions:** a beggars' brotherhood, a smugglers' league and a corrupt Watch captain who can be bribed, all handled through operations.
4. **Endless mode:** keep the guild alive for as long as possible as the Watch grows stronger.
5. **Sandbox mode:** no Watch, free building.
6. **Campaign:** a series of districts building up to the Ledger heist, told through text-and-portrait briefings (no cutscenes).

### Risks
- Two pressures (Suspicion and Loyalty) are more for a first-time player to read. Loyalty must stay simple: one bar per person, shown only when it gets low.
- Thieves are less obviously "mighty" than a sorcerer. The fantasy has to come from cleverness and scale, not power. The heist operations need to feel exciting even though they happen off the map, through good text and reward moments.

**Art plate:** An isometric cutaway of candle-lit brick catacombs beneath a canal city, in wet slate, verdigris and candle gold (`#E0A84A`), with hooded thieves planning around a map-covered table while a cold blue Watch lantern glows at a far tunnel mouth, in a tense, sly mood.

---

## 3. The Lantern Oath

### Elevator pitch
You are the keeper of a disgraced order of monster-hunters. You run their hidden reliquary beneath a ruined abbey, where captured horrors are studied and dangerous relics are sealed away. The deeper you study the dark, the more its corruption seeps into your halls. Your goal is to banish the ancient thing sleeping under the abbey before it wakes.

### Lore
**The world.** The Vale of Ysolde is farmland and forest, haunted by things that crawl out at night. The official Cinder Church preaches that monsters are punishment for sin and should be prayed away. The Lantern Oath disagreed. Its hunters went out with lanterns and silver and actually killed the things. The Church declared the Oath heretical and burned its abbey.

**Your place in it.** You are the last Keeper of the Oath. The ruined abbey of Saint Ysolde still stands above, burned and empty. Beneath it are the old reliquary vaults, where the Oath kept what it could not destroy. You have reopened them. Hunters still swear the Oath, and people still need them.

**Powers in play.**
- **The Cinder Church** is the official faith. It is hostile to you but not openly violent, and its inquisitors watch for heresy.
- **The Hollow King** is an ancient being sealed under the abbey. Every monster in the vale is drawn to it. Its influence is the Taint.
- **The Ashen Choir** is a cult that worships the Hollow King and wants it freed.

**Why the base exists.** Monsters cannot always be killed in the field. Some must be caged and studied, so their weaknesses can be learned and turned into weapons and wards. The reliquary is part prison, part workshop, part hospital. It is hidden because the Church would burn it.

**Why each visitor comes.**
- **Petitioners** are villagers and lords who come in secret to beg the Oath for help against a monster. They bring payment and a contract.
- **Wounded hunters** come back from the field needing care.
- **Caged horrors** are not guests. Your hunters bring them in alive for study.
- **Cultists** of the Ashen Choir come disguised as petitioners or wounded travellers, to sabotage the cages.

### Player fantasy
You are the guardian standing between ordinary people and the dark. You keep terrible things in the basement so the world can sleep. It is the satisfaction of a well-run fortress of light, and the creeping fear of what is behind the bars.

### Core game loop
Dig and build to expand the reliquary. Take contracts from petitioners and send hunters out on them. Hunters bring back pay, relics and sometimes live horrors. Studying horrors and relics gives the best research but raises Taint. Taint must be cleansed with light, rest and wards, or it corrupts rooms and staff.

```mermaid
flowchart LR
    A[Dig and build reliquary rooms] --> B[Staff work the rooms]
    B --> C[Petitioners bring contracts]
    C --> D[Send hunters on hunts]
    D --> E[Pay, relics and caged horrors return]
    E --> F[Study horrors for research]
    F --> G[Taint rises]
    G --> H[Cleanse with lanterns and wards]
    H --> A
    G --> I[Cultists and breakouts]
    I --> H
```

### Pressure and escalation (first 60 minutes)
Taint starts at zero. It rises a little from every relic stored, more from every horror caged, and from wounded hunters who bring it back in their wounds. Lantern rooms and the Chapel of Embers pull it down. The first cultist appears around minute 20. Around minute 35, Taint above 50 starts creeping purple veins across rooms, which slow work. The first breakout attempt comes around minute 45.

```mermaid
xychart-beta
    title "Lantern Oath Taint in the first hour"
    x-axis "Minutes" [0, 10, 20, 30, 40, 50, 60]
    y-axis "Taint" 0 --> 100
    line [0, 5, 20, 28, 45, 40, 62]
```

### Rooms
| Room | Generic role | What it does |
|---|---|---|
| The Keeper's Vigil | Command room | Your seat, and the oath-lantern that must never go out. If a horror or the Choir reaches it, you lose. |
| Hunter's Cloister | Barracks | Hunters and staff sleep and pray. Rest also sheds a little Taint. |
| Refectory | Mess | Plain food for plain folk. Uses supplies. |
| Lantern Forge | Power | Burns holy oil to light every lantern. Light holds Taint back. |
| Ossuary Store | Storage | Supplies and stored relics. Relics add Taint. |
| Bestiary Cells | Research | Caged horrors are studied here. Best research, highest Taint. |
| Warding Hall | Security | Wardens keep watch on the cells and check visitors. |
| Contract Chapter | Operations | Petitions are heard and hunts are sent out from here. |

### Staff roles
- **Lay Brothers** dig, build, haul, clean and tend lanterns.
- **Lorekeepers** study horrors and relics (research).
- **Wardens** guard the cells and screen visitors (security).
- **Hunters** go on contracts out in the vale (operations).
- **Sisters of Mending** are a later fifth role. They heal wounded hunters and cleanse Taint from people.

### Visitors
| Who | Why they come | What you gain | What you risk |
|---|---|---|---|
| Petitioners | Desperate for help against a monster | Funds and contracts to send hunters on | Some are cultists in disguise |
| Wounded hunters | Need care after a hunt | Veteran staff once healed | They carry Taint, and may turn if left untreated |
| Caged horrors | Brought in by your hunters | The best research in the game | Taint, and breakouts if guards or lights fail |
| Cultists | Sent by the Ashen Choir to free horrors | Caught cultists reveal Choir plans | Sabotaged lanterns, opened cells, sudden Taint spikes |

### Win and lose
- **Win:** banish the Hollow King. Build the final-tier Lantern Nave directly over its prison, gather the seven needed relics, and perform the banishing rite while the Choir throws everything at you.
- **Lose:** Taint reaches 100 and the Hollow King wakes, or a horror or cultist reaches the Keeper's Vigil and puts out the oath-lantern.

### Art style
The palette is abbey stone grey `#4A4A52`, deep night `#12131A`, bone white `#E6DFCF`, lantern flame `#F2B33D` for light and anything clickable, and taint violet `#5B2A6E`. Materials are pale cut stone, carved bone, iron cages, candle wax and old tapestries. Lighting is warm lantern circles that literally push back the dark. Taint shows as violet veins crawling along floors and walls outside the light, so the danger is readable at a glance. Staff are tall robed shapes carrying lanterns. Horrors are low, spiky and asymmetric, so they never look like staff.

### Example 10-minute moment
A village reeve arrives begging help against a marsh-thing that drags off sheep. You accept and send two hunters. They return with a live drowned-hound and one of them badly wounded. You cage the hound in the Bestiary Cells and your Lorekeepers start study right away, which unlocks silver nets after a few minutes. But Taint jumps from 25 to 40, and violet veins start creeping out of the cells toward the Refectory. You build a second Lantern Forge to light the corridor and put the wounded hunter to rest in the Cloister. Then a quiet petitioner asks to pray near the cells. Your Warden stops her and finds Choir ash on her hands.

### Impact on Milestones 2 and 3
- **Digging and rooms:** rename and reskin. One new idea: **light**, where each lantern room lights an area around it. That is a simple radius check on the grid, but it is new work. Taint spreading across tiles can wait until a later milestone; at first it can be one base-wide number.
- **Staff and jobs:** the four roles map one-to-one (Worker to Lay Brother, Scientist to Lorekeeper, Guard to Warden, Operative to Hunter). One extra job, "tend lanterns", fits into the existing job system.

### Future expansion
1. **New regions:** a frozen mountain priory, a plague city's crypts and a drowned coastal chapel, each with new horrors.
2. **Higher tiers:** an alchemy hall, a relic armoury and a scriptorium that turns research into wards.
3. **New powers:** a rival hunter order and a reformist branch of the Church who might become allies through operations.
4. **Endless mode:** the Hollow King cannot be banished. Hold the line for as long as you can.
5. **Sandbox mode:** no Taint, free building.
6. **Campaign:** the Oath reclaiming its old reliquaries one by one across the vale, told through illuminated-manuscript text panels.

### Risks
- A solemn, gothic tone is harder to keep fun over many hours. It needs small warm moments (grateful petitioners, hunters returning) to balance the dread.
- Horror breakouts pull toward combat. They must resolve automatically through guards, light and cages, never through player-controlled fighting.
- Light and spreading Taint add new map logic beyond the current plan.

**Art plate:** An isometric cutaway of pale stone vaults under a burned abbey, where warm lantern-flame circles (`#F2B33D`) hold back creeping taint-violet veins around iron cages of spiky horrors, as robed keepers carry lanterns through bone-white halls, in a solemn, eerie mood.

---

## 4. Deepward

### Elevator pitch
Your clan of miners has been exiled from the great mountain holds. The only way left is down. Dig a new home in the deep rock, trade with surface caravans, and take in refugees. But every blast and every forge-hammer echoes into the dark, and something down there is waking. Your goal is to reach the bottom and seal the Undergate before it opens.

### Lore
**The world.** The Upper Holds are a federation of mountain clans who grew rich on ore and stone. They have strict laws about how deep anyone may dig, because of the old stories: far below lies the Undergate, a door between the world and something vast and hungry.

**Your place in it.** Your clan broke the depth law, or was blamed for a collapse that killed hundreds. Either way, you were exiled and given one thing: an old abandoned shaft at the edge of the mountains, the Deepward. You are the clan's new Hearth-keeper. You will build a home here, prove your worth, and maybe find out the truth about the Undergate.

**Powers in play.**
- **The Upper Holds** are the clans that exiled you. They still trade with you through caravans because your ore is good.
- **The Ashen Academy** is a college of surface scholars obsessed with the deep. Rich, curious and reckless.
- **The Deep** is what lies below: crawling creatures, stone-hungry worms and the slow stirring behind the Undergate. Its awareness of you is the Wakening.

**Why the base exists.** It is your home and your only chance. Exiles cannot live in the Holds, and the surface is bare mountain. Down is shelter, ore and the truth.

**Why each visitor comes.**
- **Caravans** come from the Upper Holds to trade food and tools for your ore. Exile does not stop business.
- **Refugees** are people from other collapsed or failing holds, looking for anywhere that will take them.
- **Scholars** from the Ashen Academy pay well to study the deep layers you uncover.
- **Creatures from below** break through your dig faces when the Wakening gets high.

### Player fantasy
You are a frontier builder, leading a hardy people into the unknown. The joy is in the digging itself: every new layer brings new ore, new wonders and new danger. It is the pull of "just one more tunnel", knowing the next one might be too far.

### Core game loop
Dig and build, going deeper. Each depth band (zones further from the entrance) has richer ore and stranger rock. Ore buys food and tools from caravans. Refugees join your workforce. Scholars pay for research access. Digging, blasting and forges raise the Wakening. High Wakening brings creatures from below. Wards and quiet periods lower it.

```mermaid
flowchart LR
    A[Dig deeper into new bands] --> B[Find richer ore and relics]
    B --> C[Trade ore with caravans]
    C --> D[Food and tools]
    D --> E[Feed refugees who join as staff]
    E --> A
    A --> F[Noise raises Wakening]
    F --> G[Creatures break through]
    G --> H[Build wards and go quiet]
    H --> A
    B --> I[Scholars pay to study]
    I --> J[Research toward the Ward Seal]
```

### Pressure and escalation (first 60 minutes)
Wakening rises with every tile dug (more in deeper bands) and every working forge. It falls slowly when the hold is quiet. The first caravan comes around minute 8 and the first refugees around minute 15. The first small creature breaks through a deep dig face around minute 25. You learn that deep digging is risky. Around minute 50, a scholar asks you to open a sealed vault in the third band, which pays a fortune and spikes Wakening.

```mermaid
xychart-beta
    title "Deepward Wakening in the first hour"
    x-axis "Minutes" [0, 10, 20, 30, 40, 50, 60]
    y-axis "Wakening" 0 --> 100
    line [0, 12, 25, 35, 32, 58, 66]
```

### Rooms
| Room | Generic role | What it does |
|---|---|---|
| The Hearth | Command room | The clan fire, the heart of the hold. If creatures reach it or it goes cold, you lose. |
| Bunk Galleries | Barracks | Bunks carved into the rock walls. |
| Long Hall | Mess | The clan eats together. Uses supplies. Shared meals lift morale. |
| Steamwell | Power | Hot springs piped to drive bellows, lifts and forges. Noisy. |
| Ore Bins | Storage | Stockpiles ore and goods for the caravans. |
| Rune Study | Research | Scholars and runesmiths decode what the deep reveals. |
| Gate Watch | Security | Guards with crossbows and bells, posted at dig faces and the main shaft. |
| Caravan Lift | Operations | Trade runs, scouting trips and salvage expeditions to old holds leave from here. |

### Staff roles
- **Delvers** dig, build, haul and clean. They are the heart of the clan.
- **Runesmiths** do research, reading old carvings and making wards.
- **Bellwardens** are guards who watch the dig faces and raise the alarm.
- **Wayfarers** run trade and salvage operations on the surface and in old holds.
- **Hearthkeepers** are a later fifth role: cooks and healers who keep spirits up.

### Visitors
| Who | Why they come | What you gain | What you risk |
|---|---|---|---|
| Caravans | Trade ore for food and tools | Food, tools, sometimes rare goods | They need a safe route in. Losing one angers the Holds. |
| Refugees | Fleeing other failed holds | Free workers | More mouths to feed, and some carry sickness |
| Scholars | Study the deep layers you uncover | Research and funds | They wander toward the deepest digs and wake things |
| Creatures from below | Woken by your noise | Rare materials when driven off | Damaged rooms, hurt staff, losing if they reach the Hearth |

### Win and lose
- **Win:** seal the Undergate. Dig to the deepest band, find the gate, and build the final-tier Ward Seal around it while the Deep throws everything it has at you.
- **Lose:** creatures reach the Hearth, or the Hearth goes cold (no food and no funds for too long).

### Art style
The palette is iron black `#1C1C1E`, ochre stone `#8C6A43`, moss green `#5E7B4A`, rune blue `#3FA7C9` for wards and magic, and hearth orange `#E8782A` for interactive items and fire. Materials are rough-hewn ochre stone, iron rails, timber props and glowing carved runes. Lighting is warm hearth and forge orange near the entrance, fading to cold rune-blue glows in deeper bands, so depth reads as colour. Delvers are short and broad with lamps on their helmets. Creatures from below are long, low and many-legged, unlike any staff shape.

### Example 10-minute moment
Your Delvers break into the second band and find a rich silver vein. Wakening is at 30. A caravan is on its way, so you rush the silver to the Ore Bins and trade it for a full winter of food. A family of twelve refugees arrives the same minute. You take them in, which doubles your workforce but stretches the Long Hall. You need a bigger one. You set them to digging toward the silver, but each tile pushes Wakening up. At 45 a bell rings at the far face: something is scratching on the other side of the rock. You pull the Delvers back, post two Bellwardens and have a Runesmith carve a ward. The scratching stops. For now.

### Impact on Milestones 2 and 3
- **Digging and rooms:** medium change. The map needs **depth bands**: regions of the flat grid that count as "deeper" the further they are from the entrance. This is not real vertical levels, which would be a big change. Each band has its own rock and ore. Digging needs to add a noise value. Both are new rules on the existing dig system.
- **Staff and jobs:** the four roles map one-to-one (Worker to Delver, Scientist to Runesmith, Guard to Bellwarden, Operative to Wayfarer). Refugees as free staff need a "join" rule in hiring.

### Future expansion
1. **New mountains:** volcanic holds, frozen holds and holds flooded by an underground sea, each with different bands and creatures.
2. **Higher tiers:** mine-cart rail lines, a great forge and a lift between distant parts of the hold.
3. **New powers:** a second exiled clan who can be a friend or a rival through operations, and a deep-dwelling people who can be traded with.
4. **Endless mode:** the deepest band never ends. How far can you go?
5. **Sandbox mode:** no Wakening, free digging.
6. **Campaign:** the clan's journey from shaft to shaft, earning its way back toward the Holds, told through clan-saga text panels.

### Risks
- Depth bands and noise change the digging system, which is the milestone you are about to prove fun. It adds risk at the worst time.
- The feel is closer to colony-survival games than to "secret lair" games. That is not bad, but it moves away from the "clever secret empire" feeling in your brief.
- There is no real villain to outwit, only a slow-waking force. Some players will miss the cat-and-mouse.

**Art plate:** An isometric cutaway of a stepped mining hold descending through ochre stone, with warm hearth-orange (`#E8782A`) forges and bunks near the top fading into cold rune-blue (`#3FA7C9`) carvings at the deepest dig face, where broad-shouldered miners with helmet lamps pause at a scratching sound, in a mood of hardy wonder and creeping dread.

---

## 5. The Undermarket

### Elevator pitch
You are the Broker. You run the one place in a war-torn land where every faction can meet without bloodshed: a hidden market and embassy carved into the roots of an old city. Host envoys, keep their customs, catch the assassins, and pay down the debt you inherited. If you can keep the peace long enough, you can host the Great Accord and end the war.

### Lore
**The world.** The Shattered Crown is a land of rival houses fighting over the corpse of a fallen empire. Every house trades, plots and makes deals, but they cannot meet in the open without someone getting stabbed. So for two centuries they have met in the Undermarket, a neutral ground under the ruins of the old capital, guarded by ancient law.

**Your place in it.** The last Broker died suddenly, leaving the Undermarket half-collapsed and deeply in debt. You were their heir or apprentice and inherited both. Your job is to make the halls grand enough to draw the great houses back, keep each guest happy and safe, and never, ever let blood be spilled on neutral ground.

**Powers in play.**
- **House Veyl** are spice lords from the southern coast. Proud, rich and easily insulted.
- **The Iron Synod** is a council of war-smiths and mercenaries. Blunt and suspicious.
- **The Moth Court** are pale night-folk from the eastern forests. Elegant, secretive and dangerous.
- **The Lenders of the First Seal** are the bankers who funded the Undermarket's founding. They hold your debt.

**Why the base exists.** Neutral ground has to be hidden and controlled, or one house would simply seize it. It is underground because the old law says so, and because no army can march into it.

**Why each visitor comes.**
- **Envoys** come from each house to trade, negotiate and spy. They pay fees and expect rooms that suit their customs.
- **Assassins** come hired by rival houses, to kill envoys on your ground and blame the Broker.
- **Debt-collectors** from the Lenders of the First Seal come to collect what you owe, in coin or in favours.

### Player fantasy
You are the calm centre of a storm, a host so skilled that sworn enemies drink at your table. The pleasure is in reading people, building the perfect hall for each guest, and quietly removing the knife before anyone sees it.

### Core game loop
Dig and build guest halls and market rooms. Envoys arrive, use your rooms and pay fees. Each house has likes and dislikes (the Moth Court hates bright light, House Veyl demands luxury). Unhappy envoys, or envoys from feuding houses meeting in the same corridor, lower the Truce. Assassins target envoys. Staff run security, hospitality and operations that smooth relations and gather secrets.

```mermaid
flowchart LR
    A[Dig and build guest halls] --> B[Envoys arrive and pay fees]
    B --> C[Meet their customs and keep them apart]
    C --> D[Truce holds and fees grow]
    B --> E[Feuds and insults lower Truce]
    E --> F[Assassins strike]
    F --> G[Guards and hosts step in]
    G --> A
    D --> H[Pay down the debt]
    H --> A
    D --> I[Operations trade secrets between houses]
```

### Pressure and escalation (first 60 minutes)
Truce starts at a calm 80 out of 100 and goes **down**, the opposite of the other meters. The first envoy arrives around minute 5, and a second, rival house around minute 15. Bumping into each other in a shared corridor costs Truce. The first debt-collector arrives around minute 20. The first assassin comes around minute 30. Around minute 50, a third house arrives demanding a feast, which will either raise Truce sharply or crash it.

```mermaid
xychart-beta
    title "Undermarket Truce in the first hour"
    x-axis "Minutes" [0, 10, 20, 30, 40, 50, 60]
    y-axis "Truce" 0 --> 100
    line [80, 75, 62, 50, 58, 42, 55]
```

### Rooms
| Room | Generic role | What it does |
|---|---|---|
| The Broker's Seat | Command room | Your court and office. If blood is spilled here, you lose. |
| Servants' Warren | Barracks | Staff sleep. Kept apart from guest halls. |
| Common Kitchens | Mess | Feeds staff and supplies guest feasts. |
| Rootfire Furnace | Power | Burns ancient root-wood to warm and light the halls. |
| Bonded Vaults | Storage | Holds goods, gifts and the market's stock. |
| House of Records | Research | Scribes study old treaties and customs to unlock better halls and rules. |
| Peacekeepers' Post | Security | Searches guests for weapons and watches for assassins. |
| Whispering Gallery | Operations | Agents carry messages, secrets and favours between houses. |
| Guest Halls (one per house) | New: hospitality | Suites built to each house's taste. |

### Staff roles
- **Porters** dig, build, haul and clean.
- **Scribes** research treaties, customs and room upgrades.
- **Peacekeepers** search guests and stop assassins (security).
- **Go-betweens** run operations between houses.
- **Hosts** are a fifth role, needed from the start: they attend envoys and keep them happy.

### Visitors
| Who | Why they come | What you gain | What you risk |
|---|---|---|---|
| Envoys | To trade, negotiate and spy on neutral ground | Fees, goods and favours | Insults or rival encounters lower Truce |
| Assassins | Hired to kill envoys and blame you | Caught assassins reveal who hired them, which is a valuable secret | A dead envoy crashes Truce |
| Debt-collectors | Collecting the inherited debt | Paying them unlocks better loans and halls | Failing to pay means seized rooms or forced favours |

### Win and lose
- **Win:** host the Great Accord. Build the final-tier Accord Hall, bring every house's envoy here at once, and keep the peace through the whole signing.
- **Lose:** blood is spilled in the Broker's Seat, Truce falls to zero and the houses go to war in your halls, or the Lenders foreclose on unpaid debt.

### Art style
The palette is root brown `#3B2A22`, deep teal `#1F4A4F`, silk crimson `#9E2B3A`, candle gold `#E6B04E` for interactive items, and moth silver `#BFC3C9`. Each house adds its own accent colour to its guest halls. Materials are carved root-wood, hanging silks, brass lanterns, rugs and old marble. Lighting is warm and inviting in guest halls and dim in servant corridors. When Truce drops, the light shifts subtly redder. Each house has a strong, unique silhouette: Veyl in wide robes and tall hats, Synod in square armour, the Moth Court thin and cloaked. That way you can see a dangerous meeting coming from across the map.

### Example 10-minute moment
A House Veyl envoy is happily trading spice in your silk-hung guest hall. Then the Iron Synod arrives early. Their only route to their quarters passes Veyl's door, and the two houses are feuding. You quickly have Porters dig a second corridor while a Host delays the Synod envoy with wine in the Common Kitchens. Truce dips from 70 to 63 and holds. Meanwhile a Peacekeeper searching a Synod servant finds a hidden blade. It is an assassin, hired by the Moth Court. You now hold a secret worth a fortune. Do you sell it to the Synod, which costs Truce with the Moth Court but pays off your next debt-collector, or keep it for later?

### Impact on Milestones 2 and 3
- **Digging and rooms:** medium. Guest halls need per-house preferences (light, size, distance from rivals). Room layout matters more because of who passes whom. That is a new path rule.
- **Staff and jobs:** large. Envoys are a second kind of person with needs, routes and moods, which is close to building the visitor system (Milestone 6) early. A fifth staff role, Host, is needed from the start.
- This pitch pulls the hardest feature forward in the build order, which works against your kill condition (prove building is fun first).

### Future expansion
1. **New houses:** sea raiders, a priestly theocracy and a merchant republic, each with new customs and guest halls.
2. **New venues:** a floating market in sea caves, a mountain embassy and a desert oasis vault.
3. **Higher tiers:** gambling halls, auction houses and a hall of oaths that locks in temporary peace.
4. **Endless mode:** the war never ends. Keep the market running and the coffers full.
5. **Sandbox mode:** no feuds, free building.
6. **Campaign:** the Broker's rise from a debt-ridden hall to the Great Accord across several venues, told in letter-style text panels.

### Risks
- **This is the furthest from your original brief.** It is about hosting, not about running a secret empire. Exciting, but a different game.
- It needs visitor behaviour early, which your build order deliberately puts late (Milestone 6).
- Social tension is harder to read on screen than a raid. Players may not see why Truce dropped without a lot of UI work.
- This is the highest build effort of the five.

**Art plate:** An isometric cutaway of a hidden market carved into giant tree roots, with silk-hung guest halls in crimson, teal and candle gold (`#E6B04E`), where envoys from three houses with very different silhouettes pass each other in a narrow corridor while a hooded figure lurks behind a pillar, in a mood of warm intrigue with knives underneath.

---

## Recommendation: The Undercroft

I recommend **The Undercroft**. Here is why, in plain terms.

1. **It keeps almost everything you have already designed.** Watch Suspicion *is* Heat with a new name. "A visitor who learns too much" *is* the brief's "visitor who sees secret rooms." The four staff roles map one-to-one. Loyalty is the Morale need with one extra rule. Milestones 2 and 3 need no rule changes at all, only new names and art. No other pitch is this cheap to switch to.
2. **It protects your kill condition.** Your brief says: if digging, rooms and staff are not fun by the end of Milestone 3, rethink. The Undercroft adds nothing to those milestones, so you test the same question you planned to test. Deepward and the Undermarket would change the very systems you are trying to prove.
3. **It is the most original strong fit.** A criminal network hiding under a living city is rare in base-builders and nothing like an evil lord's lair. It avoids the Dungeon Keeper comparison that Gloomhold invites.
4. **It delivers the feeling your brief asks for:** *"a clever, secret empire humming under everyone's feet."* That is word for word what a thieves' guild under a merchant city is. Every visitor has a natural reason to come down, so you lose nothing by dropping the cover front.
5. **It keeps your palette.** Charcoal, dark navy, teal and warm amber become slate, soot, verdigris and candle gold. The mood carries over almost unchanged.

The trade-off I am accepting: thieves feel less powerful than a sorcerer or a monster-hunter order. The heists happen off the map, so they need good writing and satisfying payoff moments. Loyalty also adds a second meter. I would keep it hidden until a person's Loyalty is actually low.

**Runner-up:** The Lantern Oath, if you want something more atmospheric and heroic and are willing to add light and spreading corruption to the map.

**This is your call.** If one of the other four excites you more, that excitement matters. You will be living with this theme for a long time.

**We'll know this was right if:** by the end of Milestone 3, a playtester can describe the game as "running a secret thieves' guild under a city" without being told. No Milestone 2 or 3 rule had to change for the theme. And the first Watch raid in Milestone 6 feels like the natural payoff of everything before it.

## What changes in the brief (if you choose The Undercroft)

- **Pitch:** replace with "Rebuild a broken thieves' guild in the forgotten catacombs under a rich merchant city, growing it from one crypt into a hidden empire without the City Watch finding the way down." *(provisional)*
- **Original identity line:** retro-futuristic HQ becomes fantasy catacomb guild hall. The "do not copy" rule is unchanged.
- **Hooks:** remove the "boring public cover front". Visitors now come down through hidden doors, each with an in-world reason (fences, recruits, informants, rival spies, Watch raids). **Heat is renamed Watch Suspicion.** Add Loyalty (built on the Morale need): disloyal crew may inform on you.
- **Look:** replace the atomic-age description with damp vaulted brick, bone niches, candlelight and rope. The palette moves from charcoal, navy, teal and amber to slate `#2A2F36`, soot `#1A1A1F`, verdigris `#4F8A7B`, brick `#8A3B2E` and candle gold `#E0A84A`, with cold blue `#CFE3F0` reserved for the Watch.
- **First minute:** "a small entry cavern under the cover building, a Command Center and three workers" becomes "a single sealed crypt under the drowned chapel, the Guildmaster's Table and three Runners."
- **Challenge:** "Heat rises" becomes "Watch Suspicion rises". Add "low Loyalty creates turncoats".
- **Room names:** Command Center to Guildmaster's Table, Barracks to Bone Bunks, Mess Hall to Cellar Kitchen, Generator Room to Lamp Cistern, Storage to Fence's Hoard, Laboratory to Cartographer's Crypt, Security Office to Watchers' Nook, Operations Room to The Long Table. **Remove the Cover Front lobby.** It can be replaced later by hidden-door entrances.
- **Staff names:** Worker to Runner, Scientist to Tinker, Guard to Lookout, Operative to Cutpurse.
- **Resources:** Funds come from fences and heists, not cover-front income. Power becomes lamp oil. Supplies, Intel and Heat (now Suspicion) keep their roles.
- **Goal:** Grand Project becomes stealing the Crown Ledger (final-tier Vault Rehearsal Hall plus the great heist operation).
- **Fail state:** exposure becomes a Watch raid reaching the Guildmaster's Table. Negative funds for too long stays.
- **Who it's for:** keep as written. "A clever, secret empire humming under everyone's feet" fits even better.
- **Unchanged:** controls, camera, view, build order, systems list, out-of-scope list, kill condition.
