# Knightcore: Game Design Document

> Draft 2 (2026-12-10), updated with the design interview answers. Built from the story files in `Developer Text Folder/`, which remain the source of truth for story and dialogue.
> Anything marked **[Proposed]** is a design suggestion that hasn't been confirmed. Gaps and contradictions are listed in [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md).
> Reference images: [Smalltowne sketch](reference/smalltowne_sketch.jpg), [UI reference](reference/ui_reference.png).

---

## 1. Pitch

**Knightcore** is a goofy, low-poly, **first-person** open-world RPG and life sim. HumbleHero wakes up in **Isekailand**, a fantasy kingdom where knights run on energy drinks, wizards store their mana in their balls, and everyone drives a beat-up Subaru. You hold down a crappy job, eat MagicBurger, smoke, drink, party at night and date. Then you choose your destiny: become a **Knight**, become a **Wizard**, or betray everyone as a **Witch** and summon the Lord of Darkness.

- **Tone:** crude, absurd, self-aware comedy. Dark moments are played for shock comedy, never for gore.
- **Camera:** first person, with your own arms and hands visible (holding a cigarette, a beer, a sword, casting a spell). In the car you sit inside and see the dashboard.
- **Feel:** a little arcade-y. Skyrim-like, but lighter and snappier, with enemies that ragdoll when you hit them.
- **Look:** low-poly PS2-era graphics with a 2004 World of Warcraft fantasy feel. The mouse cursor, a little knight's gauntlet, appears in menus, shops, dialogue and the orb.
- **Rendering (decided 2026-12-10):** **full resolution** (1280×720 base, scaling to the window size; image B in `reference/look_tests/`). **No PS1 shader**: normal, clean materials. The retro look comes from low-poly models and low-res textures. This can be switched to 640×360 later with one project setting.
- **Retro look (decided 2026-12-11, replaces the line above):** the 3D world and your arms render at 360 lines tall and are scaled up with blocky pixels (`GameSettings.RETRO_LINES`). The HUD, text and menus stay sharp. On by default; "Retro look" in Options turns it off. No wobbly vertices, colour banding or texture warping.
- **Art references (decided 2026-12-10, Phase 8):** low-poly with visible flat faces, detail in the textures. Proportions stay **WoW-chunky**; textures stay **clean** (no pixelation). Nights get deep purple and blue colours with fog (Phase 9). A grain and timestamp "2006 digital camera" look comes later, as a photo mode or optional filter. Characters and props come from **Meshy** (text to 3D, rigged and animated there).
- **First person and female body (decided 2026-12-11, before Phase 9):** first person shows **real arms only**: the real body's arms and hands in front of the camera, with the Meshy punch, slash and block animations and items in the real hand; looking down shows nothing. The **female body** is curvy and stylised, plain (a simple top and shorts are part of the body, no explicit parts), on the same Mixamo skeleton. About 60 Meshy credits: body, 3 female hairstyles, 3 female animations. Tessa, Rosie and about half the townsfolk use it now; the Witch transformation comes later.
- **Engine:** Godot 4.7, GDScript.

## 2. Design pillars

1. **Your life, your mess.** Food, vices, money and a job create a daily loop you can play straight or wreck.
2. **The car is home.** Driving between regions, crashing and stopping at gas stations is the open-world glue. Driving should feel fun and impactful, not realistic.
3. **Three ways to be a legend.** Knight, Wizard and Witch each change your abilities, your gear and what every region offers you.
4. **Dress for the job.** Gear changes your stats WoW-style, and your look. The same outfit system dresses every NPC.
5. **Systemic chaos.** Attack anyone, steal any car, and the Templars come for you. Unplanned nonsense is a feature.
6. **Hand-written characters.** All dialogue and dating is scripted by hand (no AI-generated dialogue), so every line sounds like the character.

## 3. Core loop

**Daily loop:**
Wake up at the tavern → eat or buy supplies (buffs) → take a job at the Job Center or go to class training → do quests and explore → evening: flirt, date, go out → sleep.

**Long-term loop:**
Earn silver → buy gear and better cars → learn lessons, spells and attacks → date more girls → progress your class story → reach your class ending.

You grow through lessons, spells, class attacks and gear (§5). **XP and levels come later, in a future milestone** (your decision, 2026-12-17; it was "no XP or levels" before): §35.

## 4. Player character

- **You always start as a man.** The only way to play as a woman is the Witch transformation (§14.3).
- **One base body for everyone** (one male body; plus the female body for the Witch). There are no body types, which saves a lot of clothing work.
- **Customisable at the start, with presets only (no sliders).** The options are:
  - Hair style and hair colour
  - Facial hair style and facial hair colour
  - Face
- You can re-customise later at Camelot Cuts in the City.
- Outfits are fully customisable through equipment (§5). Each piece is a separate model worn on top of the body.
- The same character system builds every NPC: a body plus an outfit preset. That's how Templars get different outfits in each region, and how townsfolk get varied (§13).
- Because the game is first person, you mostly see your **arms**. Your gloves, gauntlets, nails, rings and sleeves must show on the first-person arms. Your full body shows on the character screen, in mirrors and in cutscenes.

## 5. Stats, equipment and buffs (WoW-style)

### 5.1 Stats

| Stat | What it does |
|---|---|
| **Health** | Maximum hit points |
| **Strength** | Melee damage |
| **Stamina** | Maximum Energy and Health (changed 2026-12-15, §23), Energy regeneration, damage reduction |
| **Intelligence** | Maximum Mana, Mana regeneration, spell damage |
| **Charisma** | Flirting and dialogue |
| **Corruption** | Dark magic, and **manipulation**: a social interaction a bit like flirting, but sinister |

How much each stat point adds gets tuned during playtesting. Starting values (approved 2026-12-10): each Stamina point gives +10 max Energy, +1/s Energy regeneration and 1% less damage taken (up to 60%); each Intelligence point gives +10 max Mana, +0.5/s Mana regeneration and +5% spell damage; each Strength point gives +5% melee damage.

**Starting stats:** Health 100, every other stat 0. You grow through gear and buffs. Base regeneration: Energy 15/s (starting 1 second after you last used it), Mana 5/s, Health none.

**Resource bars:**
- **Energy**, starting at **200**: sprinting, blocking and attacks.
- **Mana**, starting at **150**: spells.
- **Health:** hit points, from the Health stat.

Final value = base value + the sum of your equipped gear's modifiers + any active buffs.

### 5.2 Equipment slots

| Slot | Who can wear it | Style |
|---|---|---|
| Helmet / hat | Class-locked: Knight helmet, Wizard hat, Witch hat | Fantasy |
| Hands | Class-locked: Knight gauntlets, Wizard rings, Witch nails | Fantasy |
| Chestpiece | Any class | More modern-looking clothes |
| Legs | Any class | Modern |
| Belt | Any class | Modern |
| Boots | Any class | Modern |
| Weapon | Swords, guns | |

Every piece can carry stat modifiers. Before the class split, the head and hands slots stay empty.

**Starting outfit (no modifiers):** Rag Chestpiece, Rag Legs, Cheap Belt, Broken Boots.

### 5.3 Buffs and debuffs

Consumables and actions give **timed modifiers**, each with a duration, to stats, maximum Energy and Mana, or regeneration.

| Source | Price | Effect | Duration |
|---|---|---|---|
| **Silk Road Smokes** | 15 silver | +1 Charisma, −1 Stamina (changed 2026-12-15, §23). Too many: Dizzy, Nic Sick, Cancer | 10 min |
| **Magic Burger** | 10 silver | +1 Stamina (added 2026-12-15) and +3/s Health regeneration (changed 2026-12-11). Stacks per burger, but you can overeat (§5.5) | 10 min each |
| **Car Burger** | 10 silver, only at the drive-through, in a car (added 2026-12-16) | Your car is 50% faster (top speed and pull). Another one starts the minute again; it doesn't count for overeating (my picks) | 1 min |
| **Flirting (unsuccessful): "Rejected"** | Free | +15 max Mana; −1 Charisma, −1 Strength, −1 Intelligence | 10 min |
| **Beer** | 5 silver | +1 Strength, -1 Charisma and +2/s Energy and Mana regeneration per beer, up to 5 beers (changed 2026-12-15, §23); counts toward drunkenness; tier bonuses in §5.4 | 10 min each |
| **Energy drink** | EnergyKnight gives you 1 in the tutorial and 1 when he leaves for the City (that scene comes later); **6 silver** at MysticalEast, the night shop (changed 2026-12-11) | +50% movement speed (your change, 2026-12-17) and +100% Energy regeneration. Afterwards: the **Sugar Crash** debuff | 10 min |
| ↳ **Sugar Crash** (debuff) | | −50 max Energy; −5/s Energy regeneration | 5 min, starting when the energy drink ends |
| Successful flirt / date | | Bigger Mana pool and regeneration boost | ? |

- The general rule: food heals; energy drinks help Energy. Cigarettes trade Stamina for Charisma. Beer trades Charisma for Strength and gives Energy and Mana regeneration and drunk bonuses at a risk. Flirting and dating boost Mana.
- **Buff durations are in real minutes.**
- **Every consumable counts as its own buff.** Two burgers are 2 buffs, and every beer is a buff. This matters for vomiting (§5.4).
- **Sleep is good for you (your change, 2026-12-17).** Your buffs last through sleep, with the time they had left. Most debuffs are gone when you wake up. You also get **Well Rested: all buff effects +10%**.
  - Claude's picks, overrule anything: Well Rested lasts 15 minutes, and sleeping again starts it over. It makes only the good effects stronger, not the bad ones (a beer's -1 Charisma stays -1).
  - Debuffs that stay: Fat (you walk it off), Cancer (the Hospital) and a Wizard's Drained (it lasts a day, and the night counts).
  - 5 beers or more turn into the Hangover. Of your smokes, 2 stay, so you're never Dizzy when you wake up.
- **Blacking out** (counts as 20 minutes) does run every buff and debuff timer forward.
- There are **no need meters**: no hunger, nicotine or buzz bars. Food and vices are buffs only.
- **Money:** silver and gold, where **100 silver = 1 gold**.
- **You start with 0 silver.** You've got to get a job.

### 5.3a Using consumables

- **Quick slots 1–4.** Each number key holds a consumable (for example 1 = beer). Press it and your first-person hand drinks, eats or smokes it straight away, also while you drive (your request, 2026-12-16). You choose what goes in each slot from the bag on the character screen.
- A small quick-slot bar sits bottom right: each slot's item and how many you have. New consumables go into the first empty slot automatically.

### 5.4 Getting drunk

- Each beer is a 10-minute buff. Your **beer count** is the number of beer buffs currently active, so it **drops by 1 each time a beer's timer runs out**.
- Drinking gets you stronger, but you can barely see or walk straight. The bonuses **stack** as you pass each tier:

Each beer also gives +1 Strength and -1 Charisma, up to 5 beers (changed 2026-12-15, §23).

| Beer count | Drunk camera | Bonus (added to the earlier tiers) | Total bonus at this tier |
|---|---|---|---|
| 1 | Level 1: barely-there sway | — | — |
| 3 | Level 2: slight sway | +5/s Energy regeneration | +5/s regen |
| 5 | Level 3: sway and wobble | +5 Stamina | +5/s regen, +5 Stamina |
| 7 | Level 4: wobble, blur, steering drifts | +5 Strength | +5/s regen, +5 Stamina, +5 Strength |
| 10 | Level 5: heavy swirl, double vision | +5/s Energy regeneration, +10 Strength | +10/s regen, +5 Stamina, +15 Strength |
| 11th beer | — | **Projectile vomit, then you black out** | |

**Projectile vomit:**
- Vomiting **clears all your buffs** (except Fat).
- The more buffs you had, the bigger the projectile. It **damages and debuffs** whatever it hits:

| Buffs active | Vomit effect on the target |
|---|---|
| 1 | 10 damage |
| 2 | 15 damage, −5 Mana |
| 3 or more | 20 damage, −10 Mana, −15 Energy (the maximum for now) |

- Beer is a buff, so you always have at least one buff when you vomit. In practice, the 11-beer vomit is always the biggest one.

**Blacking out:** you wake up in the same spot, **two time stages later** (§6).

**Hangover:** if you vomit, or go to sleep, with a beer count of **5 or more**, you wake up with a **Hangover** debuff for **5 minutes** (your change, 2026-12-17; it was 30):
- Max Energy halved
- Energy regeneration −5/s

### 5.5 Overeating

Burgers stack like beer does. Each burger is a 10-minute buff, and your **burger count** is the number of burger buffs currently active. Eat too many and you slow down:

| Trigger | Debuff | Description | Effect | Duration |
|---|---|---|---|---|
| Burger count reaches **3** | **Full** | "Your belly is full." | +5/s Health regeneration; walking and running speed −15% | 10 min |
| Burger count reaches **5** | **Filled** | "You ate too much, fatty." | Replaces Full. Keeps the +5/s Health regeneration; walking and running speed −30% | 30 min |
| Go to sleep with **Filled** active | **Fat** | "You ate too much and now you're fat. Work it off!" | Speed −15%; Energy regeneration −5/s | Until you've **walked 500 metres in total** |

- Fat has no timer. Its tooltip shows how far you still need to walk.
- Only walking and running count toward the 500 m, not driving.

## 6. Time

- **Waiting (decided 2026-12-12):** "Wait" on the character screen skips one stage (5 minutes) after a Yes/No question. Night and Midnight can't be skipped: you sleep or wait them out for real. Not in a fight, while talking or while driving fast.
- **Day/night cycle in 7 stages:** Sunrise → Morning → Midday → Afternoon → Evening → Night → Midnight.
- **Each stage lasts 5 real minutes** (your change, 2026-12-16; it was 10), so a full day is 35 real minutes. A 10-minute buff lasts about two stages.
- **Sleeping** moves time forward **3 stages**. **Blacking out** moves it forward **2 stages**.
- A new game starts on day 1, in the Morning. Sleeping refills Health, Energy and Mana, and works at any time of day.
- The HUD has no clock. When the stage changes, its name shows briefly near the top of the screen; the character screen shows the day and stage.
- Lessons at the guilds happen once per day ("come back tomorrow").
- Venues have opening hours:

| Venue | Open |
|---|---|
| MagicBurger, MysticalEast | Always (MysticalEast is a 24/7 nightshop) |
| Job Center | Daytime, and not open yet on day 1 |
| Tavern (Smalltowne), Inn (City) | Always |
| Nightclub, Gentleman's Club, The Greedy Goblin | Night only |
| Guild lessons | Morning or daytime |
| Witch coven events | Midnight |

## 7. Crime and the Templars

- **For now:** you can **punch anyone** freely, and they **ragdoll**. You can **steal any car**, but some drivers fight for it. There are no other consequences yet.
- **Stealing a car (your idea, 2026-12-19) [Built 2026-12-19]:** look at it and press E on "Steal". It goes one of two ways:
  1. **No trouble.** Breaking in takes 2 seconds, then it's yours. Always so with parked cars. Someone Cowardly or Assertive at the wheel is thrown out.
  2. **They fight for it.** A Defensive or Aggressive driver (45 in 100) gets out and fights you. The car is locked meanwhile. Beat them and they drop their **car key**: pick it up and the car's yours.
  - Claude's picks: knocked over, they get up and go on; they only lose with no Health left. Run 40 m off, or die, and they get back in and drive away. Step away while you're breaking in and the car drives on. The key isn't in your bag: it just unlocks that one car.
- **Later, the wanted system:** attacking citizens brings the **Subaru Templars**, the kingdom's enforcers and a recurring gang, with outfits that change by region. Heat levels, escalation and what getting caught costs will be designed then.

## 8. Combat

- **First person**, close range, a little arcade-y. Enemies ragdoll in response to hits.
- **Weapons:** fists (always available; punching ragdolls people), the sword (melee), spells (Fireball from beat 5) and the revolver (beat 11: magic bullets, 5 Mana a shot, 15 damage, hits instantly). Q switches.
- **Melee:** a basic attack and **block**. **Heavy attacks are learned later** through a story lesson. Knights learn more attacks through lessons.
- **Sparring:** the same system, but non-lethal and ending at low HP (Pym).
- **Decided 2026-12-10 (before Phase 7):**
  - **Controls:** left click attacks with what's in your hand (punch, swing, cast). Hold right click to block. A key switches between fists, sword and Fireball.
  - **Base damage:** fist 10, sword 25, Fireball 35 (before Strength and Intelligence bonuses). Townsfolk have 100 HP. A punch costs 5 Energy, a sword swing 10.
  - **Fireball:** 35 Mana (raised from 20 on 2026-12-11). It flies straight where you look and explodes on impact with a small blast that knocks people over.
  - **Townsfolk are never killed.** At 0 HP they're knocked out (ragdoll), then get up and run away from you. Only enemies (Templars, monsters) die. A punch that doesn't knock them out still makes them stumble.
  - **Ragdolls before real skeletons:** a jointed mannequin (about 10 physics pieces) until the real characters arrive in Phase 8. Combat code only says "go ragdoll with this push", so nothing else changes then.
  - **Sparring with Pym is real from Phase 7**, using his victory and defeat lines.
  - **Dying:** you ragdoll, the screen fades, and you wake in the Tavern bed with full bars, 1 stage later. A short "-20 silver" notice.
- **Resolve (decided 2026-12-10):** every townsperson has a hidden Resolve. Players can't see it, except Wizards with a see-through spell (later).
  1. **Cowardly** (20%): runs away when you hit them.
  2. **Assertive** (35%): tells you to stop the first time; hit them again and they walk off in a huff. Hit them once more after that and they fight you until knocked down.
  3. **Defensive** (40%): fights back until knocked down. Never runs.
  4. **Aggressive** (5%): never runs; attacks you on sight when something about you sets them off, and fights until knocked down. Each has one trigger: you're drunk (7+ beers), high Corruption (10+), a class they hate, or you're wearing rags.
  - Fewer runners (your note, 2026-12-11): the shares above were 35/35/25/5. Knocked-down people only run if they're Cowardly; everyone else gets up and walks off. Enemies in planned story fights never run: beaten, they stay down, out cold. **Only the Cowardly ever run** (your note, 2026-12-11): Assertive, Defensive and Aggressive people never do.
  - Runners stop about 15 m from you (or after 6 seconds), watch you for a bit, then walk back home.
  - Anyone but the Cowardly who gets knocked down gives up: they get up and walk off. Hit someone who gave up (anyone but the Cowardly) and they fight again.
  - Each Resolve has its own short lines (a warning, a yelp, a taunt).
- **Group fights:** for example 4v2 against the Subaru Templars, with EnergyKnight as an ally.
- **Death:** you respawn at a location that depends on your progress.
  - In **Smalltowne**: at the **Tavern**, and you lose **20 silver**. If you have less, you lose what you have; with no money, nothing else happens. Silver never goes below 0.
  - **After beat 8** (decided 2026-12-11): anywhere, you wake up in the **City hospital** (between the cots, facing the door) 1 stage later. The **hospital bill** is a tenth of your silver, at least 10; if you have less, you lose what you have.

## 9. Dating and talking to people

- **Every character can be interacted with.** Most NPCs answer with a short **text box** (one line). Some open a **full conversation** with choices, as in Skyrim.
- With most **young female characters** there's always a **Flirt** option.
- Every girl is a **type** with her own **likes and needs** (the types will be defined later).
- **The first few flirts are unsuccessful.** They're how you learn her likes and needs, and each one gives the Rejected buff. Once you know what she likes, you can flirt successfully and start dating.
- **How a flirt plays (decided 2026-12-10):**
  - Choosing **Flirt** opens 3–4 **approaches** (for example: compliment her looks, flex your muscles, offer her a smoke, talk about magic).
  - **Likes** are the approaches she responds to. **Needs** are **stat minimums** you must meet (for example Charisma 4+, Strength 10+, or Corruption for a darker type). Beers and smokes can push you over a Charisma need.
  - It works only if the approach is one she likes **and** you meet her needs. A failed flirt reveals a hint (one like or one need) and gives the Rejected buff (+15 max Mana, −1 Charisma, Strength and Intelligence for 10 minutes).
  - **Talking to her gives one like away (decided 2026-12-12):** the first time you pick Talk, she says something that hints at a like, and it's noted ("New: Likes smokers"). Once per girl. Her other like you learn from a failed flirt.
  - **A failed flirt ends flirting with her for the day.** After a successful flirt you can keep flirting (changed 2026-12-12).
  - A **successful flirt gives Affection only.** Buffs and rewards come from dates, which are designed later.
- **You can date several girls at once, with no downsides.**
- Each girl has an affection value (0–100; +10 per successful flirt), flags, and dialogue written by hand.
- **Class-specific dating:** Lance teaches Knight-only date mechanics, and Wizards get Mana from dating.
- **Content:** suggestive and comedic. Intimacy fades to black. Every datable character is an adult.
- **Dates (decided 2026-12-11):**
  - Ask her out and she names a place and time. Show up and a short hand-written scene plays, with choices that raise or lower Affection. Miss it and she's annoyed. Dates go as written, with no random mishaps.
  - Rewards: a **Smitten** buff (bigger Mana pool and faster Mana regen, stronger as Affection grows); **Affection milestones** (girlfriend, gifts, unlocks); and at high Affection a date can **fade to black** (adults only).
  - Milestone 2 has one datable girl written in full: **Rosie**, dated at Smalltowne places.
- **Decided for Phase 20 (2026-12-12), dating Rosie:**
  - **Her type:** the Sweetheart, kept. A bubbly park girl who loves wizard stories. Likes compliments and magic talk; needs Charisma 3.
  - **Asking her out:** from 20 Affection, "Ask her out" shows in her conversation. She names the next date's place and a time of day **later today**; it shows on the tracker ("Date: ..."). Be there during that stage and talk to her. If it's already past that stage, she says to ask tomorrow. **Missing it:** −10 Affection, and she won't be asked out again until tomorrow. One date a day.
  - **Three dates**, each a short hand-written scene with 2–3 choices that raise or lower Affection:
    1. The **park bench**, in the afternoon.
    2. The **MagicBurger terrace**, in the evening.
    3. The **Tavern**, at night. After the third, further dates are at the Tavern.
  - **Smitten** (after a date that went well): +15 max Mana and +1/s Mana regen for 10 minutes.
  - **Milestones:** 20 Affection, you can ask her out. **60: girlfriend**; she asks you at your next talk. From then on she leaves a **packed lunch** in your inventory every morning (food that heals). **80: the Tavern date fades to black**, and you wake up at her cottage the next morning, Smitten and with full Energy, with one goofy line from her.
  - Rosie gets a small **cottage** by the park.
- **Changed after your playtest (2026-12-12):**
  - **After all her dates** you can keep asking her out; the date is picked at random each time (never the same twice in a row). Flirting with her **can't fail** any more.
  - **Every date gives +10 Affection**, on top of what its choices give.
  - **Her Affection shows in the talk window:** a pink bar, filled as far as you've got (0–100), whenever you talk to a girl you can flirt with.
  - **Flirting:** her answer waits for you before "Success" or "Rejected" shows.
- **Girl types (your notes, 2026-12-12; for later milestones).** Each has her own likes, dates and fade to black.
  - **Witch:** Goth. Doesn't like muscle guys; likes smokers. Weird dates:
    - catching frogs in the City canal or a pond (a collect quest);
    - beating up squatters in the shady district, or Templars in Smalltowne (fight quests);
    - setting fire to a building with Fireball (a building you can't enter; it changes each time).
    - Fade to black: skinny dipping in the lake or canal.
  - **Cutie:** like Rosie (a copy of the Smalltowne girl): acts cute, likes compliments. Fade to black: back to her place.
  - **Daring:** a bit more mature; likes muscles and smokes. Exciting dates: a car date (a burger at the drive-through), a Tavern night out, dancing at the Nightclub. Fade to black: back to her place.
  - **Nerd:** likes magic and boring dates, but is a freak. Dates: the library, birdwatching, and third, a **dungeon**: she takes you there to do freaky things to her; up to you to accept.
  - **In other towns:**
    - **Beach girl:** likes flexing, Charisma, talk about the ocean, and gifts of cocktails and beach things. Dates: the beach, swimming in the ocean. Fade to black: "ever done it on the beach?"
    - **Subarese girl:** kind of like the Cutie.
- **Known datables so far:** Tessa, the tavern wenches, girls on the street, the Subarese (Subadoo), the mermaid (Mermaid Waterfalls), and dancers (through the orb).

## 10. Jobs

- **Side quests that grow out of jobs (your note, 2026-12-12).** After a job, the Job Center clerk can point you to a side quest (blue marker). First one: after the goblin job she says "You're quite good at that. Some knights went south to clear out the goblin attacks, maybe you should help them," and a blue marker leads to a **knights' camp in the goblin zone**. Needs its own design interview, and reference photos for the camp.
- You get jobs at the **Job Center** in Smalltowne. The first job is a **delivery**, which is part of the story.
- Most jobs follow three templates, all data-driven:
  - **Kill:** go to a place and kill a number of a certain enemy.
  - **Collect:** go to a place, collect a number of an item, and bring them back.
  - **Deliver:** take a package to a location.
- Jobs pay silver.
- **Built in Phase 11 (2026-12-11):** 4 hand-made jobs from the Job Center clerk (one kill, one collect, two deliveries), one at a time, repeatable, handed in at the clerk for 15–30 silver.

## 11. Driving

Saints Row 3-style: not realistic, but fun and impactful.

- **Controls:** the same keys as walking, so going from walking to driving feels seamless. Forward accelerates; back brakes, and reverses once you've stopped; left and right steer.
- **View:** you sit inside the car. Inside view only for now, with no chase camera.
- **Feel:** the starter car is **heavy**, so later, faster and lighter cars feel like a real upgrade.
- **Car damage:** yes. Repairs, upgrades and paint at the workshops (Phase 30).
- **Traffic:** since Phase 30, see below.
- **Fuel:** the tank drains while you drive. Gas stations sell fuel, cigarettes, booze and snacks. Long roads and gas stations are where the next region loads in the background.
- The car can't enter the City, so you park at the gates.
- You unlock the starter car by looting its keys from the Subaru Templars (story beat 6). You can also steal other cars (§7).
- **Later:** car customisation (paint, parts, performance), see §16.

- **Built in Phase 10 (2026-12-11):** you start with your car parked by the Tavern, locked until you have the keys. A full tank lasts about 10 minutes. People you hit go flying; townsfolk survive. At full damage the car breaks down; Globby's repairs it until the City's Car Workshop exists. The starter car is a beat-up boxy 80s sedan.
- **Decided for Phase 30 (2026-12-15, Claude's picks; overrule anything):**
  - **Upgrades and paint** at Globby's and at the City's Workshop, on a stand next to the repair bay, while the workshop is open. Your own cars only (including stolen ones). Each car keeps its own.
  - **Upgrades, 3 levels each (60, 120 and 180 silver):** Engine (12% more top speed and 15% more power a level), Brakes (25% firmer), Tank (30% further), Armour (20% less crash damage).
  - **Paint:** 10 colours, 20 silver each. New body parts wait until we design the car models.
  - **Traffic:** up to 6 cars on the road to the City and 8 on the City's streets near you, half as many at night. They drive on the right and stop for you, for people and for other cars. Steal one when it has stopped (§7). Smalltowne's centre stays quiet.

## 12. UI

- **Placeholder style:** the "Ignite the Depths" look ([reference](reference/ui_reference.png)). It's minimal and dark-fantasy:
  - A thin, dark-framed red health bar with your name, bottom left.
  - The enemy's name and health bar, top centre.
  - A gothic pixel font, a mostly clean screen, and the rest of the space left to the scene.
- Energy and Mana bars go under the health bar, bottom left, with buff and debuff icons just above them.
- **Keep the screen quiet (decided 2026-12-10):** no numbers on the bars, no player name, no buff timers on the HUD. The character screen shows gear, the 6 stats, your purse, and buffs with time left and effects. Anything more detailed (item bonuses, where a stat comes from, buff descriptions) goes in hover tooltips.
- **Short, plain menu text (decided 2026-12-10):** labels and empty states are a word or two ("Empty", "None", "No smokes"). No full sentences or jokes in menus, tooltips or system notes. The humour lives in character dialogue.
- This is a placeholder reference only. Before any public release, all UI art and fonts are our own or properly licensed.
- The orb UI comes later, since the orb arrives later in the game.

## 13. NPCs

- Built with the player's character system: a body preset plus an outfit preset (§4, §16).
- Every NPC can be interacted with, at least with a text box (§9).
- **Templar outfits by region**, for example Smalltowne Templars in tracksuits and the City Templars in plate.
- Townsfolk get random outfits from region-themed outfit pools **[Proposed]**.

## 14. Classes

The class split happens at story beat 13. Before that, everyone gets the same early game.

**Class gear:**

| Class | Head | Hands |
|---|---|---|
| Knight | Helmet | Gauntlets |
| Wizard | Wizard hat | Rings |
| Witch | Witch hat | Nails |

**Decided for Phase 22 (2026-12-12), groundwork for Milestone 3:**
- **Renames:** Knight HQ is now the **Knight Hall**, and Wizard HQ the **Wizard Guild**.
- **Lessons:** one lesson per mentor per in-game day, any time. A mentor opens up once you've finished the one before.
- **Ranks:**
  - **Knight:** Trainee, then Squire (after EnergyKnight), Sergeant (Steve), Knight-Errant (Lance), Knight-in-Waiting (Rollo), and Knight (knighted by the King).
  - **Wizard:** Apprentice, then Wizard after Archibald's fifth lesson.
  - **Witch:** Initiate, Maiden (after the ritual), and Witch (at Dancing Hill).
- **Where you see it:** when a lesson is ready, the tracker shows it ("Lesson: EnergyKnight, Knight Hall") with a marker, if the story and your job have none. The character screen shows your rank and a Training list (mentors, lessons done, ready today).
- **Class gear:** the **hat** (Knight Helmet, Wizard Hat, Witch Hat) is a joining gift. The **hands** item (Gauntlets, Rings, Nails) comes from a mentor's side quest; the side quests get designed later.

### 14.1 Knight: the Knight's Guild (City)
- **Mentors:** EnergyKnight (fighting, Energy), Bossman Steve (guns; "not the boss, but he is the bossman"), Bob (the actual boss, gives quests), Lance (lancing, plus exclusive date mechanics), Rollo (driving and fuel).
- **Trainees:** Tessa (tsundere, smokes, drinks energy drinks; datable), Pym (loose cannon, wants to spar, says "bro"). They live in the Knight hall and **don't show up until you reach the City** (decided 2026-12-11); until then they only exist in the test room.
- **Progression:** attacks learned through lessons. Block → energy specials → guns → lancing → katana (Subadoo questline) → harpoon (Mermaid Waterfalls).
- **Ending:** you become a chivalrous knight of the king and rise through the ranks.

**Decided for Phase 23 (2026-12-12), Knight 1:**
- **Swords are Knight-only**, and a Knight blocks with his sword.
  - **Blocking for everyone** is a weak fist block: 50%, 10 Energy per hit.
  - **With a sword** (Knights): 90%, 6 Energy per hit.
  - EnergyKnight hands you your first sword at the block lesson. Better swords come later.
- **The Knight moves** (learned from EnergyKnight; Knight-only; any weapon or fists):
  - **Parry:** start blocking just before a hit lands. No damage, no Energy, and the attacker staggers.
  - **Dodge:** Left Alt plus a direction. A quick hop with a moment where nothing hits you. 15 Energy.
  - **Heavy blow:** hold left click to wind up, release for double damage. 20 Energy. It has a 20% chance to knock them down; this is hidden: no UI, tooltip or dialogue tells the player.
- **The Knight Hall:** a bar inside (Tessa), and a new walled courtyard at the back (Pym, EnergyKnight, the dummies). It opens for Knights from the joining day; for everyone else it stays closed.
- **Joining:**
  1. Reply to EnergyKnight and he answers: see you tomorrow morning at the Knight Hall.
  2. Next morning he welcomes you and gives you the **Knight Helmet** (the joining gift).
  3. Meet Tessa (bar) and Pym (courtyard) in any order.
  4. Then the first lesson in the courtyard: blocking.
- **Lessons:** EnergyKnight shows the move, then you practise against Pym (block 3 of his swings, parry 3, dodge 3, land 3 heavy blows). Tessa watches and comments. Parry, dodge and heavy blow are one a day, after the block lesson. Finishing all four makes you a Squire.

**Decided for Phase 24 (2026-12-12), Knight 2:**
- **Guns use Mana, for everyone.** Knights use a little magic (guns, the orb, the teleport network); Wizards are much better at it. A revolver shot costs **25 Mana**, so a Knight (150 Mana) gets about 6 shots; more Intelligence means more Mana, so more shots. Later, a side quest gives a six-shooter made for Knights.
- **Bossman Steve** (not the boss, the bossman; cool sunglasses), two lessons in the courtyard, both on one day (your change, 2026-12-17):
  1. **Guns:** shoot the 3 dummies with the revolver.
  2. **Ammo:** Mana is a Knight's ammo. Top it up with beer, flirting and dates (Smitten), and a new **Mana Potion** sold at the Potion Seller. Go buy one and bring it to him. Then you're a **Sergeant**.
- **Knight cars:** always have a **lance** (low along the left side) and a **front bumper shield** (below the bonnet, so you see the road), and **only Knights can drive them**. Your Templar car stays a normal car.
- **Lance** (prince charming), two lessons:
  1. **Lancing (car jousting):** his Knight car waits at the sparring field. Knock 3 jousting dummies off their posts with the lance. A lance hit on a person at speed knocks them down.
  2. **Courting:** Knights get a new flirt approach, **Court her** (a bow, a kneel, a flower). It never fails, but gives +5 Affection instead of +10. Court a girl (Tessa at the bar will do). He also tells you about Knight dates. Then you're a **Knight-Errant**.
- **Knight dates:** when you ask out any girl you can date, a Knight can pick a Knight date instead of hers:
  - **A joust in her honour:** she watches you knock jousting dummies down.
  - **A car ride in the Knight Subaru:** she rides along; drive her about and back.
  - **A duel for her:** a Templar shows up and you beat him.
  - Each gives more Affection than a normal date.
- **Rollo** (car guy), one lesson, the drive: he gives you a beaten-up **Knight Subaru** (an empty tank and damaged). Fill it up at the gas station, get it repaired at the Workshop (it gets a repair bay), and drive it back to the Hall. Then it's yours, and you're a **Knight-in-Waiting**.


**Decided for Phase 25 (2026-12-13), Knight 3:**
- **Bob**, the Hall's grumpy boss: a desk at the back of the Hall, buried in paperwork, secretly proud of you. He shows up once you're a Knight-in-Waiting.
- **Bob's letter:** he gives you a sealed letter of recommendation. Take it up the north-east road to the King's Keep and kneel before the King. He knights you on the spot: rank **Knight**.
- **The King:** old, pompous and forgetful. He keeps forgetting your name and why the Templars are bad. After knighting you he sends you to wipe out the Templars.
- **The battle:** one huge brawl at a **Templar camp outside the City**: you and the Knights (EnergyKnight, Steve, Lance, Rollo, Tessa, Pym, Bob) against about 20 Templars at once. No waves, no boss.
- **The ending:** a feast at the Keep with the King and all the Knights. You get the title **Templar-Bane** and a better sword. Then the world stays open: the Hall, Tessa, sparring with Pym.
- **Places wait for your reference photos:** the King's Keep and the Templar camp. Until then the King and his guards stand where the Keep will be, and the Templars gather where the camp will be.


### 14.2 Wizard: the Wizard's Guild (City) and the Wizard Sanctum
- **People:** the Wizard you met before (your mentor), an older wizard, the High Wizards, a travelling wizard; trainees Skeenus the Shady (Grey Wizard) and Roberto (a young, nerdy wizard).
- **Mana joke:** mana is "stored in the balls". Flirting and dating boost Mana (§5.3). **The Wizard rule (decided 2026-12-13):** a fade to black gives Drained, -10 max Mana for a day; a flirt that works gives a Wizard Sparked (+20 max Mana, +1/s regen, 10 min) and 25 Mana back.
- **Spell book (B, everyone, decided 2026-12-13):** weapons and spells you know; you choose up to 4 for the Q cycle.
- **Weapon wheel (your request, 2026-12-17):** hold the switch button (Q; A on a French or Belgian keyboard) and a wheel opens. Move the mouse towards a weapon and let go: that's the one you hold. A short tap still takes the next one. Claude's picks: it shows the same 4 as the Q cycle, your view stays still while it's open, you can keep walking, and the game doesn't slow down.
- **Phase 26 spells:** Teleport (blue shot tags a loose thing, red shot sends it), Divination (stats, bag, a thought), Fire Stream (hold), Transfigure (apple to chicken).
- **Five lessons, one a day:** 1 Mana, 2 Teleportation, 3 Divination, 4 Conjuration, 5 Transfiguration.
- **Spells** come from lessons, scrolls and mentors:
  - Teleportation: 1. items, 2. yourself. Full version from the Tower of Bazel.
  - Divination: 1. see stats, bag contents and thoughts, 2. "see through", from Nedward the Foul (a joke gag with nothing explicit shown).
  - Conjuration: Fire (fireball, then a flamethrower stream), Lightning (the Thunder Monks), Water (the mermaids).
  - Transfiguration: object to object (apple to chicken), scaling up later.
- **Other unlocks:** Rent-a-Girlfriend in Subadoo (a summonable combat ally).
- **Ending:** you become a free spirit and a full member of the Wizard's Guild.

### 14.3 Witch: the Coven (in the forest, near Dancing Hill)
- **People:** Mother Witch, Mother Witch 2, Old Grandmother Witch, Young Witches 1–3, and the Lord of Darkness (a statue, then a shadow).
- **Entry:** the mysterious text in beat 13. The ritual turns the player female and opens character customisation (female presets).
- **Corrupted gear only:** as a Witch you can only wear **corrupted gear**, which is made only for the female body. That keeps the clothing work from doubling.
- The infant-sacrifice part of the ritual is **entirely off-screen**: implied through dialogue, a fade to black, and an aftermath scene.
- Refusing at the cottage leads to a fight. If you defeat the witch, the Witch path is permanently locked.
- **Abilities:** Curse of Oil (makes a target slippery and flammable) and blood magic (Rivers of Blood questline).
- **Ending:** you summon the Lord of Darkness, who betrays and kills you.
- **Decided for Phase 27 (2026-12-13):** the cottage witch is **Mother Morwen** (creepy-polite). The cottage is a placeholder until reference photos. Saying no at the door or to the change: knocked out, wake at the path's start, can come back; only beating her in the fight locks the path. The newborn quest: sneak into the Hospital's maternity ward at night; a nurse on rounds calls three guards if she sees you with the bundle; get away (70 m) or lose it if you go down. After the ritual: the creator on the female body, and all your old gear is gone ("start fresh").
- **Decided for Phase 28 (2026-12-15, Claude's picks; overrule anything):**
  - **Where:** behind the cottage the Creepy Path splits: the **Coven** (a plain longhouse, your new home, free bed) on the north side and **Dancing Hill** on the south side. Plain grey-box shapes; models and textures get designed later.
  - **The witches:** Mother Morwen, **Mother Agatha**, **Grandmother Hester**, and the young witches **Esmerelda** (the one from the horses), **Wren** and **Sable**.
  - **Dancing Hill, midnight (beat 16):** Morwen introduces you, the statue goes in the fire, you dance, and the Lord's shadow speaks on the giant stone. You become a full Witch and get the Witch Hat. Then sleep.
  - **The dance:** press the direction shown (W, A, S or D) before its time runs out. 12 steps; get 7 right or start again. No other penalty.
  - **Frenzy (beat 17):** Esmerelda gives you the **Sacrificial Blade**, a weapon for your Q cycle. Killing someone with it charges it (one charge). Once this quest is done, killing spiders, boars and wolves with it charges it too (your note, 2026-12-16). Frenzy uses that charge and 40 Mana: the target goes berserk for 20 seconds and attacks whoever is nearest. They leave you alone unless you hit them.
  - **Who can die:** only the blade kills townsfolk, and only people without a name in the story. Story people and the girls you can date are immune to both the blade and Frenzy.
  - **Séance (beat 18):** any time from evening to midnight at Dancing Hill, a shorter dance (8 steps, 5 right). Then sleep.
  - Witch side quests wait until you've finished writing them. Loverboy is finished and built (§26).
- **Decided for Phase 29 (2026-12-15, Claude's picks; overrule anything):**
  - **The Broodmother's Cave:** its entrance is north of the Coven; plain shapes. Giant spiders inside; each drops a **Spider Fang**. The **Broodmother** at the back is optional and drops the **Broodmother's Veil** (Witch hat slot).
  - **Summoning (beat 19):** bring Esmerelda 5 fangs, learn **Summon Spider**: 60 Mana, one spider at a time, 60 seconds. It follows you, attacks whoever you attack, or else enemies nearby. Then a séance and sleep (beat 20).
  - **Corruption (beat 21):** cast Frenzy on someone and kill them with the blade while they're frenzied: the blade is charged with **Corruption**. Stab someone with it and they turn into their true form and fight for you: 30 seconds, plus 2 for each point of your Corruption stat (120 at most). Then they're normal again and remember nothing.
  - **Forms:** Cowardly: **slug**, spits acid. Assertive and Defensive: **demon**, hits hard. Aggressive: **Leadhead**, knocks people down. Women: **succubus**, turns enemies to stone for a few seconds.
  - **Commune (beat 22):** Dancing Hill at midnight. The Lord names the sacrifice he wants: the King's head. That links to your later story ("Witches rise"); you can't do it yet. Then The End on the tracker, and the world stays open.
  - **Corrupted gear only:** a Witch can only wear Witch gear. Mother Morwen gives you the **Coven Robe, Skirt and Boots** with the hat, so you have something to wear.

## 15. World

One continuous world, made of regions joined by roads. Each region is its own Godot scene, and the next one loads in the background while you drive a road or stop at a gas station.

### 15.0 The world map (rough outline, 2026-12-11)

**The newest map is in §31 (2026-12-16); where it differs from this section, §31 counts.**

See the [rough world map](reference/world_map_rough.jpg). How to read it:
- **Each outlined shape is one region:** a separately loaded area, and its outline is the border of what's loaded. The empty boxes get designed and filled in later, one at a time.
- **The red lines are the roads** you can drive.
- North is up.

**The regions, and how they join up:**
- **Smalltowne** (marked "smallville" on the map; the name stays Smalltowne, decided 2026-12-11) is in the south-middle. The **starter hill** is just south-east of it. *(2026-12-19: it becomes the **Starting Crater**, a zone of its own south of the town, §48.23.)*
  - **North:** the road runs through the **Black Forest** to **Mountain Start**.
  - **South-west:** a road goes into the **Goblin Forest**. The **Orc Camps** (west) and the **Mud Swamps** (east) are south of it.
  - **East:** a road to an area marked "(coming later)".
- **The Black Forest** is the big forest north of Smalltowne. At its south-west corner the **Creepy Path** leads to the **Coven** (west) and the **Dancing Hill** (south).
- **Mountain Start** is where the mountain begins. From there:
  - **Beach Drive** runs west to the **Beach**, on the **Ocean**. The ocean covers the whole west edge.
  - **Mountain Drive** winds north-east up to the **City**.
- **The City** is the big hub in the middle. From it:
  - **North-west:** a winding road up to **Knights HQ**.
  - **North-east:** the **City Outskirts**, then the **Road to Mountain Peak** north to the **Mountain Peak**.
  - **East:** the **Farms outside the City**, then the **Road to Subadoo** east to **Subadoo**.
  - **South:** a second stretch of **Farms outside the City**. From there a long curving road heads south-east to the **Wizard Academy**.

**Built so far (Phase 14):** the road from Smalltowne through the Black Forest, Mountain Start and Mountain Drive to the City gate (`RoadPath`, `RoadRegion`, `RegionStreamer`). The Creepy Path and Beach Drive turn-offs are closed for now.

**How this fits the earlier notes (§15.2):**
- The Road to the City is now the Black Forest, Mountain Start and Mountain Drive.
- The Road East is now the Road to Subadoo.
- The Witches' Coven and Dancing Hill sit off the Creepy Path, and the Goblin Camp is now the Goblin Forest.
- **Guild halls and HQs (decided 2026-12-11):** the Knight's Guild and the Wizard's Guild halls stay in the City, where you do the first training quests. After those, **Knights HQ** and the **Wizard Academy** open up, with more quests and training. Knights HQ replaces the Knight Training Grounds and the Wizard Academy replaces the Wizard Sanctum.
- **Mermaid Waterfalls** gets its own region on the coast, north of the Beach (§31).
- **Scale (decided 2026-12-11): medium.** Each road takes about 2–3 minutes to drive at normal Subaru speed, so Smalltowne to the City is about 5–6 minutes.
- **Placement (decided 2026-12-11; each area is designed in full later):** the **Tower of Bazel** sits in a corner of Mountain Start (moves past the Mana Well, §31). The **Thunder Monks** live on the Mountain Peak. The **Wolf Pack** is in the Black Forest. The **Druid Rave** is placed later.

### 15.1 Smalltowne (starter town, Milestone 1)

See the [rough sketch](reference/smalltowne_sketch.jpg). It's a draft: keep the core idea and get creative with the rest.

**Built in Phase 9 (2026-12-11):** grey-box, compact (the roundabout is about 30 m across). Walk-in interiors: MagicBurger, MysticalEast, the Tavern, the Job Center and Globby's workshop. The places outside town (Globby's, the gas station, the horse breeder, the starting hill) are grey-boxed too. Real Meshy buildings come in a later art pass.

**Core layout (fixed):**
- The town is built around a **roundabout**. In the middle is a **water fountain** with a **wizard statue**.
- A **small park** with benches and trees is attached to the roundabout (south-west).
- **MagicBurger** (north) has a **drive-through** and an outdoor terrace with tables and chairs.
- The **Job Center** (north-east) and **MysticalEast**, the 24/7 nightshop (west). MysticalEast sells Silk Road Smokes and beer.
- The **Tavern** (east, the building marked "Inn" on the sketch). It's a bar downstairs with rooms to rent upstairs, so you can drink, date, sleep and respawn there. A room costs **10 silver a night**; the bar sells beer. Shops: press E on the counter, buy only.
- **Exits and what's along them:**
  - **North-west road, by MagicBurger:** Globby's workshop and the gas station are off this road. It leads out to the forest and becomes the Road to the City **[Proposed]**.
  - **North-east dirt path, from the Job Center:** the horse breeder (paddock and barn) is off this path, which continues to the forest.
  - **South forest path:** leads to the **starting hill**, where you arrive in beat 1. *(Becomes the road to the Starting Crater, §48.23.)*
  - **South-west main road:** where it leads will be decided later.

### 15.1b The City (layout sketch, 2026-12-11)

The City was laid out again in §38.

See the [rough City map](reference/city_map_rough.jpg). North is up. Like Smalltowne, it's a draft: keep the core idea and get creative with the rest.

**The centre:** a big **roundabout** with the **Statue of the King** in the middle. The main roads leave it in every direction.

**North:**
- The **Nice Neighbourhood** (large houses) fills the wedge between the north-west and north-east roads.
- The **Nightclub** sits at the top, with its own big **parking lot** to the west.
- The **road to the King's Keep** leaves north-east, past the Nightclub.

**West:**
- The **Park**, with two ponds, in the far north-west.
- The **Knight sparring field** and **Knight HQ** sit between the Park and the roundabout.
- The **Workshop** (the Car Workshop) is south of Knight HQ, with an **OK Neighbourhood** (small houses) around it.
- A second OK Neighbourhood lines the road going south-west, with the **Inn** at the roundabout end.
- A **gas station** at the far west, on the road out.

**South-west, the shopping block:**
- The **Arms Shop** and the **Clothes Shop**.
- **Burgers** (MagicBurger), a **night shop** (MysticalEast) and the **Armour Shop**, around a big **parking lot**.

**South, between the two southern roads:**
- The **Hospital**, **Camelot Cuts** (barber) and the **Job Center**.
- Across the southern main road: the **Potion Seller** and **Wizard HQ**.

**East:**
- The **Town Hall**, right by the roundabout.
- The **Greedy Goblin** to its north.
- In the north-east: the **Graveyard**, another **night shop** and a **gas station**.

**The shady district (east, behind a wall):**
- A wall runs north–south, cutting off the east side.
- Behind it:
  - **Beat-down houses** and **squatter houses**
  - the **illegal jobs center**
  - **Strange Potions** (the witch seller)
  - the **Shady Inn**
  - a **night shop**
  - the **Gentleman's Club**

**Roads out:** to the west, the south-west, the south, the east and north-east (the King's Keep).

**Decided 2026-12-11:**
- **Knight HQ and Wizard HQ on this map are the City guild halls**, where training starts. The separate Knights HQ and Wizard Academy regions on the world map stay, for later.
- **The King's Keep** is its own place up the north-east road, separate from the Knights HQ region. Its place on the world map: §31.
- **You can drive anywhere in the City.** The old "no cars inside the gates" rule is dropped.
- **Mountain Drive** (from Smalltowne) comes in on the **west road**, past the gas station.

**Built (Phase 15):** see the CHANGELOG. The City sits on a plateau at the end of Mountain Drive, turned to line up with the road (its own north is the map's north).

**Decided for Phase 15 (2026-12-11):**
- **Size:** about 900 x 700 m at first; squeezed to about 705 x 525 m after your playtest (buildings felt too far apart).
- **The shady district wall has one gate**, wide enough for cars.
- **People:** townsfolk walking around, and shady types behind the wall. No Templars yet.
- **Look:** medieval with modern bits: stone and timber buildings, towers and banners, plus street lamps, parking lots and gas stations.

### 15.1b+ The City as medieval Bruges (decided 2026-12-12)
You showed the 1572 map of Bruges (Braun & Hogenberg) and asked for the City to look more like it. Decisions:
- **Scope:** a Bruges-style rebuild that keeps every landmark and district roughly where your map has them, so the story still works.
- **Wall and moat:** an oval city wall with towers, with a moat outside it. A gate with towers stands wherever a road leaves, and the road crosses the moat on a bridge. The west gate is where you arrive. The closed exits stay closed past their gate.
- **Outside the wall:** patchwork fields with rows of trees in the corners, and windmills.
- **The centre:** the roundabout becomes a big cobbled **market square** (the Markt). The King's statue stands in the middle, and cars drive round it. A **market hall with a tall belfry** stands on the square's north side, with a few market stalls.
- **Canals:** you can fall in and wade out (no boats yet); the water slows you down. Roads cross them on bridges with low walls.
  - **The Reie** runs from the north moat past Knight HQ and the market square, between the Inn and the Hospital, past the Town Hall, and down to the south moat east of Wizard HQ.
  - **The Park canal** runs from the Reie through the Park's north pond to the west moat. The Park's other pond is water too.
- **Streets:** cobbled, curving gently, with no painted lines. Parking lots become cobbled yards. Cars stay, and the two gas stations stay (asphalt, a wink).
- **Houses:** packed terraces with no gaps between them. Each has a steep red-tiled roof and a stepped gable facing the street, in brick and plaster colours. There are gardens behind.

### 15.1c Area sketches (2026-12-11, from your drawings) [For later: not built yet]
Your sketches in `Developer Text Folder/`. Read as below; each area gets its own design interview before it's built.
- **The Black Forest** (`Black Forst map.jpg`) **[Built 2026-12-16, see §30.2]**: a wide forest block with the main road along its east edge.
  - A fenced-in clearing (fence with gaps) in the west half holds the **Great Oak Tree**, a **Glowing Pond** just north of it and the **Pack of Wolves** just south of it.
  - East of the clearing: the **Druid Rave** in a ring with one opening, a path running south from it to a track along the clearing's south side, out to the road. (This places the Druid Rave.)
  - South-west corner: **skulls** and **dead bodies on sticks**, by the start of the **Creepy Path**, which leaves from the south-west corner.
  - South, near the middle: the **Goblin Camp**.
- **Mountain Start** (`Mountain start map.jpg`): the road from the Black Forest comes in from the west. A road curves north to south through it; a winding road with **palm trees** along it bends off towards a **"Beach!" sign post** where it meets the main road. A **gas station** sits by the south edge.
- **The Beach** (`beach map.jpg`): the **ocean** on the west, a strip of **sand** along it.
  - A row of **beach bar** stalls facing the sand: **Fruity Juice**, **Fried Fish**, **Cocktails** and **Coconutz**.
  - A **Medieval Poke Bowl** place, with four small spots in front (tables or parasols?).
  - A **night shop**, a **parking lot** and a **beach outfit store**, with a road looping round and leading out east.

### 15.2 Other regions

| Region | Contents | Notes |
|---|---|---|
| **Road to the City** | Dense forest, mountainside, gas station. Off-path: Witches' Coven, Witches' Dancing Hill, Goblin Camp, Wolf Pack (werewolf questline) | Story drive in beat 7 |
| **The City** | See §15.1b. Hospital (respawn), Armour/Clothes, Weapons, Arms + gun range, Potion Seller, Nightclub, Gentleman's Club, Greedy Goblin, Knight's Guild, Wizard's Guild, Camelot Cuts (barber/customisation), shady alley (Strange Potions seller, witch), Car Workshop, MagicBurger, MysticalEast, Inn | Hub |
| **Outskirts** | Small houses and farmsteads outside the walls; Nedward the Foul | |
| **Road East** | A race-track road downhill through flat land; gas station; MagicBurger | |
| **Subadoo** | A Japanese-inspired city, smaller than the main City: sake bars, karaoke clubs, the Subarese. Katana (Knight), Rent-a-Girlfriend (Wizard), Curse of Oil (Witch) | Ideas: §45 |
| **Mermaid Waterfalls** | Date a mermaid. Water spells (Wizard), harpoon (Knight), Rivers of Blood (Witch) | |
| **Wizard Sanctum**, **Knight Training Grounds**, **Tower of Bazel**, **Thunder Monks' mountain**, **Druid Rave** | Class and side locations | Placed in §15.0 (Druid Rave still open) |

## 16. Technical approach: modular characters and cars

**Characters (the player and every NPC):**
- **One rig.** Every human uses the same skeleton, so every animation works on everyone.
- **A base body**, split into regions: head, torso, arms, hands, legs and feet.
  - The **male** body wears all normal gear.
  - The **female** body (Witch only) wears corrupted gear only.
- **Clothing pieces** are separate meshes skinned to that same skeleton. Each piece lists which body regions it hides, so no skin pokes through.
- **Customisation uses presets only:** swappable face, hair and facial hair meshes, plus colour settings for hair and facial hair. There are no sliders.
- **First person:** a separate arms model that shows your hand-slot gear and your chestpiece sleeves.
- **Data:** each item is a Godot Resource with its slot, mesh, class restriction, stat modifiers and hidden body regions. An outfit preset is a list of items.

**Cars (later):**
- A base car mesh with **attachment points** for parts (bumpers, spoilers, rims).
- **Paint** through material colour parameters.
- **Performance parts** as stat modifiers on the car's handling: the same slot-and-modifier system as character gear.

## 17. The orb (your phone, later)

You get the orb in beat 12. It works as the game's phone and menu: calls and texts (the class choice happens by text in beat 13), the map, job listings, dancers, goblin fights, OnlySpells, and the Outerrealm. It will be designed later.

## 18. Main story beats (shared by all classes)

| # | Beat | Introduces |
|---|---|---|
| 1 | Wake up in Isekailand on the starting hill (becomes the Starting Crater, §48.23); EnergyKnight finds you and teaches you Energy on the walk to Smalltowne | Movement, Energy, tutorial |
| 2 | Explore Smalltowne (MagicBurger, MysticalEast; the Job Center is closed) | Shops, silver, buffs, flirting |
| 3 | Tavern: EnergyKnight insults a bar wench, her boyfriend's Subaru Templars arrive, a 4v2 fight, and the wench accepts EnergyKnight | Dating showcase, group combat |
| 4 | "Get a job, bum": goblins and orcs steal your wallet in the Job Center queue; you get the package delivery job and need a steed | Jobs, combat |
| 5 | The horse breeder: a witch's curse sends the horses into a frenzy; help reverse it, learn **Fireball**; all the horses die ("oops") | Spells |
| 6 | Back at the bar, confront the Templars again and loot their **car keys**; you unlock the car | Driving |
| 7 | Pick up strange potions at Globby's workshop and drive them to the City hospital, with optional detours | Region travel |
| 8 | Hospital delivery: you get paid, and the hospital becomes your respawn point. From now on dying means waking up there and paying a hospital bill | Respawn |
| 9 | Night: a scripted bender led by EnergyKnight. Drinks and his Knight's Guild pitch at the Gentleman's Club, a Templar fight in the shady district, then you wake up in the Shady Inn with a hangover | Nightlife |
| 10 | The Knight's Guild is closed; a wizard offers an alternative and says to meet at the Arms Shop | |
| 11 | Arms Shop: gun basics and the infinite-magic-bullets spell (needs Mana) | Guns |
| 12 | Night at the Wizard's Guild: the brew, Fireball at a dummy, lighting a cigarette with magic, the Orb Room, and receiving your **personal orb** | Orb |
| 13 | The class choice by text: the Knight friend, the Wizard and the mysterious witch each text you. Replying to the Knight or the Wizard locks your class; it warns you first: "This choice cannot be undone", YES or NO (your change, 2026-12-17) | **Class split** |

**Decided for Phase 16 (2026-12-11):** the hospital pays **100 silver** for the potions. A **nurse at the reception desk** takes them (a short hand-written talk) and tells you about the hospital respawn and its bill. The potions can't break on the way. Beat 7 ends when you walk into the hospital (by car or on foot); beat 8 ends when she pays you.

**Decided for Phase 17 (2026-12-11), beat 9:**
- **Start:** after beat 8, EnergyKnight waits outside the Gentleman's Club from the evening on. Talking to him takes you in (a fade; it skips to night if needed).
- **Drinking is real:** he hands you 5 beers, one at a time, and you drink them yourself. The drunk effects carry into the fight. After the third he pitches the Knight's Guild.
- **The fight:** 3 Subaru Templars on the street by the Club, with EnergyKnight on your side. You must win: going down only knocks you out (no hospital, no bill) and the fight starts over.
- **The morning:** you wake up in the Shady Inn the next morning with a Hangover. EnergyKnight paid for the room and is gone.
- **Dancers:** 4 (Candy, Roxy, Jade, Velvet): two on the stage, two on the floor. A tip is 5 silver: she reacts and you get **Charmed** (+2 Charisma, +10 max Mana, 5 minutes). Tips add up per dancer, toward the private dance later.

**Decided for Phase 18 (2026-12-11), beats 10-11:**
- **The wizard:** Archibald (placeholder name), an old robed wizard: eccentric, smug, cool, and a bit of a pervert (comedic, nothing explicit). He becomes your Wizard mentor later.
- **Beat 10:** the morning after, Knight HQ is shut ("temporarily closed": a CLOSED sign, from beat 10 on). Archibald waits outside and sends you to the Arms Shop.
- **Beat 11:** at the gun range he gives you a **revolver** and the **magic bullets** spell: each shot costs **5 Mana** and does **15 damage** (no ammo). The lesson: knock down **5 targets**. Then he invites you to Wizard HQ tonight (beat 12).

**Decided for Phase 19 (2026-12-12), beats 12–13:**
- **Getting there:** after beat 11, Archibald waits outside Wizard HQ. Talking to him takes you in: a fade, it skips to night if it isn't evening or night already, and you're upstairs in the Sanctum with him (like beat 9).
- **Wizard HQ gets an upstairs.** The ground floor stays the hall with the bookshelves and the pedestal orb. Stairs go up to the Sanctum, which has:
  - a lounge where Skeenus, Roberto and the older wizard hang out (placeholder lines)
  - the spell range: tapestries, paintings and a target dummy
  - the Orb Room
- **The brew:** VOD isn't a stat. Archibald hands you a **Wizard Brew** and you drink it yourself. It gives **Brewed**: a swirly, colour-shifting camera, +2 Intelligence and +3/s Mana regen for 10 minutes.
- **Lessons:**
  1. Hit the dummy with a Fireball.
  2. Smoke the cigarette he gives you. From then on your fingertip lights every smoke with a little flame (cosmetic, no cost).
- **The Orb Room:** the big orb is a placeholder for now. Looking into it shows nothing usable yet; dancers, goblin fights and the Outerrealm come later.
- **The personal orb:** he gives it to you at the end of beat 12. **Tab** holds it up: a list of message threads, messages only for now. A new message chimes and shows on the HUD.
- **Beat 13, the three texts** arrive right after: Archibald (Wizard), EnergyKnight (Knight), and an unknown number (the witches).
  - Replying to Archibald or EnergyKnight **locks your class** for good, shows it on the character screen, and the banner says "To be continued".
  - **Everyone gets the witch's text** (the "haven't engaged the witches" condition is gone).
  - Replying to the witch **doesn't lock anything**. It gives you a lead to the Coven. The Witch class only locks once you visit the Coven and agree to the ritual (Milestone 3). Until then you can still reply to Knight or Wizard.

## 19. Characters (so far)

| Character | Role |
|---|---|
| HumbleHero | The player (customisable) |
| EnergyKnight | Your first mentor; his power comes from energy drinks |
| Bar Wench | Tavern; becomes EnergyKnight's romance |
| Subaru Templars | Enforcers and a recurring gang; respond to crime; outfits vary by region |
| Goblins and Orcs | The unemployed thieves at the Job Center |
| Horse Breeder | Smalltowne; quest giver |
| The Witch (beat 5) | Cursed the horses over a donkey mix-up |
| Globby | Owns the workshop; potion delivery |
| Hospital desk clerk | Delivery payout, respawn |
| The Wizard | Mentor, from beat 10 onward |
| Knight, Wizard and Witch casts | See §14 |
| Nedward the Foul, the Thunder Monks | Wizard side mentors |

## 20. Saving and menus

- **Unlimited save slots.** You can save anywhere except in a fight, a conversation, sleep or fast driving (approved 2026-12-11). Each save shows a screenshot and "Day, time · quest".
- **3 rotating autosaves** (approved 2026-12-11).
- **Autosaves** at every quest step, and whenever you enter or leave a location or town.
- A **main menu** and a **pause menu** (resume, save, load, options, quit). The main menu shows the world live, seen by a camera that stands still (your idea, 2026-12-17): the place and time of day of your newest save, without you; a sunset if you have no saves. Smalltowne has its shot; until the others do, every save shows Smalltowne. "Moving menu" in Options brings back the still picture (a sunset with EnergyKnight and his car).

## 21. Content and rating

- Target rating: **Mature (suggestive)**. All mature content goes through one `ContentSettings` flag.
- Nudity and sex are implied, joked about, or faded to black, never shown explicitly.
- Violence is cartoony, with ragdolls.
- The infant sacrifice on the Witch path is never shown.
- Steam requires an honest content survey; there is no AI-generated content.

## 22. Later (not designed yet)

The wanted system (Templars responding to crime), audio and music, the orb UI, girl types, car customisation, NPC traffic.

**Out of scope:** multiplayer, voice acting, a procedural world, console ports.

## 23. Changes after the Milestone 3 playtest (2026-12-15)

Your notes are the first line of each point. "Claude's picks" fill the gaps; overrule anything. These replace older numbers elsewhere in this document.

- **Cars on the road can be stolen.** Claude's picks: look at one and press E (they stop for you). The driver gets thrown out and reacts by their Resolve. The last two cars you took stay in the world and in your saves.
- **Your first car** (from the Templars) is "Your car": you can always repair it and call it back at a mechanic. Claude's picks: the blue stand has "Bring my car" (free) and "Repair" (the normal price).
- **Two more engine levels at the City Workshop.** Claude's picks: levels 4 and 5, for 240 and 300 silver. Globby still stops at 3.
- **Globby's is easier to drive into:** a wider door, a ramp, and the stands moved aside.
- **Dancing and séances:** you take the one free place in the circle, and you stay on it for the dance. All gear comes off, except head and weapon. Claude's picks: E at the place undresses you, E again starts; your clothes go back on afterwards. The shorts and top on the base body stay on.
- **Frenzy works on enemies too** (spiders, goblins, orcs, Templars, animals). Corruption still needs a person.
- **Becoming a woman ends your relationships:** "Rosie likes guys. She broke up with you." Claude's pick: goth girls stay, as they're bisexual.
- **Witches and flirting:** they do better with goth girls. A special flirt, "I'm a witch. Want to see magic?" Claude's picks: it never fails, +5 Affection, +15 with a goth. Other girls need 2 more of each stat for normal flirts, and exes stay exes.
- **Four girl types in the City:** good girl, rough girl, goth girl, smart girl. Claude's picks: 3 of each, all adults, all datable, with 2 dates per type at City places.
- **More City people.** Claude's picks: about twice as many, and some have a real conversation.
- **Stamina is your total Energy and Health.** Claude's pick: each point also gives +5 max Health.
- **Smokes:** +1 Charisma, -1 Stamina each.
- **Beer:** +1 Strength, -1 Charisma each, up to 5. Claude's pick: the small regeneration bonus and the drunk tiers stay.
- **Burgers:** +1 Stamina each, and they still heal.
- **Energy drinks:** +50% movement speed (was +100%, your change 2026-12-17) and +100% Energy regeneration. Claude's pick: two at once don't stack. Sugar Crash stays.
- **Nic sick:** too many smokes after each other. Claude's picks: 3 active is Dizzy, 5 is Nic Sick (slower, less Energy).
- **Cancer:** a warning at 80 smokes in total, cancer at 100. It's permanent: -75% Health and Energy, until the Hospital cures it for 1 gold. Claude's pick: the cure sets the count back to 0.
- **Animals in the forest:** wolves (few, hostile) and boars. Claude's picks: boars only fight back; more wolves at night.
- **The Wizard path explains the spell book (B)** in the Teleportation lesson.
- **Divination lasts as long as you hold attack.** Claude's pick: 10 Mana a second.
- **Wizard side quests**, given during Archibald's lessons (blue markers). Claude's picks for how they work; plain shapes until your photos:
  - **The Tower of Bazel** (Mountain Start): climb it and take the scroll. Teaches **Blink**: teleport yourself where you aim.
  - **Nedward the Foul** (a hut outside the City's west gate): read three people's minds for him. Teaches **See Through**: Divination works through walls and tells you what underwear they have on (text only).
  - **The Thunder Monks** (Mountain Drive): ring three gongs within 15 seconds. Teaches **Lightning**, which jumps between enemies.

## 24. The next story arc: the Automans [For later: not built yet]

From your text in `Developer Text Folder/02. Story - Automans` (witch parts added 2026-12-15). The file has the 10 missions; this is how the three classes fit in.

- **When:** after your class path is done. The Automans are at the border, and the Subaru Templars attack the kingdom at the same time.
- **Knights and Wizards** are sent to their HQ out in the world. After its introductory quests, **Ghoulie**, the King's emissary (and really the one who rules), waits in your new lodgings there and gives the missions.
- **Witches play the same missions, undercover.** The Coven wants the Automans gone too. While the witches prepare their big ritual (mind control and beast summoning), they ask you to infiltrate the City's orders and help push back the attacks.
- **Where a Witch meets Ghoulie:** at the Gentleman's Club once it's the **Witch Club**, your hub in the City.
- **No hub yet?** The story sends you to unlock it first. That's the **Loverboy** quest (built, §26), so for Witches it's a required step before Ghoulie's missions, not only a side quest.
- **The three towns to recruit in** (mission 3): "Smallville" in your text is **Smalltowne**, the starter village we already have. Only Subadoo and Mountain Town are new.
- **Until when:** the quest line is shared up to and including "Gift of the God(s)". From "Witches rise" on, a Witch has her own version (§25).
- **Fits with what's built:** the Witch path ends with the Lord asking for the King's head (beat 22), and "Witches rise" is where that happens (§25).
- **Open:** the Thunder Monks of "Gift of the God(s)" live in a monastery on the very top of the mountain, with old Asgrath. The small courtyard on Mountain Drive (§23) is a stand-in until that's built.

## 25. The Witch's side of the later story [For later: not built yet]

From your three Witch files (2026-12-15) in the folders 04, 05 and 06 of `Developer Text Folder`. Knights and Wizards keep the versions already there.

**Witches rise**
1. Back from the Thunder Monks with the religion bar. A Witch fills hers with **her own Lord**. After a séance he meets you at midnight and explains how to summon a great **helldog**. It needs a lot of blood.
2. Two quests: steal **5 tons of blood** from the Hospital by car, and bring him **10 heads**.
3. Meet the witches in the City square and summon the helldog. It has 10 heads.
4. The Automans attack. Fight them off with the witches and the helldog.
5. The helldog turns on you: **boss fight**.
6. Retreat to the Witch Club. The Knight's Guild asks for an army. The price is the King's head, and Ghoulie agrees if it looks like an accident.
7. Go and kill the King at home. An Automan assassin was faster: kill the assassin and take the head to the club.
8. The witches knock out the guilds and tie them up. In the **Witch Club's basement** you do the hardest séance in the game.
9. The Dark Lord comes into the world. The Automans, the guards and the knights become frenzied demons, and the guilds flee. You stay, and there's a feast.
10. For the feast: gather food around the City, kill whoever is left and corrupt others.

**War with the Dark:** summon **4 demon commanders** to defend the City. Each needs a special item: from the beach, the orc camp, Thunder Mountain, and the basement of the Wizards' academy. Then a séance for each in the City square.

**The Light shines (the end):** the forces of light have killed your commanders. Flee to the King's Keep, set magical traps, and wait in the throne room. The Dark Lord betrays and kills you for your power. You play the last fight **as the Dark Lord**, with your own moves in a darker, stronger form.
- **Win:** eternal darkness, and he sits on the throne.
- **Lose:** they cut off his head, and morning light comes into the throne room.

**How it fits**
- It matches the other side: the 4 commanders you summon are the ones a Knight or Wizard hunts, and they meet the headless King at the same club.
- The séance is the dance already in the game, made harder (§14.3). Heads, blood and corruption build on the sacrificial blade, the Hospital's maternity ward heist and Corruption.
- The Witch Club gets a basement, so Loverboy (§24) is needed for this too.

**Decided (2026-12-15)**
- **After the ending** the Witch is dead and gets her special ending. After the credits she wakes up in the cottage basement at the end of the Creepy Path, where the ritual took place, and can keep playing. The game doesn't explain why.
- **The Wizards' academy** is the Wizards' HQ out in the world, not the Guild in the City.
- The jump from step 8 to 10 was a numbering slip; nothing is missing.
- "The ottomans" in step 4 is read as the Automans.

## 26. Loverboy, and the Witch Club (2026-12-15)

Your quest from `Side Quests Witches/Loverboy.txt`, finished and built first because the later Witch story needs the club (§24, §25). Claude's picks are marked; overrule anything.

1. **Sable** offers it in the Coven, once you've had Esmerelda's Frenzy lesson (pick). She teaches **Mind Control**.
2. Meet **Loverboy** in the Gentleman's Club at night: 10 silver for coming.
3. Bring him **2 women** under Mind Control. He promises 30 silver and pays 5.
4. Come back **the next night** (pick) and talk to the dancers. He beats them.
5. Beat Loverboy. He drops his wallet (1 gold) and the **Blacked Out Shades**: Witch head slot (pick), +10 Charisma, +100 Corruption.
6. The spell on the two women breaks, and they decide for themselves to stay, now that he's gone (pick). The club is yours: the **Witch Club**.

- **Mind Control** (pick): 50 Mana. Works on ordinary people in the street, not on story people, girls you can date or enemies. They follow you, two at most; cast it on them again to let them go. Only women count for the quest. In the car they catch up with you when you get out.
- **The Witch Club:** new name on the front, open day and night for you (pick), the two women and two witches (**Ivy** and **Belladonna**) as new dancers, and a statue of the Dark Lord. The basement comes with "Witches rise".
- **If you go down in the fight** you wake up in the Hospital and can confront him again.

## 27. Quest icons above people's heads (your design, 2026-12-15)

| | There's something for you | Ready to turn in |
|---|---|---|
| **Main quest** | yellow **!** | yellow **X** |
| **Side quest** | blue **!** | blue **X** |
| **Job** | a contract (a sheet of paper) | grey **X** |
| **Date** | pink heart outline | filled pink heart |

Claude's picks; overrule anything:
- **Dates:** the outline means she'd say yes if you asked her out now. The filled heart shows when she's waiting for you at the date.
- **Main quest:** the **!** also shows when someone has the next step for you, such as a lesson. Nobody shows one when the step isn't a talk with them.
- **One icon per person.** If more apply: a date that's on now, then main, side, job, and asking out last.
- They hide while you're talking, and beyond 60 m.
- The Job Center clerk shows hers only while it's open.
- The small diamonds that point the way stay as they are.

## 28. Signposts and map boards (your request, 2026-12-16)

So you can find your way in Smalltowne and the City. Claude's picks; overrule anything.

- **Signposts** stand at the road junctions: a wooden post with arrow boards. Each arrow points the way you have to go **along the streets**, worked out from the real roads. Up to 6 arrows, the nearest places each way. In the City there's always one to the Market Square.
- **Map boards** (E: "Look at map") open a map of that town: streets, water, the places by name, **you** as an arrow, and your quest markers in their own colours.
- **Where the boards are:** Smalltowne: by the roundabout. The City: inside the west gate, the market square, by the Wizard Guild, and the north-east junction.
- **Quests on the map** (your request, 2026-12-16): everyone in that town with a main quest, a side quest or a date for you now shows with the same icon as above their head (§27). Jobs don't.
- The map only opens at a board, not with a key. The world map can come later, with the orb.
- The club shows as "Witch Club" on the map once it's yours.
- **It changes along with the towns** (your note, 2026-12-16): nothing is drawn or pointed by hand. Junctions, arrows and the map are worked out from the roads and buildings each time a town is built, so a moved street or shop shows up right by itself.

## 29. You start every conversation (your note, 2026-12-16)

- Nobody starts talking to you because you came close. **You talk to them first (E).**
- Whoever the story is waiting for has the yellow `!` above their head; the yellow `X` when you're handing something in (after a fight, after a lesson, "back to Lance").
- The same goes for lessons, the ritual and dates (walk up to her and talk).
- Still by itself, because they're not conversations you start: fights (the wallet thieves, the Templars), and talk in the middle of a scene you already started (the Club, the Sanctum lesson, the dances on the hill).
- In code: `StoryDirector.asks(npc)` waits for you, `NPC.interact` answers it. New quests use this too.

## 30. The art style: your reference pictures (2026-12-16)

Seven pictures from you. What they have in common:
- **Simple shapes, rich textures.** Few polygons; the stone, bark and grass textures carry the detail, with light and shadow painted in.
- **One colour mood per place,** strong and dark, with fog that swallows the distance.
- **One or two light sources that pop:** the moon, a lit window, a glowing well.

| Picture | Use |
|---|---|
| Stone cottage on a hill, big moon, blue-purple clouds | Morwen's cottage at the end of the Creepy Path |
| Green forest lane, huge trees, blue light at the end | The Creepy Path |
| Graveyard, stone path, purple fog | The graveyard, the Creepy Path |
| Skeleton in a robe, cobbled village street, purple fog | Villages at night; how characters should look |
| Black car, purple sky, pixel moon | Night driving |
| Red well with a pentagram | The Coven and Dancing Hill |
| Cans, smokes, pool table, grain | Items up close, the Club. Our own brands, never real ones |

**Maps (your note, 2026-12-16):** the hand-drawn maps are rough outlines. Layouts may change so the world flows better, without adding many things you didn't ask for.

**Decided (your note, 2026-12-16): two styles, one rule.**
- **World and environment: smooth.** Ground, walls, trees, buildings, sky.
- **Characters and anything you can use: pixelated.** People, enemies, items, doors, cars.
- This replaces the "Retro look" of §1 (the whole world at 360 lines) once the test on the Creepy Path looks right.

**Built as the style test (2026-12-16; my picks, overrule anything):**
- **Textures:** 17 world pictures, painted by `tools/make_world_textures.gd`. No Meshy credits, no downloads.
- **The Creepy Path:** a bending cobbled path, big old trees, low grassy banks, 8 graves in front of the cottage, glowing plants, a stone cottage with a slate roof and lit windows.
- **Mood:** blue-purple fog closes in as you walk in. At night the moon hangs over the cottage.
- **Everywhere:** clouds in the sky and a real moon at night.
- **Pixels:** people, animals, cars, doors, your arms and everything you can use. "Retro look" in Options turns only that off.

**Approved (2026-12-16): you like the Creepy Path.** Your notes: the trees were hollow (fixed), the plants too light (darker now), the path may get more variety later.

**Smalltowne: the same style, but light and safe (your pictures: `reference/art/`).**
- **Houses:** plaster with timber, a stone foot, arched windows that light up at night, and crooked roofs with each its own colour.
- **Ground:** warm cobbled streets, dirt paths, grass and flowers along them. No painted lane lines, except the drive-through's arrows.
- **Trees:** big leafy ones; the park's are in pink blossom.
- **Light:** wooden lantern posts and a lantern by each door. Nights are clear blue with stars, not foggy purple.
- The layout didn't change.
- **Their own design (your note):** MagicBurger and the nightshop don't use the standard house style. Both are built in Smalltowne (§30.4).
- Any place can use this style: `WorldLook` has the shared pieces, `TownLook` is Smalltowne's version.

**Pixel size (your note, 2026-12-16):** 360 rows on the screen, the same as the old retro look, without a dot pattern. 270 rows was too coarse.

### 30.1 The road to the City, and the Black Forest (your two forest pictures, 2026-12-16)

- **The whole road is in the smooth style:** cobbles all the way from Smalltowne to the City, with earth and moss creeping in at the edges. Moss in the forest, meadow at Mountain Start, bare rock on Mountain Drive, with a low stone wall instead of the guard rail.
- **The Black Forest:** tall reddish trunks under layers of leaves, ferns, bushes, fireflies and a green haze by day. Purple fog at night. The haze starts past Smalltowne, so the town stays light and safe.
- **Six pretty places** beside the road, about every 350 m. Each has a path that leaves the road and comes back:
  - **Forest pond** (2): a pond with stepping stones, a hollow stump and a fallen trunk.
  - **Forest glade** (2): a huge stump with its rings showing, boulders and beams of light.
  - **Fallen giant** (2): a fallen tree you walk under, with a small pond.
- The ponds are shallow: you can wade through. Animals don't appear in them.
- A lantern marks the turn-off to the Creepy Path.
- New textures: redwood, moss, forest_path, canopy, fern, pond, rings, boulder.
- **[Open]** Nothing to do at these places yet; they could hold quests, loot or dates later.

### 30.2 The Deep Black Forest (your sketch `Black Forst map.jpg`; built 2026-12-16)

Join 3 on the world map (§31): a track off the left side of the forest road, about halfway. The area is about 440 m deep and 340 m wide. Layout from your sketch, with **Claude's picks; overrule anything**:

- **The main track** runs from the road, past everything, to the far south-west corner. A signpost stands where it splits.
- **The Great Oak:** a giant tree (trunk about 11 m thick, 50 m tall) in a big clearing with an old fence full of gaps. A path goes round it.
- **The Glowing Pond**, beside the oak: it glows blue-green, with glowing mushrooms round it. You can wade through.
- **The Pack of Wolves**, on the other side of the oak: a den of rocks and bones. 4 wolves, 6 at night. They only come for you if you get close, so you can reach the oak without a fight. (Pick: this is where the werewolf quests start later.)
- **The Druid Rave:** a ring of standing stones north of the track. From Evening to Midnight the stones and beams of light change colour and the druids dance; by day a couple of them are left. They're friendly. You come in by the south side, and a second gap leads to the oak's clearing.
- **The Goblin Camp**, south of the track: tents, crates and a campfire inside sharp stakes. 5 goblins, who attack if you come close.
- **Skulls, and bodies on sticks:** along the end of the main track. On your sketch they mark the start of the Creepy Path; that starts further south in the game, so here they mark the edge of the forest. (Pick: the track ends there for now.)
- **[Open]** Music for the rave, quests and loot for each place, and whether a path should go on to the Creepy Path.

### 30.3 The City: your three pictures (2026-12-16) [Built: textures and feel; redesigns later]

What's in them, and what the City takes from each:
- **The river and the castle:** a purple evening sky; a big dark castle with thin pointed towers on the hill above everything; a huge stone bridge over the river with a small arched one behind it; crooked houses stepping up the slope; a heavy wooden lantern post on a stone foot; low stone walls with posts along a cobbled road.
- **The round tower house:** grey stone blocks; a round tower with a wide pointed roof of green mossy shingles; deep arched windows with warm light; ivy round the door, worn stone steps; a small stream with little falls beside a winding cobbled path; violet clouds and stars.
- **The village street:** tall timber houses that lean over the street on a stone ground floor; torch-like lamps on poles; a round stone tower at the end of the street; mossy cobbles with grass between them; steps up to the doors; chickens; a deep blue night.

**In short:** darker, taller and older than Smalltowne. Stone below, timber above, pointed green-grey roofs, warm windows and lanterns against a purple-blue sky, and a castle you can see from everywhere.

**Built (2026-12-16):** you asked for "just the textures and feel", so every street, shop and door stays where it was. `CityLook` says what things look like; `City` still says where they are. Claude's picks; overrule anything:
- **Terrace houses:** 24 different ones. Most have a stone ground floor with timber floors leaning over the street; some are all stone, with a round tower on the corner.
- **Shops and halls:** steep slate roofs with small gables, arched windows in stone walls, ivy, a wooden name board and a lantern by the door.
- **Streets:** cobbles with moss and grass growing in from the sides; dirt lanes; low stone bridges with posts; stone quays along the canals.
- **Lamps:** iron posts with a glowing cup.
- **The castle:** stands on a hill north of the wall. Only to look at: you can't get there yet. A placeholder: the real Keep must feel just as huge (§48.17).
- **The mood:** violet evenings and clear purple-blue nights full of stars, with less fog than elsewhere so the castle stands out.

**Later:** MagicBurger and the night shop get their own design; a huge bridge, streets that climb, little waterfalls and chickens are redesigns.

**Later (your note, 2026-12-19):** normal maps for the textures, so stone, wood and cloth catch the light. [Not started]

### 30.4 The burger and the shops: your pictures (2026-12-16)

The pictures are in `reference/art` (only on your computer, they're other people's work). No real brands: every name, logo and poster is our own.

- **The burger [Built]:** eight-sided buns with sesame, lettuce, tomato, cheese with hanging corners and a patty, painted in big pixels. Made in Blender by `tools/make_burger.py`. You hold it when you eat a Magic Burger or a Car Burger.
- **Gas station, Last Stop [Built in Smalltowne]** (`GasStation`):
  - **The shop:** low and wooden, with a shingle roof that sags a little, a lit blue sign, a red door that stands open, a bench, an ice box and pumpkins. Inside it's warm wood under two green lamps, with smokes, beer and crisps behind the counter.
  - **The yard:** two pumps on a concrete island (a made-up brand with a dragon's flame), and a tall post with two lamps. From the Evening until Sunrise they shine beams of light, with moths in them. Green trees stand round it and a few loose green leaves lie on the yard (no autumn: your note, 2026-12-17).
  - **Mountain Start and the City's gas stations [Planned]:** the same look later. They keep their old look for now.
- **Night shop, MysticalEast [Built in Smalltowne]** (`NightShop`):
  - **Outside:** a bright light in the dark. A glowing purple band with the name round the building, under a dark roof with turned-up corners. Big windows, a pink neon 24/7, one lit drink machine (just for looks), one bin that looks at you, posters, and a tall sign with an eye by the street.
  - **Inside:** narrow aisles between full shelves, strip lights on the ceiling (one of them flickers), cold green light. Behind the counter is what's really for sale: smokes, beer and energy drinks. The 32 products and the posters are made up and painted by `tools/make_shop_pictures.gd`.
  - **One machine, one bin (your rule):** every MysticalEast gets one drink machine and one bin, never two. Smalltowne has the **purple** one, left of the door. The City's shops have the **blue** one, right of the door.
  - **The City's night shops [Built 2026-12-17]:** all three have the same look, with the **blue** machine and one bin. Claude's picks; overrule anything: the one in the north-east was a closed front and is open now; that one and the one by the big parking lot have six marked parking spaces in front; the one in the shady district has none, it stands on the dirt.
- **MagicBurger [Built in Smalltowne]:** very bright and cheerful, by day and by night (`BurgerBar`). A wide red roof with a strip of light under its edge, green window frames, brown brick below, and big windows with a giant turning burger, drinks and fries. Our own sign: purple with yellow letters and stars, and a giant burger in a wizard's hat on the roof. Inside: red and cream floor tiles, red seats, a long counter, a kitchen and lit menu boards with only what they really sell. Outside: red and yellow parasols on the terrace, and a lit menu where you drive in. The place, the counter, the terrace and the drive-through lane are where they were.
  - **The City's MagicBurger [Built 2026-12-17]:** the same look, with a terrace up to the big parking lot. Claude's pick: it has a working drive-through too (a lane round the back), so you can get a Car Burger in the City.

## 31. The whole world: what connects and what's walled off (your map, 2026-12-16)

The map: [world_map.png](world_map.png). What's built is drawn from the game's real shapes. The dashed zones are where **you drew them** on 2026-12-16; this replaces the region layout in §15.0 where they differ. Redraw it with `borders_test` (saves the shapes) and `node tools/draw_world_map.js`.

**Good to know:** the City is turned about 70° in the real world, so its "west gate" really faces south.

**Decided (2026-12-16):**
- **Wizard Town** is a big magical city, all about wizards, with the Wizard Academy (their HQ) inside. Made much bigger on 2026-12-19 (1250 by 900 m), see §48.9.
- **Two big loops:** Mountain Drive, Mana Well, Wizard Town, South Farms, City; and Smalltowne, magic race track, the elves, Dragonfields, Wizard Town.
- **Gates keep the Dragonfields and Wizard Town shut** so players don't get there too early (17 to 20).
- **The Tower of Bazel** moves off Mountain Start to its own place past the Mana Well. It has to be **huge**, so you see it from the main road and wonder how to get there: 1800 m tall, see §48.11. Until it is built the old one stays.
- **Mermaid Waterfalls** are on the coast, up the beach from the Beach.
- **Mountain Town** sits between the City Outskirts and the Mountain Peak.
- **Past Subadoo:** Subaru Mountain, and the huge **Automan Desert** (§48.5) with the **Automan Outpost**. Go in by the road, or sneak in through the **Secret Tunnels**.
- **King's Keep, Goblin Forest, Orc Camps and Mud Swamps** stay where they were. (Built a little closer to Smalltowne, so you don't walk an empty road: §33. King's Keep moved next to the City on 2026-12-19: §48.17.)
- **The Gnome Wizard** lives on the east side of the Black Forest road. A path runs from there to the **Gnomes**, in the middle of the wild forest. From the Gnomes, one path goes north to the Tower of Bazel and one south-east to the elves.
- **Lake Sally, the Grand Lake** (your fourth map, 2026-12-16): a big lake (about 1,150 by 830 m) against the west side of Wizard Town, between Mountain Drive, South Farms and the Mana Well. The old wizard town stands under the water (side quest "Sally"); people who want to find it wait on the planks by the shore. It replaces the "steep drop" there.
- **Mob zones** (your fourth map): 14 places off the roads where mobs keep coming back, so you can **farm** them. Mostly animals, or mobs that belong to that area. **Which mobs go where:** Claude's picks in §48.22; overrule anything.
- **Your fifth map (2026-12-17):**
  - **The Hunter** lives in the mob zone east of the Black Forest road, between the Deep Black Forest and the Coven, with a short road to the house. From there a path goes on to the Gnomes. This is the Hunters Lodge of the Boar Hunt (design: §36).
  - **Boars** live round the Hunter and in the Gnome Forest.
  - **Water elementals** live on the south shore of Lake Sally, along the road from the Mana Well to Wizard Town.
  - **Dragonkin** live in the west of the Dragonfields (§48.12).
  - Six more mob zones without a name yet: one along that same road (south side), two on the way to the Tower of Bazel, one south of the Dragonfields and two by the elves. So there were 22 zones; two of them went into the Dragonfields on 2026-12-19, three more into the Gnome Forest. So there were 17, A to Q on the world map (§48.22), and 51 since every zone has its own (§48.24).
- **The cool location** is the **elves' town** (decided 2026-12-19, §48.14).

| # | Join | Now | Plan |
|---|---|---|---|
| 1 | Smalltowne - Black Forest | Open | Stays |
| 2 | Black Forest - Creepy Path, Coven, Dancing Hill | Open | Stays |
| 3 | Black Forest - Deep Black Forest (Great Oak, pond, wolves, druids, goblin camp) | Open (§30.2) | Stays |
| 4 | Mountain Start - Beach, then Mermaid Waterfalls | Barrier | Beach Drive, then a path up the coast. Maps: §48.1, §48.2 |
| 5 | Mountain Drive - City west gate | Open | Stays |
| 6 | Smalltowne south-west - Goblin Forest | Open (§33) | Stays |
| 7 | Goblin Forest - Orc Camps | Open (§33.1) | Stays |
| 8 | Goblin Forest - Mud Swamps | Open (§33.2) | Stays |
| 9 | Smalltowne east - Witches' Camp | Barrier | Road east (§48.15) |
| 10 | City - Knights HQ | No gate yet | Gate built by the sparring field (§38), shut for now |
| 11 | City Keep road - King's Keep | Barrier | Up the hill |
| 12 | City East road - Outskirts, Mountain Town, Mountain Peak | Barrier | One road north, zones against each other |
| 13 | City Avenue - East Farms, then Subadoo | Barrier | Winding road. Subadoo's map: §48.3 |
| 14, 15 | City South and South-West roads - South Farms | Barriers | A loop through the farms |
| 16 | Mountain Drive - Mana Well, then the Tower of Bazel | Open to the Mana Well (2026-12-17); shut beyond it | The Tower road opens when the Tower is built (§48.11) |
| 17 | Mana Well - Wizard Town | Not built | **Gate** |
| 18 | South Farms - Wizard Town | Not built | **Gate** |
| 19 | Wizard Town - Dragonfields | Not built | **Gate** |
| 20 | The elves - Dragonfields | Not built | **Gate** (§48.14) |
| 21 | Black Forest - Gnome Wizard, then the Gnome Forest | Nothing there | New turn-off, then scrambled mud paths (§48.13) |
| 22 | Gnome Forest - Tower of Bazel | Not built | Scrambled mud path (§48.11, §48.13) |
| 23 | Gnome Forest - the elves | Not built | Scrambled mud path (§48.13) |
| 24 | Mountain Drive - Lake Sally | Not built | Steps down the cliff, on foot (§48.10) |
| 25 | South Farms - Lake Sally | Not built | Farm track to a pier |
| 26 | Mana Well - Lake Sally | Planks built; the lake isn't | Boats at the planks |
| 27 | Wizard Town - Lake Sally | Not built | **Gate**, opens with 17 and 18 |
| 28 | Gnome Forest - magic race track | Not built | Scrambled mud path (§48.13) |
| 29 | Witches' Camp - First Elf Town | Not built | Old road over a bridge (§48.15) |
| 30 | First Elf Town - magic race track | Not built | The Light Gate (§48.15) |
| 31 | Magic race track - the elves | Not built | The magic main road (§48.15) |
| 32 | Automan Desert - Templar HQ | Not built | Road north out of the desert (your drawing, 2026-12-19) |
| 33 | The elves - Beetleham | Not built | Long road south-east (your drawing, 2026-12-19) |
| 34 | Smalltowne - Starting Crater | Nothing there; the old starting hill stands inside Smalltowne | Dirt road south (your request, 2026-12-19) |
| - | Black Forest - the Hunter, then the Gnomes | Open to the Hunters Lodge (2026-12-17); shut beyond it | A forest path to the Gnomes (your fifth map) |

**When the gates open [Proposed, Claude's picks; overrule anything]:**
- **Wizard Town (17, 18):** after the first training quests at the Wizard's Guild in the City (as decided on 2026-12-11). Knights and witches get in later through the main story.
- **Dragonfields (19, 20):** after Wizard Town, with the first dragon quest. Map: §48.12.

**The gates still hold:** the gnome paths reach the Tower, the Mana Well and the elves, but every way into Wizard Town and the Dragonfields still goes through 17 to 20.

**[Open]** Who the Gnome Wizard is and what they and the Gnomes want, and what you do at the Mana Well, Subaru Mountain and the Dragonfields.

**Walled off, for good:** everything else. [Proposed] You never see an invisible wall: each edge gets something that looks like a reason. Thick trees and rocks in the forests, cliffs along Beach Drive, rock on one side and a drop on the other along Mountain Drive, deep swamp and sea in the south and west. Where a road will open later, there's a gate or a barrier.

**Checked:** `borders_test` walks round every built border. It found holes on the steep parts of Mountain Drive and behind the Thunder Monks, where the invisible walls floated above the ground; fixed.

## 32. Granny Smallville (2026-12-16) [Built, lines approved]

Your quest from `Side Quests Smallville-City/Granny Smallville.txt`. Claude's picks are marked; overrule anything. All lines: `data/dialogue/granny.dialogue`.

1. **Granny** sits on a bench in Smalltowne's park, knitting (pick). She hasn't heard from her grandchildren since they moved to the City. Offered to Knights and Wizards, once you have your class (pick: the sweater depends on it). Witches only get a short chat.
2. **Waldo and Nancy** own **Strange Potions** in the City's shady district (pick: that building is already there; it becomes a shop you can walk into). Before you've helped them they only sell the Mana Potion and deny everything.
3. **Three jobs, in any order** (all three can run at the same time):
   - **The stolen supplies (30 silver):** beat 7 thugs in their squat at the end of the shady street (pick), take the box, bring it back.
   - **The unhappy customer (30 silver):** **Boris** (pick) is a boar in the forest outside the City walls. Give him the potion; he's furious; get another one at the shop; turn him back; report.
   - **The delivery (50 silver):** bring the potion of instant death to the witch **Mildred** (pick), among the trees of the Black Forest. She pays, then attacks. Win and report.
4. **They thank you** and the illegal potions go on sale.
5. **Back to Granny:** **Grandma's Knitted Sweater**. -1 Charisma; +10 Strength for a Knight or +10 Intelligence for a Wizard; Grandma's blessing: 50% more silver from jobs and quests while you wear it. Chest slot (pick).

- **The illegal potions (picks; your text doesn't name any):**
  - **Rage Juice**, 15 silver: +25 Strength, -10 Charisma for 2 minutes.
  - **Big Brain Brew**, 15 silver: +25 Intelligence, -10 Strength for 2 minutes.
  - **Boar Potion**, 25 silver: you're a boar for 1 minute. Much faster, but you can't talk, hit or use things.
  - **Instant Death**, 50 silver: it does what it says. To you. You wake up in the Hospital.
- **If you go down** in a fight, you wake up in the Hospital and can try again (pick).
- **The seven thugs** come at you three at a time; the rest watch until it's their turn (pick). Lose or run away and all seven are back.
- **Mildred** throws magic. If she beats you or you run, she waits for you and has a line for it.
- **Quest icons:** blue, as for all side quests (§27). You always talk first (§29).
- **Code:** `GrannyQuest` (the quest), `PotionShop` (the shop and the squat), test `granny_test`.

## 33. The Goblin Forest (2026-12-17) [Built; details are Claude's picks]

The map: [goblin_forest_map.png](goblin_forest_map.png), redraw with `node tools/draw_goblin_map.js` (writes an svg). 440 by 340 m, like the Deep Black Forest. Overrule anything.

- **In and out:** in from Smalltowne (north-east, join 6); out to the Orc Camps (south-west, 7) and the Mud Swamps (south, 8). The orcs' gate is open; the one to the swamps is shut until those are built.
- **Goblin Town** in the middle, with the **Junk Tower** (a tall tower of stolen things) you can see from far away. A market and a fighting pit. Three ways in: the east gate, the west gate and a hole in the fence.
- **A river** with three crossings: the toll bridge, a fallen giant tree and stepping stones.
- **Two loops** round the town, so you never have to walk back the same way. It gets harder from north-east to south-west.
- **Places:** Knights' camp (safe, §10), robbed wagon, glowing mushrooms, old watchtower, waterfall cave, boar pens, woodcutters, war camp, the dump.

**Built (2026-12-17), with the Black Forest's trees and textures.** Claude's picks; overrule anything:
- **Where it lies:** right against Smalltowne's west side. The road that was closed now goes straight in, so there's no empty road between them. The Orc Camps moved along and start where the goblins' road ends. On the world map it was drawn a little further away.
- **Who's there:** 47 goblins in 9 groups. Easy near Smalltowne (2 at the toll bridge, 4 at the mushrooms), medium in the middle (5 at the boar pens, 5 woodcutters, 19 in Goblin Town), hard in the war camp (10 Goblin Warriors: 55 Health, hit for 8). Plus 4 boars. They work like the orcs: there while you're near, back after you've been away.
- **Knights' camp:** 3 friendly knights and a free bed. Their lines are **drafts for you to approve** (`KNIGHT_LINES` in `goblin_forest.gd`). The camp's story still needs its own talk (§10).
- **Waterfall cave:** a chest with 150 silver, once.
- **Old watchtower:** 23 m high; you can walk up and look over the trees.
- **Nothing to do yet** at the market, the fighting pit and the toll (the bar stands open): those wait for quests.
- **Code:** `scripts/levels/goblin_forest.gd`, `goblin_land.gd` (the land), `goblin_places.gd` (the places), `goblin_look.gd`, `scripts/npc/crowd.gd` (groups of people), `scripts/world/treasure_chest.gd`. Test: `goblin_test`.

### 33.1 The Orc Camps (2026-12-16) [Built; details are Claude's picks]

The map: [orc_camp_map.png](orc_camp_map.png), redraw with `node tools/draw_orc_map.js` (writes an svg). 460 by 380 m. Same ideas as the Goblin Forest, but a muddy warzone: the orcs break everything, their own things too. Overrule anything.

- **In and out:** one way in, from the Goblin Forest (north-east, join 7). Rocks all round the edge.
- **No man's land** comes first: trenches, stakes, craters and wrecks. Goblins and orcs fight each other here, so you can join in or sneak past.
- **Catapult hill** throws rocks at the road. Beat the orcs there and it stops.
- **The big ditch:** a river of mud with three crossings: the drawbridge, a fallen siege tower and loose planks.
- **The Orc Fort** in the middle, with **the Big Orc**: a giant wooden statue of their chief that you see from far away. They keep smashing it and building it again; one arm lies on the ground. Three ways in: the gate, the breach (a hole they made themselves) and the drain.
- **Two loops** round the fort, meeting at **Skull Hill** in the south-west, where the **War Chief** (boss) is. It gets harder from north-east to south-west.
- **Party Orcs** in the south-east, from your quest `Side Quests Orcs/Purp.txt`. Friendly; the only green spot; a safe place to rest.
- **The black altar**, at the end of a hidden trail: for the item you need from the orc camp in "War with the Dark".
- **Other places:** burnt village, war beasts, prison cages, mud wrestling.

**Built (2026-12-16), in the look of your three pictures:** grey ash land, heavy fog, tall pointed rocks, split dead trees, crows, reeds and pale pools, and a ruined castle that the orcs patched up with logs. Numbers to change as you like:
- **Getting there:** through the Goblin Forest; its road goes on into the camps.
- **Who's there:** 49 orcs, 5 goblins, 3 war beasts (150 Health, hit for 16), the War Chief (480 Health, hits for 20) and 6 Party Orcs. Groups only exist while you're near. Who you killed comes back after you've been away.
- **Catapults:** a rock every 7 to 11 seconds while you're on the roads in no man's land. A dark spot shows where it lands; 22 damage. Beat the 4 orcs on the hill and it stops.
- **Party Orcs:** a free bed in the blue tent. Their lines are **drafts for you to approve** (`PARTY_LINES` in `orc_camp.gd`).
- **Nothing to do yet** at the black altar, the cages and the mud ring: those wait for quests.
- **Code:** `scripts/levels/orc_camp.gd`, `orc_land.gd` (the land), `orc_places.gd` (the buildings), `orc_look.gd`, `orc_kit.gd`, `orc_catapult.gd`, `scripts/npc/orc_people.gd`. Test: `orc_test`.

### 33.2 The Mud Swamps (2026-12-17) [Built; details are Claude's picks]

The map: [mud_swamps_map.png](mud_swamps_map.png), redraw with `node tools/draw_swamp_map.js` (writes an svg; it also checks that you can reach every place without deep water). 460 by 420 m, south of the Goblin Forest (join 8). Your words: a more open area, hard to navigate, only animals, a witch's hut in the very south, no roads. Overrule anything.

**A different idea behind it.** The goblins and orcs have a town in the middle, with roads, gates and loops that lead you there. The swamps don't lead you. Nobody lives here, so nothing was made for you: no roads, signs, gates or fences. You find your own way by looking at three things:
- **The ground.** Firm ground is light green and dry. Wet mud with reeds slows you down. Deep water is dark: you sink, lose some Health and are back where you last stood firm.
- **The animals.** Herons only stand where you can wade. Fireflies hang over deep water. Frogs sing, and go silent when something dangerous is near.
- **The landmarks.** From each one you can see the next: the **Leaning Tree** (climb it to look round), the **Ribs** (the bones of something huge) and the **Split Rock**. All of them point south, to the Purple Hollow.

**The land:**
- The goblins' river comes in at the top and falls apart into slow streams and six lakes. You cross water about three times on the way to the hut, and each time there is more than one way over.
- **Crossings nobody built:** seven shallow spots, a beaver dam, and the **Old Turtle**: a giant turtle whose back is a bridge. Some days it lies somewhere else.
- **It gets darker to the south.** The north is open and green, with few trees. The south is your picture: big trunks, purple leaves overhead, blue-green mist, and water with glowing purple and orange veins.
- **The Purple Hollow:** a pool under a roof of purple leaves, the last place before the hut. From there, roots just under the water lead to the hut.
- **The witch's hut** stands alone on an island in the last lake. The green light in its window is the only light made by a person.

**Time of day changes the way.** In the Morning the mist is thick and you can't see the landmarks. At Midday you see far. At Night it's dark, but the veins glow, so deep water is easiest to see then.

**Only animals:** boars at their wallow (5), snakes (4), leeches in the mire (6), crocodiles (4, the dangerous ones: they stay in deep water and can only grab you near it), and harmless frogs, herons, beavers, magpies and the turtle. Most leave you alone if you stay off their spot.

**A reason to look round:** the magpies' nest in the far south-east is full of stolen shiny things (silver, once).

**How it works now (built):**
- Deep water costs 10 Health, but it never kills you. Mud makes you walk slower.
- The Old Turtle lies in the stream; every third day it lies out in the crocodiles' lake. It only moves when you're far away.
- Crocodiles only come for you when you're in or right by their water. Snakes and leeches only if you come within 9 m.
- The game has no sound yet, so the frogs puff up their throats and say "ribbit" above their heads. Pairs of frogs sit near the crocodiles, snakes and leeches; when they're silent, look out.
- The magpies' nest has 120 silver, once. Knocking at the hut says "Nobody's home."
- The goblins' gate stands open, with their sign "Too muddy."
- **Code:** `scripts/levels/mud_swamps.gd`, `swamp_land.gd` (the land), `swamp_places.gd` (landmarks), `swamp_look.gd`, `swamp_life.gd` (the rules), `scripts/world/swamp_critter.gd`, `swamp_bird.gd`, `old_turtle.gd`. Test: `swamp_test`.

**For you to decide:** who the witch is, and what she wants. Until then her light is on and nobody's home.

## 34. Smalltowne: how to make the town better (2026-12-16) [Steps A, C and D built; people's days not yet]

**Built (2026-12-16, your go):** the statue and fountain in one (about 14 m), 9 homes with shut doors (the one by the park can become yours later), 3 market stalls and a notice board (only to look at for now), Back Lane with gardens and 4 chickens, the town gate with fewer trees in the view from the hill, the field with the scarecrow (somewhere else every day), the goblin warning post, and the house with the closed curtains where someone peeks out. The goblin camp for jobs moved from (70, 34) to (100, 40), away from Back Lane. Code: `scripts/levels/town_places.gd`.

**Not built yet, on your word:** people's days. Also still to do: the other small things (E) and the town remembers (F).

The map: [smalltowne_ideas.png](smalltowne_ideas.png) (pink is new), redraw with `node tools/draw_smalltowne_ideas.js`. Your own layout stays as it is.

**What works:** the roundabout, three shops you recognise at once by colour and shape, the warm night light, the blossom park, the signposts.

**What's missing (measured in the game):**
- **The square is open.** About 53 m across with walls 4 to 7 m high, and buildings on only about a quarter of its edge.
- **Hardly anyone lives there:** 16 people and 2 homes (Rosie, the horse breeder).
- **Nobody goes anywhere.** Everyone stands on the same spot, day and night.
- **Every road is a dead end from the square;** no way round except the drive-through.
- **The middle is weak.** The fountain and statue stand side by side, still in the plain test look, and are lower than the Tavern.
- **No first view.** From the starting hill the trees hide most of the town. The dirt path to the horse breeder is about 60 m of nothing.

**Plan, biggest win first:**
1. **The square:** one tall centrepiece (statue and fountain in one, about 12 m), 5 small houses in the gaps, 3 market stalls.
2. **People with a day:** morning at the fountain and the stalls, midday at MagicBurger, evening in the Tavern, night at home with the lights on. Quest people stay easy to find.
3. **Back Lane:** a crooked lane with 4 homes and vegetable gardens, so there's a loop.
4. **The ways in:** a clear view and a town gate from the hill, a field with a scarecrow, a goblin warning post.
5. **The town remembers:** after big story moments people say something new and small things change.

### 34.1 Smalltowne worked out further [Claude's picks; overrule anything; nothing built]

**Who lives where** (names on the map): Vex next to MysticalEast; two sisters (the Townswomen) on the other side of it; Daisy by the Job Center; the Merchant behind the stalls; Granny, Old Gerald and the Farmer on Back Lane; and one house with closed curtains, where someone peeks out when you walk past. Who that is stays open, for a later quest. Greta keeps living in the Tavern.

**A day in Smalltowne** (a day part lasts 5 minutes):

| Who | Morning | Midday, afternoon | Evening | Night |
|---|---|---|---|---|
| Granny | bench, knitting | bench, knitting | at home, lights on | asleep |
| Old Gerald | fountain | park bench, next to Granny | Tavern | asleep |
| Rosie | park | park | Tavern | asleep |
| Daisy | asleep (late riser) | MagicBurger terrace | fountain | asleep |
| Vex | asleep | at home | MysticalEast | MysticalEast |
| Farmer | gardens | gardens | Tavern | asleep |
| Merchant | stalls | stalls | Tavern | asleep |
| Sisters | stalls | Job Center queue | MagicBurger | asleep |

- **Rules:** quest people and dates go before the routine. Someone with a quest for you waits at their usual spot, and the map shows them. People never vanish in front of you.
- **Good news:** the City's people already stroll about, so most of the code exists (`NPC.stroll_to`).

**Not all on one spot, not all in the Tavern** (your remark, 2026-12-16). The table above is only where people *like* to be:
- **Places have separate spots:** each stool, bench seat, stall side and fountain edge holds one person. Taken means you pick another spot or another place.
- **Places can be full:** at most 3 townspeople in the Tavern, besides the staff.
- **Everyone has 2 or 3 choices per part of the day,** picked again each day, with a favourite. So one evening Gerald is in the Tavern, the next on his porch.
- **They keep moving:** every 1 to 2 minutes they do something else nearby (sit, look at a stall, chat with someone, get a burger, stroll a round).
- **The evening is spread out:** Tavern, MagicBurger terrace, fountain, porches on Back Lane, MysticalEast, park. At night most people are at home; only Vex and one or two others are out.

**Your own home (your decision, 2026-12-16): not yet.** The small house by the park does get built, with a shut door and no "for sale" sign, so it can become your home later. Idea for then: 300 silver, sleep for free, store things, hang up trophies from quests.

**Small things to do:**
- **Notice board** by the Tavern: small side quests from the neighbours.
- **Fountain:** throw in 1 silver and make a wish. Usually nothing happens. Sometimes it does.
- **Arm wrestling** in the Tavern, for silver. Strength helps; beer doesn't.
- **Chickens** on Back Lane. Hit one and the whole town is angry with you for the rest of the day.
- **A town cat** that follows you if you feed it, and sleeps somewhere else every day.
- **The scarecrow** stands somewhere else every day. Nobody ever mentions it.
- **Market day** every fifth day: more stalls, music, and everybody on the square.

**The town remembers:**

| After | What changes |
|---|---|
| The Tavern fight (beat 3) | A broken chair on the wall, with a sign saying who did it |
| The horses (beat 5) | Flowers on the paddock gate |
| You get the car (beat 6) | People come and look at it when you park on the square |
| The class choice (beat 13) | Gerald is scared of you as a Witch, unimpressed as a Wizard, and salutes you as a Knight |
| Granny's quest | The statue wears a knitted scarf |
| The Goblin Forest opens | The warning post gets a second, bigger warning |

**Build order:** A the square; B people's days; C Back Lane and your home; D the ways in; E the small things; F the town remembers. New lines get drafted for your approval first.


## 35. XP and levels [Planned for a future milestone; nothing built]

Your decision (2026-12-17): the game gets XP and levels. Everything below is a first proposal by Claude; overrule anything.

- **You get XP for** finished quests (the most), beaten enemies, jobs, lessons, and finding a new place for the first time.
- **A level gives** a little more Health and one point to put in a stat you choose. Lessons, spells and gear stay the main way to grow, so levels support them and don't replace them.
- **The mob zones get a level range** (§31), so the map shows where to go next: boars round the Hunter are easy, Dragonkin are hard. This also makes farming worth it.
- **Enemies far below your level** give almost no XP.
- **You never lose XP or a level.** Not by dying, not by changing.
- **On screen:** a thin bar at the bottom, and "Level 5" when you get there.

**For you to decide:** the highest level, whether the main story needs certain levels, and whether gear does.


## 36. The quest hubs: the Hunters Lodge and the Mana Well (2026-12-17) [Approved by you; both are built]

Two small zones, 380 by 300 m each, where you pick up quests and farm what lives around them. Maps: [hunters_lodge_map.png](hunters_lodge_map.png) and [mana_well_map.png](mana_well_map.png), redraw with `node tools/draw_hub_maps.js` (writes svgs). Overrule anything.

**How a hub works (the same for both):**
- **A safe middle:** a quest board, someone who buys what you bring, a free bed and parking. No mobs come there.
- **Hunting grounds around it,** each less than a minute's walk from the board, from easy to hard. There's no path to them (your change, 2026-12-17): you walk through the woods, and a signpost by the board points the way to each.
- **The board** has three quests at a time, new ones every day: "Beat 8 boars" and so on. You can do them as often as they come up. The counter shows on screen.
- **Mobs come back** about two minutes after you beat a group, but never while you're looking at the spot or standing close to it.
- **Two ways to earn:** silver for the quest, and the things mobs drop (pelts, tusks, mana drops), which you sell at the hub.
- **You become a regular:** after 5 and 15 finished quests the hub sells you better things.
- **Later, with XP (§35):** these are the first two farming spots; the lodge for low levels, the well for higher ones.

### 36.1 The Hunters Lodge [Built 2026-12-17]

- **Where:** right against the east side of the Black Forest road, so there's no empty road to it. The road goes on to the Gnomes; it's closed there until they're built.
- **The lodge:** a big, warm log cabin with giant antlers over the door, and smoke you can see above the trees. Inside: a fireplace, a long table, beds and a **trophy wall**. The wall starts almost empty and fills up with what you have beaten. After the Boar Hunt the giant boar's head hangs there.
- **The yard:** the hunt board, a campfire with hunters round it, a **shooting range** (guns are the hunters' thing), a **dog kennel** and the **pelt shed**, where you sell pelts and tusks.
- **The grounds:**

| Ground | Animals | How hard |
|---|---|---|
| Acorn Oaks | 6 boars, who only fight back | Easy |
| The Wallow | 6 angry boars, who come for you | Medium |
| Wolf Rocks | 5 wolves and their den, across the stream | Medium |
| The Broken Wood | 4 big tuskers; they knocked the trees over | Hard |
| In the east | Deer. They only run away: practice for your gun | Harmless |

- **High seats:** four wooden towers you can climb. Boars can't reach you, so you can shoot from there. Wolves wait at the bottom.
- **As built (Claude's picks):** seven quests take turns on the board: 8 boars (45 silver), 12 boars (75), 5 wolves (50), 3 tuskers (80), 2 deer (40), bring 5 boar pelts (70) or 4 wolf pelts (85). You can have one at a time, and each one once a day.
- **What you can sell at the pelt shed:** boar pelt 8 silver, boar tusk 6, deer pelt 10, wolf pelt 14, big tusk 22. It sells Hunter's Stew (15 silver: +3 Health a second and +2 Strength for 5 minutes), Boar Boots after 5 quests (120) and a Wolf Coat after 15 (300).
- **Trophies:** deer 3, wolf 5, boar 10, tusker 5, crocodile 1, swamp snake 5. The big empty plaque in the middle is for the giant boar.
- **Waiting for you:** the hunters have no names yet and their lines are drafts (`hunters_lodge.gd`, HUNTERS).

### 36.2 The Mana Well [Built 2026-12-17]

- **Where:** on the crossing of three roads: Mountain Drive, the Tower of Bazel, and Wizard Town (gate shut, join 17). From Mountain Drive you drive about 850 m down, with Lake Sally and the Tower in view all the way.
- **The well:** a huge round well on stone steps, with standing stones round it and light coming out. At Night the light goes straight up into the sky, so you can find it from far away. The road goes round it.
- **What it does:** press E to drink: your Mana is full. Once per part of the day. The keeper's sign says "One sip each."
- **Why "one sip":** mana water makes things grow. Wherever it runs over, the flowers, mushrooms and snails are **giant**. So you see for yourself what happens to a boar that drinks too much, before the fight starts.
- **The Keeper** lives in a giant mushroom with a spare bed, looks after the board and buys mana drops. The **bottle cart** sells mana water to take with you.
- **The planks** in the lake: the people waiting to find the old town (side quest "Sally") stand here.
- **The grounds:**

| Ground | Who | How hard |
|---|---|---|
| Drowned Meadow | 6 small water elementals | Easy |
| The Shallows | 6 water elementals | Medium |
| Stone Meadow | 8 boars | Medium |
| The Spill | 3 big water elementals; they drank from the well | Hard |

- **Water elementals:** made of water, with things from the lake floating inside them (a boot, a fish, a traffic cone). They throw water that pushes you back. Beaten, they fall apart into a puddle. Magic and guns use Mana and the well gives it back, so this is the place for both.

- **As built (Claude's picks):** six quests take turns on the board: 6 small elementals (50 silver), 6 water elementals (80), 12 elementals of any size (110), 2 big ones (100), 8 boars (50), bring 6 mana drops (80). You can have one quest from the lodge and one from the well at the same time.
- **What you sell and buy:** the Keeper pays 7 silver for a mana drop and 25 for a big one. The bottle cart sells Well Water (20 silver: +50% max Mana for 5 minutes; your change, 2026-12-17, so it differs from the Mana Potion, which gives Mana back fast) and Mana Potions, Rain Boots after 5 quests (140) and the Keeper's Cloak after 15 (340).
- **The gates** to Wizard Town and the Tower of Bazel are shut.
- **Waiting for you:** the Keeper has no name yet, and the Keeper's and the bottle seller's lines are drafts (`mana_well.gd`, KEEPER and SELLER). Nobody stands on the planks yet; that comes with the Sally quest.

### 36.3 The Boar Hunt on these maps [Built 2026-12-17]

Your quest, step by step (`Side Quest Hunters/Boar Hunt.txt`). Where it isn't your text, it's Claude's pick; overrule anything.

| Your step | What you do |
|---|---|
| 1. Hunt 20 boars anywhere | The bearded hunter at the lodge's fire asks you ("!"). Every class can do it. Boars and Tuskers count, wherever they are |
| 2. Return | He walks off: he goes ahead to find where the trail ends |
| 3. Trace the boar's steps | Footprints from the Broken Wood, behind the lodge, over the bridge to the Black Forest road. Then a patch of prints every 130 metres along the road, so you can **drive** after it, up Mountain Drive and down the road to the well. No marker on either trail: the prints show the way (your decision, 2026-12-17) |
| 4. A boar has fallen into the well | It hangs over the edge, splashing. **Pull it out** with E; it slips back if you stop. (You don't go down into the water: the well stays shut) |
| 5. Survive the wild boars | Three groups: 3, 4 and 5 boars, out of the bushes round the steps |
| 6. Track it again | Wet, glowing footprints, past the giant flowers to the Stone Meadow |
| 7-8. Cull 30 boars | In the Stone Meadow, about 8 at a time. Your count stays if you leave |
| 9. Turn in the quest | The hunter waits at the edge of the meadow |
| 10. Boss fight | See below |
| 11. The tusk, and the armour | You take the tusk from the boar. The Hunter's Armor is for sale at the lodge from then on |

**The special boar** is white and bigger than the rest. After its drink it glows blue, and in the meadow you see it grow.

**The giant boar** is about 4 metres high. It scrapes the ground for a second, then charges in a straight line. Its hide is thick: your hits do a quarter of their damage. Get a standing stone between you and it runs into it: the stone breaks, the boar is **dizzy** for 7 seconds, and your hits do full damage. Each of the seven stones breaks once. No stones left: it gets tired after each charge instead, so you can always win. It can't be frenzied, turned to stone or knocked over.

**If you go down** at the well or against the giant boar, you wake up beside the hunter and try again: no bill, no trip back.

**Rewards:**
- **Giant Boar Tusk**: a melee weapon for **every class**. Slower than a sword, hits harder (36 against 25), reaches further and throws people back. A Knight's moves work with it.
- **Hunter's Armor** (chest), 400 silver at the Pelt Shed: +25% gun damage, +20 Max Health.
- 100 silver, and the giant boar's head on the trophy wall.

**For you to decide:** the hunter's name, and his lines that aren't in your quest text (drafts in `data/dialogue/boar_hunt.dialogue`).


## 37. Quest log (your decision, 2026-12-17) [Built 2026-12-17; the step lines wait for your OK]

![The quest log](quest_log.png)

Everything below is Claude's picks; overrule anything.

### 37.1 What's wrong now
- Every quest shows on screen at once, each with its own line and diamond. One quest like Granny's can already add four lines.
- You can't look up who gave you a quest, what you did so far, or what you've finished.

**Your list (2026-12-17):** active quests; an overview of completed quests; choose a primary quest for each type (main, side, jobs); track or untrack any quest, so its dot shows in the game and on the map.

### 37.2 The menu
- **L opens it**, in the same style as the character screen (C). It pauses the game. It isn't a page in the orb, because you only get the orb halfway through the story.
- **Two tabs: Active and Completed.**
- **Active,** on the left, in groups: Main (the story and class lessons), Side, Jobs (the Job Center and the quest boards), Dates. A group without quests doesn't show. Behind each name: how far you are.
- **On the right, the quest you click:**
  - who gave it to you, and where;
  - **Now:** what to do, the counter, the place and how far it is;
  - **So far:** the steps you've done, one short line each. Never what's still to come;
  - **Reward:** silver for jobs and boards, because you see it when you take them. Main and side quests show "?" until you've finished them;
  - the buttons **Track / Untrack** and **Primary**, and **Quit** for jobs and board quests (asks first). Main and side quests can't be quit.
- **Completed:** story chapters and side quests, newest first. Click one to read its steps and what you got. Jobs and boards show how many you did (Hunters Lodge: 7).

### 37.3 Track and primary
- **Track = the dot.** A tracked quest has its dot in the game and on the map boards, in its colour: yellow main, blue side, grey jobs. Track as many as you like. In the list, the diamond in front of the name is filled when it's tracked.
- **Primary = a white glow around the dot** (your pick), in the game, on the map boards and in the list, **and the words.** One main, one side and one job can be primary. Those three have their line at the top right of the screen, so it never gets longer than that. The part of the day stands above them (2026-12-17).
- **Making a quest primary also tracks it.** Untracking a primary quest takes it off the screen too; that type then has no primary until you pick one.
- **A new quest is tracked by itself,** and becomes primary if its type has none yet. When a primary quest is finished, the newest tracked one of that type takes over.
- **Always on screen:** a date you've planned (pink), and any quest that's in a fight or a countdown right now (the thugs, the wave at the Mana Well, the gongs).
- **Board quests turn from blue to grey,** because they count as jobs now.
- **The icons above people's heads don't change** (§27). They show for every quest, also on the map boards, so you can't miss one you don't track.
- **No dot where the trail is the point** (your note on the Boar Hunt): the log then says "Follow the footprints" without a place or a distance.

### 37.4 Messages on screen
- **New quest:** its name, and under it "New quest. [L] Quests".
- **Finished:** its name, and under it "Finished" with what you got.
- Never during a talk, a fight or a dance: they wait until it's over.
- You never see a quest you haven't found. The blue **!** is how you find them.

### 37.5 The quests in it
| Group | Quests |
|---|---|
| Main | The story chapter you're on, by its title, and your class lessons |
| Side | Boar Hunt, Granny Smalltowne, The Tower of Bazel, Nedward the Foul, The Thunder Monks, Loverboy |
| Jobs | The job you took at the Job Center, and the boards of the Hunters Lodge and the Mana Well (one each at a time) |
| Dates | Each date you've planned: who, where, when |

You only see your own class's quests. Each quest needs a short line per finished step ("You beat 20 boars"), about 80 in all. I draft them while building, you approve them, like the other story text.

### 37.6 How it would be built (3 steps, each tested)
1. **One list:** every quest reports itself in the same way: name, giver, step, counter, places, done. New quests (the Knights HQ) then fit in without extra work.
2. **The menu, tracking and primary quests,** with the new lines on screen and the messages.
3. **The step lines and the Completed tab.**

**Old saves keep working.** What you did is already in the save, so finished quests show up too, only without the day. What you track and your primary quests are saved from then on.

### 37.7 Built, and what I picked while building
- All three steps are built. The real menu: [picture](quest_log_built.png). All the lines, for you to read: [quest_lines.md](quest_lines.md). In the game they're in `scripts/data/quest_info.gd`.
- A quest with more jobs at once (Granny's) shows one of them on screen; the log shows them all.
- The "New quest" message is only for story chapters and side quests. Jobs and board quests don't need it, because you pick those from a list yourself.
- Class lessons only get their own entry when the story isn't already sending you to that lesson.
- Dots for places in the same direction stand side by side, so you can read every distance.
- "[Tab] 2 new" (the orb) moved to just above the hotbar: the quest lines needed its spot.

### 37.8 Later
- A reward line for XP (§35), and perhaps a page for it in the orb.
- "Show on map" when there's a map you can open anywhere (§28).

## 38. The City, laid out again (your request, 2026-12-17) [Built 2026-12-17]

![The new plan](city_plan.png)

**Your note:** too many empty open spaces and buildings in weird places. Keep the general layout and the important places, but think it through and make it work. Everything below is Claude's picks; overrule anything. Drawn and checked by `tools/draw_city_plan.js`.

**Your notes on the first drawing (2026-12-17):** no house may overlap another building; some houses stood awkwardly; there was no opening for the road to the big **Knights HQ** out in the world (§31, join 10); and the houses by the west gas station weren't on any street. So: a seventh gate north-west, by the sparring field (shut until the HQ is built); those houses are gone and the Park is larger; every house has a street or a quay walkway at its door; houses only stand in straight rows of three or more (shacks: two), all fronts on one line, and every house is checked corner to corner against every other building, street and canal (0 overlaps). The game's own test repeats that check on the buildings as built. Every street is open where it meets a street, square or car park.

**More of your notes (2026-12-17), all built:**
- **No houses round the Nightclub.** Claude's picks instead: a red carpet with ropes under three neon arches, neon lines on the club, two searchlights that sweep the sky from the evening on, palm trees with rings of light, and an open-air dance floor with tiles that light up by turns, speakers, a booth and sofas. The searchlights show you the way to the club from anywhere in the City.
- **The market has 17 stalls** (there were 6) with striped awnings, goods and a name. They're decoration; you can't buy there yet.
- **Parking:** marked spaces in rows on every car park, with 13 cars parked in them. You can steal all of them.

### 38.1 What's wrong now
Measured on the City as it stands (2026-12-17, before this plan):

| | Now | New plan |
|---|---|---|
| Size inside the wall | 720 x 536 m | 580 x 436 m (a third less ground) |
| Ground covered by buildings | about 18% | about 25% |
| Empty ground, over 12 m from any building and not a street or a place with a use | about 19% | about 11% |
| Row houses | about 475 | 480 |

- Houses stand in loose strips along the roads, with grass on all sides. There are no real blocks.
- Important buildings stand alone in fields (Knight Hall, the Workshop, the shops, the Wizard Guild), and some sit far from the street they face.
- The market square is open at its sides, so it doesn't feel like a square.
- The shady district is one big dirt field with 7 buildings in it.

### 38.2 The rules (from the research)
1. **A place for every function.** A city starts from what people do there; each district gets a job and a look of its own. [Dimopoulos](https://www.gamedeveloper.com/design/a-beginner-s-guide-to-crafting-video-game-cities)
2. **Three kinds of street.** Wide main streets guide you when you're lost, side streets hold the houses and small things to do, and lanes on foot are short cuts that reward looking around. Small streets run into bigger ones, and main streets never just stop. [Cheever](https://80.lv/articles/hidden-design-decisions-behind-believable-open-world-cities)
3. **Streets like rooms.** Houses wall to wall on both sides, close to the street. A street feels closed in when the houses are about as high as the street is wide; past about 30 m wide that feeling is hard to get. ([enclosure](https://issuu.com/agpireland/docs/urbanroaddesignmanual/81))
4. **No open ground without a job.** Every open spot is a square, garden, park, car park, yard or graveyard. What's left is back gardens inside the blocks.
5. **Landmarks you can steer by.** The King, the belfry, the Knight Hall's towers and the wizards' tower stand where a main street or a square shows them off. Small squares with a well mark the crossings in between.
6. **Edges you notice.** The canal, the shady wall and the city wall tell you that you've entered another part of town. (Paths, edges, districts, nodes and landmarks: [Lynch](https://en.wikipedia.org/wiki/The_Image_of_the_City).)
7. **Doors face the street,** with parking close to each place you'd drive to.

### 38.3 What stays
- Every important building, in the same part of town as on your map, and at the size it has now (Knight Hall and the sparring field move a little closer together).
- The King in the middle, the main roads and all six gates, plus the new Knights HQ gate, the canal (the Reie), the Park with its two ponds, the wall and the moat, and the Bruges look.
- Insides don't change. MagicBurger and the night shops keep their new looks, parking and drive-through.

### 38.4 What changes, by district
- **Market square:** 72 x 64 m (was 90 x 80), closed in on all sides: the Market Hall north, the Town Hall right on the east side, the Inn on the corner and houses round the rest. Cars still drive round the King.
- **Knights (north-west):** a small square in front of the Knight Hall, two ways in (a bridge over the canal from the main street, and a street up from the market square's west street), and the courtyard, sparring field and Park right behind it. New houses to its north.
- **The Park (west):** larger, down past the gas station to the west road.
- **Workshop lane (west):** the Workshop stands at the end of its own street of small houses. A second street runs from there over a bridge to the market square.
- **Nice houses (north):** eight villas round one shared garden. The Nightclub and its car park have the ground north of them to themselves, with the party outside.
- **Shopping (south-west):** the car park is smaller, and the Arms Shop, Clothes Shop, Armour Shop, MagicBurger and the night shop stand round it. It now has two ways in: straight on from the Avenue, and from the west.
- **Hospital and wizards (south):** the Hospital, Camelot Cuts and the Job Center share a small square. The Wizard Guild gets its own square on the Avenue, next to the Potion Seller.
- **Town lane (behind the Town Hall):** new, where there's mostly grass now: narrow lanes, houses and a small square with a well.
- **Shady district:** smaller and much tighter: rows of shacks along dirt streets, a yard with a fire barrel, and still one gate.
- **North-east:** the graveyard, with the night shop and the gas station in front of it on the road.
- **South:** rows of houses with lanes between them, and a small square in Bakers' houses.

### 38.5 How it would be built (3 steps, each tested and playable)
1. **Streets and blocks:** the wall, canal, streets and squares, all important buildings in their new places, and the houses. Story spots, dates, parked cars, traffic, the street map and the teleport list move along.
2. **Filling in:** done: wells, stalls, Park benches, the fire barrel yard, the Nightclub's ground. Still to do: back gardens, things along the canal, shop fronts on the main streets.
3. **Checks:** every quest that passes through the City, driving, speed, and pictures at eye level by day and night.

**Old saves:** if you saved inside the old City, you start at the west gate, so you don't wake up in a wall. Cars you left inside the City wait there too.

### 38.6 Later, not in this plan
People's days, new quests, new insides for closed buildings, and what's outside the shut gates.

## 39. Making it play better (your request, 2026-12-17) [Research done; nothing built]

The whole report, with sources: [RESEARCH_GAMEPLAY.md](RESEARCH_GAMEPLAY.md). In short, in the order I'd build it (Claude's picks; overrule anything):
1. **Fights:** a tiny freeze when you hit, your arm stops in the target, first sounds. At most two enemies attack at a time. Three kinds of attack you can tell apart. Each kind of enemy asks for another move.
2. **The road:** the view widens with speed, short funny events, a car radio.
3. **XP and levels** (§35) with a choice every third level, and a small page at the end of each day.
4. **Templars** who chase you when someone saw it (§7). Then fire, water and lightning that work on everything.
5. **Whenever we touch those parts:** a twist in every job, girls who notice what you wear and do, tips only when you struggle.

And: no bigger map for now, and let 3 friends play the first hour after step 1.

## 40. The fights, worked out (your request, 2026-12-17) [Built 2026-12-17; the timings wait for your hands]

![The fights](fight_plan.png)

Everything below is Claude's picks; overrule anything. The research behind it: §39. The seconds are starting values; playing decides.

### 40.1 What's wrong now
- **Clicking wins.** A punch takes 0.42 s and the enemy stumbles for 0.45 s. One enemy that you keep punching never hits back.
- **Groups do the opposite:** everybody swings whenever they like. Seven thugs can mean a swing every 0.3 s.
- **All people fight the same:** one jab, always after 0.4 s. Animals give no warning you can see.
- **A hit and a miss look the same,** and there's no sound.

### 40.2 A hit you can feel
- **Hit:** you and the target freeze for a moment, the rest of the world goes on. Punch 0.05 s, sword 0.08 s, heavy blow or knockout 0.12 s. Your arm or blade stops in the target.
- **Miss:** your arm swings through, with only a whoosh. **Blocked:** it bounces back with a clang.
- **The view** nudges a tiny bit along with your hit. No shaking. A setting turns it off.
- **When you get hit,** a red edge shows on the side it came from.
- **The last one standing** in a story fight goes down in slow motion, 0.3 s.

### 40.3 The first sounds
- The ElevenLabs sounds you picked (docs/SOUND.md): swings, punches, sword hits and blocks, parry, guard broken, knockout, Fireball, revolver, grunts.
- An enemy grunts when you hit him; "ow" is rare (one hit in four at most, and on heavy blows). You make no sound yourself.
- The warning before a heavy swing is a low grunt, at most once every 4 s. Stars have no sound. Drop a file with the right name in assets/audio and it plays by itself.
- Each one sounds slightly different every time. The volume setting already exists.

### 40.4 Who may attack
- **At most two enemies attack you at the same time.** The others stay about 4 m away, circle, shout and swap in. A boss counts for two.
- **At least 0.8 s between two swings at you** (two quick punches by the same one count as one). Altogether about one swing every 1.5 to 2 s.
- **Later zones may have three:** the Orc Camps. **The very first fight** at the Tavern: one at a time.
- **Nobody swings at you from behind without a shout first,** and that swing takes 0.4 s longer.
- **Friends help:** enemies busy with EnergyKnight don't count for you.
- Fewer swings, so each one hurts more: about 50% on top of now. Standing still has to cost you.

### 40.5 Three attacks you can tell apart
| | Warning | You see and hear | Damage | What you do |
|---|---|---|---|---|
| **Quick** | 0.5 s | Arm goes back | Normal | Block it or step away |
| **Heavy** | 0.9 s | Arm far back, a grunt, a flash on the weapon | Double | Step back. Your fists only stop a little of it; a sword holds, but costs three times the Energy |
| **Special** | 1.2 s | A glint on its head; it ducks, scrapes or lifts its arms: a charge, a jump, a shot | One and a half (a shot: normal) | Get out of its line |

After an attack the enemy is open for a moment, and longest when it misses. That's when you hit.

### 40.6 No more endless clicking
- **Punches make someone stumble at most three times in a row.** Then they push through and swing back.
- **Big ones** (orcs, tuskers, bosses) don't stop for punches while they wind up. A heavy blow, a parry or a Fireball does stop them.
- **Stunned:** stars go round their head for 1.5 s. You get it with a parry, a broken guard, a Fireball on someone who's winding up, or when a charge hits a tree.
- **Hit a stunned enemy:** double damage, and you get back 25 Energy (Knight) or 20 Mana (Wizard, Witch). Before you have a class: Energy. So going forward pays off.

### 40.7 What each enemy wants from you
| Enemy | How it fights | What works |
|---|---|---|
| **Goblin** | Quick, in a pack. Jumps back after every swing | Hit it when it lands |
| **Orc** | Only slow, heavy swings. If he misses, he's off balance for 1 s longer | Step back, then hit |
| **Templar** | Blocks a lot | A heavy blow, a Fireball, or three hits break his guard |
| **Templar captain** (new: one in every group of four or more) | Three swings in a row, the last one heavy | Parry or wait for the last one |
| **Thug** | Two quick punches, left and right | Block both, then hit |
| **Wolf** | Circles you, ducks, jumps | Step aside |
| **Boar** | Runs at you in a straight line | Let it run into a tree: stunned. The same trick beats the Giant Boar later |
| **Tusker** | Like a boar, but hits from the front do half | Get behind it |
| **Water elemental** | Shoots water you can see flying (now it hits at once) | Walk sideways, get close |
| **Mildred** | The same, with her green bolts | Same |

The other animals (spiders, snakes, leeches, crocodiles) get a clear warning first and their own trick later. Townspeople stay as they are.

### 40.8 Fair for every class
Parry, dodge and heavy blow stay Knight lessons. So **every attack can also be avoided by walking, and every enemy can be beaten without them:**

| | What you have |
|---|---|
| **Before your class** | Block, step back, later Fireball and the revolver |
| **Knight** | Parry, dodge, heavy blow: the best up close |
| **Wizard** | Fireball stuns, Teleport and Blink get you out, Fire Stream keeps groups away |
| **Witch** | Your spider keeps one attacker busy, Frenzy makes them fight each other, the blade finishes stunned ones |

### 40.9 How it would be built (3 steps, each tested and playable)
1. **Hits and sounds** (40.2, 40.3).
2. **Turns, warnings and the end of clicking** (40.4 to 40.6). **Then you play it,** before anything else gets built on top.
3. **The enemies** (40.7), people first, then animals.

A test fights every kind of enemy with every class and measures how long it takes, how often you get hit and whether more than two ever attack. All story fights are played again by the tests.

**To watch out for:** your other session is working on the arms and the sword in the same files. Its work has to be finished and saved first.

### 40.9b Attacking out of a block (your request, 2026-12-17) [Built 2026-12-17]
- **Attack while you block:** the block ends at once and you attack. From that moment a hit lands in full. It works with every weapon and spell.
- **The sword** comes from the left then, because the block already holds it there.
- Claude's picks: still holding the block button afterwards? Your guard comes back up by itself, 0.15 s after you could attack again. That guard can't parry; for a parry you press the button again. Too little Energy or Mana to attack: you keep blocking. With a heavy blow the block ends when you start holding the click; pressing block again calls the heavy blow off.
- No new animations needed.

### 40.12 Killing, getting up, blood (your requests, 2026-12-17) [Built 2026-12-17]
- **Fists knock people out;** they get up after about 4 s, as before.
- **A sword, the Sacrificial Blade, the revolver or a spell kills townsfolk.** The body lies there for 20 s, then it's gone. They're back home **a part of the day (5 minutes) after they died**, also when you sleep or wait. Leaving the area and coming back brings them back too. Claude's picks: story people, dates, friends and anyone a quest still needs can't be killed (weapons only knock them out). Enemies that already died for good still do.
- **Knocked over, not out** (a Fireball, a heavy blow) and still standing Health: up again after about 1.3 s instead of 4.
- **Blood (after your Daemon Hunter):** a sword or the Sacrificial Blade makes a few tiny cubes fly off the way the blade went. They land as small square splats in three dark reds, snapped to a pixel grid. Each cut sprays 9 drops (14 for a heavy blow). Someone who was cut drips for 6 s, also while lying down, leaving a trail. Killed by a blade: a pool spreads under the body over a few seconds. Splats fade after 90 s; at most 300 at once. Fists, spells and the revolver make no blood. People and animals bleed; stone, water and other magic bodies don't.

### 40.10 Later
Combos, a difficulty setting (one, two or three attackers), voices, and fighting from the car.

### 40.11 The fight room (your request)
- **F1 > Fight room** takes you to a walled yard high above the world. **F2** (or the board there) opens the menu: 25 enemies, 1 to 7 at a time, mixed as you like. The fight starts when you close it.
- **All weapons and spells:** one button, whatever your class, with the Knight moves too. Click one to hold it, or use Q. Also in F1, for anywhere else. Nothing gets learned or saved.
- Endless Health, endless Energy and Mana, refill, remove all.
- Nothing counts there: no quests, no drops, no silver lost, no saving. "Leave" puts you back where you were.

## 41. The road, worked out (your request, 2026-12-17) [Built 2026-12-17: speed, the first three events and the radio. Seven events to go]

![The road](road_plan.png)

![As built](road_built.png)

The research behind it: §39. Everything below is Claude's picks; overrule anything. All lines are drafts for you to approve.

### 41.1 What's wrong now
- **Almost 4 minutes** from Smalltowne to the City in the starter car, and the only things that happen are traffic and animals.
- **86 km/h looks slow:** the view never changes, and the car makes no sound.
- **There are enough places.** The longest stretch without one is half a minute. So: no new places, but things that happen.

### 41.2 Speed you can feel
**Taken out for now (your call, 2026-12-17):** the widening view, the wind streaks and the wind sound. They didn't feel good. The engine, rough ground, the shaking wheel and the horn stay.

- **The view widens** as you go faster: up to 10 degrees more at top speed, 16 on a Car Burger. It eases in and out. A setting turns it off.
- **Small shakes** of the steering wheel and mirror on grass and gravel. The view itself doesn't shake.
- **Wind streaks** along the edges of the windscreen, only near top speed.
- **Sound:** an engine that goes up and down with your speed, wind, tyres on grass, and a **horn on H**. You don't want to spend more ElevenLabs credits now, so I make these with a script; engine and wind are the easiest sounds to make that way. You listen first.
- **The car doesn't get faster.** If 4 minutes still feels long after this, we look at that again.

### 41.3 How events work
- **At most one per drive,** and not on every drive: about two out of three; always on your first one, and never two quiet drives in a row. Never in the first 20 seconds of a drive, never during a story chapter that's in a hurry, and never two drives in a row the same one.
- **You see it coming** from 120 m away, so you can brake. You can always drive on; that counts as an answer too.
- **On foot** they happen too. The race needs a car.
- **They remember you.** Most have a second and third visit with new lines. After the last one it's over, or it comes back now and then in short.
- **No marker, no quest.** You run into them. The radio may mention it afterwards.
- **You can talk, fight or honk.** Honking (H) does something in every event.

### 41.4 The ten events
| Event | What happens | What you can do | Second visit |
|---|---|---|---|
| **★ Goblin toll** | Two goblins and a plank across the road. "Two silver. It's a very new road." | Pay 2, refuse and fight, or drive through the plank | The price is 5 now: "plank repairs" |
| **★ Snail crossing** | A giant snail crosses, very slowly. Cars queue; one driver has a picnic | Wait (he gives you a beer), go round, or push | It got 20 metres further. The picnic has a tent now |
| **★ Hitchhiking wizard** | He wants a lift to the City and talks the whole way. He could teleport; he gets lonely | Give him a lift: an apple. "It used to be someone." | He brought a friend: the apple |
| **Broken-down Templar** | Chad's Subaru is smoking. He insults your car while he asks for help | Help (repair it), insult him back, or steal it | Helped: he nods, very small. Stolen: he's on a bicycle |
| **The race** | Someone pulls up beside you and revs. First to the next landmark | Race for 20 silver | A rematch for 40. He has a spoiler now, made of wood |
| **Runaway horse** | A horse gallops past, a knight runs behind: "She does this when I sing!" | Stop the horse, or drive beside the knight and chat | He's singing again. The horse looks at you |
| **Wedding in a ditch** | A carriage slid off the road. She wants to go on; he sees it as a sign | Pull it out, or drive one of them away | You meet whoever you drove off, at the bar |
| **The lost delivery guy** | He has a MagicBurger for "the third tree on the left" | Point left, point right, or buy the burger for 5 silver | He found it. The tree didn't tip |
| **Orc driving lesson** | A huge orc in a tiny car at walking pace. His goblin teacher is crying | Overtake, or honk: he panics and shoots into the trees | He passed. The goblin is in the back, praying |
| **The fake dead man** | Someone lies "dead" on the road. Two friends hide behind a bush that's far too small | Walk up: a fight with 3 bandits. Honk: he gets up, annoyed, and lies down further on | The bush is bigger. Now there are four of them |

### 41.5 The radio
- **R** turns it on and goes to the next station; hold **R** to turn it off. The station's name is on the dashboard.
- **What you get:** one short line at a time at the bottom of the screen, then a pause. No voices (§22), only a crackle between lines. Music can come later, when you make or buy some.
- **You can read it while driving:** at most 10 words per line, and it stops when someone talks to you or a fight starts.
- **Three stations:**

| Station | Where and when | What it's like |
|---|---|---|
| **Energy FM** | Everywhere, all day | EnergyKnight hosts alone. He's also the only caller |
| **Templar Radio** | From the gas station to the City | Very serious news about parking, exhaust pipes and you |
| **Coven Radio** | The forest, at night | A witch reads the weather, curses and lost cats |

- **It knows what you did:** beaten Templars, a race, the Giant Boar, your last date. That makes it worth listening to.
- **Draft lines:**
  - Energy FM: "You're listening to Energy FM. I'm EnergyKnight. Nobody stopped me."
  - Energy FM: "First caller! Hello? ...It's me. Great show, me."
  - Templar Radio: "A rookie beat four of our men. The men deny being there."
  - Templar Radio: "Reminder: one exhaust pipe is a car. Four is a lifestyle."
  - Coven Radio: "Tonight: fog. We made it ourselves."
  - Coven Radio: "Found: one black cat. It says it was never lost."
- **To start:** 25 lines for Energy FM and 12 for each of the others, plus 15 about things you did. I write them, you approve them.

### 41.6 Small talk in the car
When someone rides with you (the wizard, a date), they say something now and then: about the place you pass, how you drive, or a crash. Big news waits until you stand still.

### 41.7 How it would be built (3 steps, each tested)
1. **Speed:** the view, the streaks, the horn and the sounds.
2. **Events:** how they come and go, with the three starred ones. You play those first; then the other seven.
3. **Radio.**

A test drives the road 50 times and checks: never more than one event, never in the way of the story, always seen in time, and always possible to pass. F1 gets a button for each event, so you can try them without driving around.

### 41.8 How it was built
- Honking: the toll costs 1 silver extra, the snail hides for 8 seconds, the wizard jumps and lands across the road.
- The toll costs 2, then 5, then 9. Without silver you get 1 from them. Winning the fight gives 6.
- The snail takes about 25 seconds by itself; pushing it goes faster. Wait 12 seconds and you get the beer.
- Wreck the car with Ignatius in it and he teleports away after all, without paying.
- A lantern stands by each one, so you see it through the forest's mist.
- The apple: +3 Mana a second for 5 minutes. Ignatius also goes to Smalltowne if you drive that way.
- You talk to them through the car window once you've stopped.
- The radio has no news about dates yet, and dates don't make small talk in the car yet (§41.6).
- All lines: [road_lines.md](road_lines.md). F1 > Road starts any of the three. Test: drive_test.

### 41.9 Later
Music on the radio, events on the side roads and in the City, weather, and Templars who chase you (§39).

## 42. Better menus (your request, 2026-12-17) [Research done; nothing built]

The whole report, with sources: [RESEARCH_UI.md](RESEARCH_UI.md). Picture: [ui_idea.png](ui_idea.png). In the order I'd build it (Claude's picks; overrule anything):
1. **Readable letters** for everything except titles, plus text size and plain letters in Options.
2. **One look:** a worn gold frame, leather and stone slots instead of flat black.
3. **Pictures** of items, buffs and spells, from our own 3D models.
4. **A real bag** with slots, and the difference with what you wear in green and red. **[Built 2026-12-19, §46]**
5. **All menus together** in tabs; the old keys keep working.
6. Sound and small movements. 7. Controller and changing keys. 8. The orb as a real glass ball.

The screen while you play stays as quiet as it is (§12).

## 43. The world answers you (your request, 2026-12-17) [Research done; nothing built]

The whole report, with sources: [RESEARCH_REACTIONS.md](RESEARCH_REACTIONS.md). Valve's idea: if the wall ignores you, you stop caring about the world. Everything below is Claude's picks; overrule anything.

**The rule, for everything we build from now on:** everything you can do gets an answer you can see and one you can hear, straight away.

### 43.1 Step 1: walls answer
**Built 2026-12-17** (`scripts/world/walls.gd`, F1 > Wall room; pictures in docs/walls_built.png). The sounds come from `tools/make_wall_sounds.js` and the marks from `tools/make_marks.js`. Every sound is softened before it's saved, and sits about 3 to 4 dB under a punch. Also in: cloth and tents (dull thump) and glass (a tick and a crack, it doesn't break). A repair takes the dents out of your car. A Fireball on water makes steam but has no hiss of its own yet.

Every surface gets a type. What you hit it with decides the mark and the sound:

| Surface | Fist | Sword | Magic bullet | Fireball |
|---|---|---|---|---|
| **Stone, brick** | Dull thud, dust, a scuff. Your hand bounces back | Clang, sparks, a scratch | Crack, chips, a small hole | Black burn mark |
| **Plaster** | Thud, a dent with cracks | A long scratch | A hole with cracks | Black burn mark |
| **Wood, trees** | Knock, a dent; leaves fall from a tree | Chop, splinters, a deep cut | A splintered hole | Burn mark that glows for a bit |
| **Metal, cars** | Hollow bong, a dent | Loud clang, sparks, a bright scratch | Ping, a hole | Black soot |
| **Earth, grass, mud** | Soft thump, bits fly up | A cut in the ground | A puff of earth | Burnt grass |
| **Bushes** | Rustle, leaves fly | Leaves fly, a twig snaps | Rustle | Burnt leaves |
| **Water** | Splash | Splash | A tall splash | Hiss and steam |

- **Hit the same spot again and it gets worse:** scuff, cracks, big cracks. It never breaks through.
- **Marks stay a while.** The newest 80 stay; older ones fade. They're gone when you load your game.
- **Heavy attacks** leave a bigger mark and shake your view a little.
- **Enemies leave them too:** an orc who misses you hits the wall.
- **Sounds:** no ElevenLabs credits needed. I make knocks, thuds and clangs with a script, like the car sounds, and reuse what we have.

### 43.2 Step 2: people notice
- **They look at you** when you come close, and look away again.
- **They answer small things:**

| You do this | They do this |
|---|---|
| Give them the finger | Gasp, give it back, or walk off, depending on their Resolve |
| Bump into them | A step aside and a word |
| Honk | They jump |
| Punch a wall next to them | They stare. "What did the wall do?" |
| Draw a weapon in town | They step back; a brave one asks you to put it away |
| Cast a spell nearby | They duck, or clap |
| Knock someone out | The others gasp, run, or pretend they saw nothing |

- Everyone reacts after a slightly different moment, and waits a while before saying something again.
- **No punishment yet.** This is only reactions. Templars who chase you come later (§39).
- All lines are hand-written; you approve them.

### 43.3 Step 3: things break and move
Crates, barrels, bottles, pots, fences and market stalls fall over or break. Sometimes there's a silver in it. They're back the next day. Nothing a quest needs can break.

**Bushes (your idea, 2026-12-17):** a sword makes a bush shake and rustle on the first hit. On the second it goes *poof* and explodes into grass. Fists need as many hits as it takes to do the same damage. A Fireball blows it up at once. **[Built 2026-12-17]** A bush takes 45: two sword hits, five punches (three heavy ones), three shots, or one Fireball blast (everything within 2.5 m). It leaves a few tufts of grass and is back the next day. Claude's pick: only the round bushes in forests and the City; hedges stay.

### 43.4 Step 4: fire, water and lightning work on everything
Fire burns wood and grass, water puts it out, lightning runs through water. This was already step 4 of §39; the surface types from step 1 are what it needs.

### 43.5 Step 5: they remember
Someone you knocked out yesterday is careful today. Someone you helped waves. Small lines, for a few days, and the radio may mention it.

### 43.6 How I'd test it
F1 gets a **wall room** next to the fight room: one wall of every surface, so you can hit them all in a minute. An automatic test hits every surface with every weapon and checks that there's always a mark and a sound, and that the game stays fast with 80 marks.


## 44. Clothes and gear you can see (your request, 2026-12-17) [Test and system done 2026-12-18; real shapes and textures next]

Research: `reports/Clothes and gear for characters.md`. Today clothes are only colours painted on the body (§16). This plan turns them into real clothes, one step at a time.

**How it works (what most games do):**
- **One skeleton.** Every piece of clothing is made on the same Mixamo skeleton as the two bodies, and bends with it.
- **The body hides under clothes.** Each body vertex already knows its region (chest, forearm, hands, legs, feet). An item lists the regions it covers, and those parts of the body are not drawn. So skin can't poke through.
- **Rigid things hang on a bone:** helmets, hats, shields and weapons, as goggles, wizard hats and swords do now.
- **Two bodies, no sliders.** One man, one woman, fixed. Body sliders would mean every item has to be made several times.
- **Layers by tier:** underwear, clothes, armour, cloak. An outer tier hides what is under it. Nothing is squashed or bent to fit.
- **First person for free:** your arms are your real body, so sleeves and gloves show on them by themselves. Gloves and sleeves get the most care.
- **Colours (dyes):** an item is painted in grey with up to three zones (cloth, leather, metal), and the game colours them. One item gives many looks. Small textures (64-128 px), pixelated like all characters (§30).
- **Painted colours stay** for crowds of NPCs and plain shirts.

**Item data (adds to §16):** the clothing model for each body, the regions it hides, whether it hides the hair (helmets), its tier and its dye colours.

**How items are made:** in Blender, from the body itself: take the body's faces where the item goes, push them out a little, simplify and shape them. They keep the body's skin weights, so they move exactly like it. MPFB2 (free, installed) can help with clothes later. Meshy only for rigid things like helmets.

**Order:**
1. **Test (done):** a shirt, a glove, a boot and a helmet on both bodies: do they bend with the body in Godot, does the body hide under them, and do they show in first person? Result: yes, all three. A clothing file made on the same skeleton attaches to the body and bends with it; the body under it is not drawn; sleeves and gloves show on your arms. Made by `tools/make_test_clothes.py`, checked by `clothes_test`. Still rough: the test pieces are cut straight from the body, so the helmet is a round cap and the shirt shows the body's shading.
2. **System (done):** items name a clothing file per body (`wear_male`, `wear_female`), the body areas it `covers`, `hides_hair` and a `layer` (0 underwear, 1 clothes, 2 armour, 3 cloak; something fully covered by a higher layer isn't drawn). Equipping puts it on you, in first person too; taking it off removes it. Dyes: `Equipment.dye(item, colour)`, saved with the game. NPCs wear items through `outfit`. Items without a file are still painted on. First pieces (rough, cut from the body by `tools/make_clothes.py`): Rag Chestpiece, Knight Gauntlets, Broken Boots, Knight Helmet. No dye menu yet.
3. **Art (started 2026-12-18):** how pieces are made and what we learned: `docs/CLOTHES_ART.md`. Done: Knight Helmet (Meshy crusader helm), Knight Gauntlets and the new Leather Gloves (blocks per bone, pixel atlas). Rag Chestpiece and Broken Boots (rings measured around the body). Waiting: the Energy Knight helmet (needs a Meshy download).
3. Then the starting outfit (Rag Chestpiece, Rag Legs, Cheap Belt, Broken Boots), then the shops' clothes.
4. The looks of everything else: later, with the polish (systems before polish).

## 45. Ideas for Subadoo (your notes, from 2026-12-19) [Ideas only; nothing built]
- **A smaller city, like the main City (your words, 2026-12-19).** It was a village before.
- **"Shop HQ offices in Subadoo"** (2026-12-19). Read as: the shop brands you know from the road and the City (MagicBurger, MysticalEast and so on) have their head offices here. To confirm: it could also mean a shop, an HQ and offices.
- Still to decide: which brands, whether you can go inside, and what you do there.
- Before it's built: reference pictures from you, like every new place.
- **The map:** §48.3.

## 46. Inventory and bags (your request, 2026-12-19) [Built 2026-12-19]
Your words: "bottom looks great as a placeholder! the only thing missing is the 4 quickbind slots", "if you have a lot of buffs the quest items might be too much?", "make it so we have infinite bag space, you just need to click a left and right arrow", "don't change the lay out, it's perfect like this". The drawing you approved: [bag_idea.png](bag_idea.png). In the game: [bag_ingame.png](bag_ingame.png).

### 46.1 The rules
- **Endless.** 24 squares a page; the arrows go to the next or the last page. New pages come when you need them. There's no "Bag full", and no bags to buy.
- **Stacks:** up to 10 of the same food, drink, potion or loot in a square. Clothes and weapons don't stack.
- **Order:** clothes and weapons, then things to eat and drink, then the rest.
- **Quest items** have their own page: click "Quest items" next to "Bag". You can't drop them.
- **Dropping:** right-click puts the whole square on the ground in front of you; E takes it back. What you dropped is gone once you leave the area or load a save. Clothes and weapons no shop sells can't be dropped, because you'd never get them back. Not while you drive.

### 46.2 The screen (C)
- Squares round your character: click one to take it off. The last one is your bag.
- **The 4 quick slots** in a row under the bag. Point at food or a drink and press 1 to 4, or drag it there. Drag one slot to another and they swap. Right-click empties a slot. A quick slot holds the first 10; more of it is in the bag.
- **The box at the bottom** tells you about what you point at: for clothes and weapons the difference with what you wear, in green and red, or why you can't wear it.
- Click food or a drink: the screen closes and you have it.
- **Buffs:** pictures, 5 in a row, 20 before it scrolls. Green is good, red is bad.
- Class, rank and title are under your character. Point at them for your training.
- **Tabs:** Q and E (A and E on an AZERTY keyboard; the screen shows your own letters) go from Character to Quests, Spells and Orb and round again. Those three still look the old way (§42 step 5).
- **Controller:** the stick moves from square to square, A clicks, Y drops, the arrows and RB put it in a quick slot, LB goes to the next tab.
- Readable letters for everything but the titles: a serif from your own computer, so nothing to license.
- **Pictures:** every item and buff has one now, also on the screen while you play. `tools/make_item_pictures.js` draws them; an item's own `icon` goes first (your energy drink can).

### 46.3 Code
`ui/character_screen.gd` (the screen), `ui/item_slot.gd` (a square), `ui/menu_tabs.gd` (Q and E), `ui/bag_style.gd` (the look), `Inventory.stacks()` (what's in each square), `Player.drop_item()`, `scenes/tests/bag_test.tscn`.

### 46.4 How rare, and whose (your list, 2026-12-19) [Built 2026-12-19]
**The border shows how rare it is.** Which item is what is Claude's pick; overrule anything (`rarity` in the item's file).

| Border | Kind | What's in it now |
|---|---|---|
| Grey | Trash | The rags, broken boots and cheap belt you start with |
| White | Common | Most food and drink, Mana Potion, pelts, small tusks, Mana Drop, Leather Gloves |
| Bronze | Uncommon | The first Knight, Wizard and Witch gear, Boar Boots, Rain Boots, the stronger potions, Well Water, Big Tusk, Big Mana Drop |
| Silver | Rare | Wolf Coat, Hunter's Armor, Keeper's Cloak, Coven Robe, Skirt and Boots, Instant Death |
| Gold | Epic | Broodmother's Veil, Giant Boar Tusk, Grandma's Knitted Sweater |
| Diamond | Legendary | King's Sword, Blacked Out Shades |

**The colour of the name shows whose it is:** red for the Witch, green for the Wizard, blue for the Knight. Things more than one class can have keep the usual colour.
- You see both in the bag, shops and the loot window, and the border on the quick slots while you play. The box at the bottom of the bag also says it in words ("Rare, Chest").
- Bronze, silver, gold and diamond shine like metal, so silver doesn't look like grey or white. Gold and diamond glow a little.
- Quest items have no rarity.

## 47. Loot, item sets and weapons (your request, 2026-12-19) [Looting built 2026-12-19; gear drops, sets and weapons wait for your go]
**Your idea:** an enemy dies, you walk up and press E, a loot window opens and you choose what to take. Some gear comes from quests, some from mobs. Everything else here is Claude's pick; overrule anything.

**Before:** beaten animals put their pelts and tusks straight in your bag. Orcs, goblins and Templars left nothing. Animal bodies were gone after 6 seconds, people after 20.

### 47.1 Looting
- **A body with loot glints** a little. Look at it: "Loot Orc". Nothing on it: no glint, no E.
- **The window** is small and sits beside the crosshair: the name on top, one line per item (picture, name in its colour, how many), silver as the first line.
- **Click a line** to take it. **E again** takes everything. Esc or walking away closes it; what you left stays on the body.
- **The game doesn't pause.** Getting hit closes the window, so you finish the fight first.
- Point at a piece of gear: what it does, compared with what you wear (the same card as the bag, §46.2).
- **The bag is endless now** (§46), so everything always fits.
- **Bodies with loot stay 2 minutes.** Empty ones go as they do now. At most 15 bodies lie around; the oldest one turns into a small **loot sack** with the same things in it. A body that falls far down, out of reach, does that at once.
- **What's on a body is decided when it dies,** so opening it again changes nothing. Bodies aren't saved: leave the area or load a save and they're gone.
- **Only what you beat.** Nothing from sparring or the Fight Room.
- **Townsfolk have no loot for now.** Robbing people should be a crime (§7), and that's a plan of its own.
- **The same window for chests** later.

### 47.2 What enemies leave
Every enemy has a **loot list**: things it always has, things it might have, and silver. People carry silver, animals don't.

| Enemy | Always | Might have | Gear chance |
|---|---|---|---|
| Boar, wolf, deer | Pelts (as now) | Tusk | 3% (not deer) |
| Tusker, crocodile | Pelt or hide, big tusk | | 10% |
| Water elementals | Mana drops (as now) | Mana Potion | 3% small, 5% normal, 10% big |
| Goblin | 1-4 silver | Apple, beer, smokes | 3% |
| Orc | 3-8 silver | Beer, burger | 5% |
| War Beast | Pelt | Big tusk | 10% |
| War Chief (boss) | 50 silver | | 100% the first time, then 20% |
| Broodmother | Her Veil (as now) | | Once |

- **Bad luck runs out.** Every enemy without gear makes the next chance a bit better, and you're sure of a piece after twice the normal wait (at 5%: 40 enemies at most).
- **Pieces you don't have come first.** Doubles only when you have everything from that list; sell them.
- **Mostly for your class:** you get class gear of your own class. Before you pick a class, only gear anyone can wear.
- **Quest things stay certain:** fangs, car keys and Loverboy's wallet are never down to luck.
- **Selling:** pelts at the hubs as now. Gear gets a sell price, a quarter of what it's worth.

### 47.3 How good it is
Your six kinds (§46.4), and where they come from (Claude's pick):
- **Trash and common:** shops and any enemy. No bonus, or a small one.
- **Uncommon:** one bonus. Shops and normal enemies.
- **Rare:** set pieces and better weapons. Two bonuses.
- **Epic and legendary:** one of a kind, from bosses and big quests. Never random.

Every item always has the same stats. No random numbers, so you know what you're looking for.

### 47.4 Item sets
- A set has **4 or 5 pieces**, with a bonus at **2 pieces** and a better one when it's **full**.
- The item card shows the set, which pieces you wear, and the bonuses. The bonus you have is green, the next one grey.
- **Each set has one home,** so you know where to look. Some pieces come from a quest, so you always have a start; the rest drop there.

First four (names, bonuses and places are drafts):

| Set | For | Pieces and where they come from | 2 pieces | Full |
|---|---|---|---|---|
| **Coven** | Witch | Hat, Nails, Robe, Skirt, Boots: all exist, from the story | +2 Corruption | +2 Intelligence, +30 max Mana |
| **Hunter** | Anyone | Hunter's Armor and Boar Boots (lodge shop, exist); **Trousers** (wolves), **Belt** (tuskers) | +20 max Health | +15% gun damage |
| **Mana Well** | Wizard | Keeper's Cloak and Rain Boots (well shop, exist); **Hat** (big elementals), **Rings** (elementals) | +20 max Mana | +2/s Mana regeneration |
| **Orc Iron** | Knight | **Helmet** (War Chief), **Chestplate**, **Gauntlets**, **Legs** (orcs), **Boots** (war beasts) | +2 Strength | +30 max Health, +3 Strength |

- Only **9 new pieces of clothing** for four sets, because the other 9 exist.
- The Templars only show up in story fights, so a Templar set can't be farmed yet. It would suit a later quest or camp.
- Coven and Mana Well pieces that are for anyone now stay that way; only the new hat and rings are Wizard gear.

### 47.5 Weapons
The game can already give a weapon its own damage, reach, push and speed (the Giant Boar Tusk does).

| Weapon | From | Feels like |
|---|---|---|
| **Goblin Shiv** | Goblins | Short and very fast, little damage |
| **Orc Cleaver** | Orcs | Slow, hits hard |
| **Tusk Spear** | Tuskers | Long reach, little push |
| **Chief's Maul** | War Chief, the first time (epic) | Very slow, knocks everyone down |

- All four use the sword's swings at first, faster or slower. A spear stab and a two-handed swing need their own animations: later.
- **Who uses what (your decision, 2026-12-19):** Knights: swords. Witches: knives. Wizards: **[Open]**, a staff, a wand or maybe rings.
- So the Goblin Shiv is a Witch's, and the Cleaver is a Knight's. Whether the spear and the maul stay (they're no swords) is **[Open]**.

### 47.6 How it would be built (each step tested)
1. **Looting (built 2026-12-19):** loot lists (`data/loot/`), bodies that stay, the window, the sack, and the pelts moved over to it. Only things that exist: pelts, silver, food, smokes, potions. Subaru Templars leave 2-6 silver and sometimes smokes or an energy drink (Claude's pick). Swamp animals leave nothing yet: there are no items for them. Checked by `loot_test`; picture: [loot_ingame.png](loot_ingame.png).
2. **Luck and kinds:** gear chances, bad luck, own class first, selling gear (the rarities and name colours are built, §46.4).
3. **Sets:** the set bonuses and the card. Coven works straight away.
4. **Weapons:** the four above, with simple models first.
5. **New clothes:** the 9 pieces. Until they have a model they're painted on the body, so this step doesn't hold up the rest.

**With the bag (§46):** step 1 works without it (you can carry everything). Build the bag's rules before step 2, or gear piles up in a text list.

**Data:** a loot list is a file per enemy in `data/loot/`, a set is a file in `data/sets/`, so you can change chances and bonuses without code. An item gets its kind and its set's name.
**To watch:** "Beat 8 boars" must still count when the boar dies, not when you loot it. "Bring 5 pelts" starts counting when you take them.

## 48. The zones that are left: their maps (your request, 2026-12-19)
Zone by zone: your sketch or a few words, then a map from above, your changes, and only then building. Order: the coast, then the east (Subadoo and round it), then the rest of §31.

### 48.1 The Beach [Map approved by you 2026-12-19; nothing built]
**A chill zone (your words):** not a lot of mobs. The 6 crabs are all there is.
The map: [beach_map.png](beach_map.png), after [your sketch](reference/beach_sketch.jpg). Redraw it with `node tools/draw_beach_map.js`. About 320 by 290 m.

**From your sketch, in the same places:**
- **The ocean** along the whole west side, then the sand.
- **The beach bar:** four stalls in a row, facing the sand: **Fruity Juice, Fried Fish, Cocktails, Coconutz**. A boardwalk with stools in front of them.
- **Medieval Poke Bowl** in the north-east, with four tables under straw parasols in front (your four small spots; say so if they were something else).
- **Beach Drive** comes in from the east, bends south and ends at the **parking lot**, half on the sand.
- **The night shop** (a MysticalEast) on the east side of that bend, the **beach outfit store** on the south side.

**Claude's ideas, in blue on the map; overrule anything:**
- **A pier with a boat,** because your quest "The Great Fisherman" sets out to sea from here.
- **A campfire** on the north end of the sand, for the evenings and for dates with the Beach girl (§9).
- **A sea cave** in the rocks in the south-west. One of the four things for the demon commanders is "on the beach" (§25), so it could lie here.
- **6 crabs** near the cave: easy, and the same crabs swarm the boat in the fisherman's quest.

**Ways out:** Beach Drive to Mountain Start (join 4), and a path on foot up the coast to the Mermaid Waterfalls.

**Good to know:** the fisherman's wife says he went *east* to the beach, but from Subadoo it's west. One word to change when we write that quest.

**[Open]** What the four stalls sell and what it does for you, what the outfit store has, and how far you can swim.

### 48.2 The Mermaid Waterfalls [Map approved by you 2026-12-19; nothing built]
The map: [mermaid_waterfalls_map.png](mermaid_waterfalls_map.png), after [your marked map](../Developer%20Text%20Folder/Mermaid%20Falls.jpg). Redraw it with `node tools/draw_mermaid_map.js`. About 240 by 380 m; the top is 42 m above the sea.

**From you:**
- **A hostile zone,** climbed **from bottom to top**. No circle.
- **The ground is sand and dunes, the borders are stone.** No forest.
- **The Harpooner** hangs round his boat on floor 2. He's undead, a zombie sailor, and a **miniboss**: he throws harpoons, has a huge health pool, and a **boss health bar** pops up when you fight him. He's the gatekeeper of the zone.
- **Magic water walls** stand across each floor, along the river. A wall only goes down when you clear that floor's obstacle.
- **The map and its fights only reset when you leave the zone.** As long as you're in it, what you beat stays beaten and walls that are down stay down. Leave and come back, and the Harpooner, the crabs, the sailors and the water walls are back.
- **At the very top lives a friendly mermaid.** You design quests for her later.
- From before: date a mermaid; Knight: throwable harpoon; Wizard: water spells; Witch: Rivers of Blood, which unlocks blood magic.

**The shape:** one river falls down four cliffs into the sea, and you climb up beside it. On every floor the steps up are on the other side of the river, so the water wall shuts the way on.

| Floor | Height | What's there | What drops the water wall |
|---|---|---|---|
| 1. The Mouth | Sea level | The path from the Beach; you see all four falls above you | No wall |
| 2. The Harpooner | +8 m | The miniboss and his boat | Beat him |
| 3. The Lagoon | +18 m | 5 mermaids; the flat rock for dates; the Grotto behind the biggest fall | Persuade the mermaids, or kill them |
| 4. The Ship | +30 m | 8 crabs before the bridge; behind it a ship on a cliff, 5 drowned sailors and a chest | Beat the crabs |
| 5. The Singing Spring | +42 m | The friendly mermaid, and the best view of the coast | No wall |

**Claude's picks; overrule anything:**
- **The Harpooner's fight:** he throws from far away and you can block it with a shield or dodge. Up close he stabs. Below half health he throws a harpoon on a rope: if it hits, he pulls you to him. He always drops silver, and has a **10% chance to drop his harpoon** each time you beat him (your change, 2026-12-19); a Knight can use it, the others can sell it. To try again, leave the zone and come back.
- **The boss health bar:** his name and a wide bar at the top of the screen, from when he sees you until one of you is down or you run away. If you run but stay in the zone, he keeps the damage you did. The same bar can serve every boss, also the giant boar and the demon commanders.
- **Persuading the mermaids** uses Charisma, in a talk with choices. If it goes wrong they attack. If they like you, you can date one.
- **What you did with the mermaids is a story choice, so it doesn't reset.** Persuaded: they remember you and let you through next time. Killed: they're gone for good in that save, the lagoon turns red and that wall stays down. For a Witch this is Rivers of Blood.
- **No way round:** you can't swim, jump or fly past a wall.
- **The way down:** jump in the river at the top. It takes you over all four falls like a slide and drops you at the sea, without fall damage.
- **The Wizard's water spell** is at the Spring, so the friendly mermaid can teach it.
- **On foot only:** you leave the car at the Beach.

**[Open]** Names and lines for the mermaids and the Harpooner, the friendly mermaid's quests, what the water spell does, and the Rivers of Blood story.

### 48.3 Subadoo [Map approved by you 2026-12-19; nothing built]
The map: [subadoo_map.png](subadoo_map.png). Redraw it with `node tools/draw_subadoo_map.js`. About 500 by 390 m.

**From you (2026-12-19):** a smaller city, like the main City, in **two parts**: first an **old, Edo-style Japanese city**, then you cross **a bridge over a canal** into a **more modern, Tokyo-looking place** with the modern buildings.

**The layout (your fishing village picture and note, 2026-12-19: "a bit too square"; picture kept in `reference/art`, only on your computer):**
- **Old Edo follows the water.** One winding lane runs along the canal: **boathouses** on the water side, each with its boat underneath, and houses packed along the other side. Every house turns with its street.
- **A hill** stands behind the houses, with the dojo on top.
- **Every building stands on a street, lane or alley** (your note). The drawing tool checks it and names any that don't; do the same check when it's built.
- **The New City** bends too: a round ring street, and five streets that meet at the Big Crossing.
- **Approved by you:** Old Edo leads to the mountain; the New City leads to the Automan Outpost and the Secret Tunnels.

**Claude's picks for the rest; overrule anything:**
- **You come in from the west,** through a red gate, so you always see the old part first. There's one bridge, so everybody crosses there.
- **Old Edo:** one road for cars, the rest narrow lanes on foot. Its look: see below.
- **The New City:** wide curved streets, towers, shopping alleys on foot, and a big crossing where everyone walks at once. Its look: see below.

| Old Edo | The New City |
|---|---|
| **Inn:** the old Subarese who tells you about the temple (The Temple of Mount Juji) | **Karaoke clubs** (two) |
| **Sake bars** (three) along the canal | **Shop head offices** (four towers): MagicBurger, MysticalEast, two to pick |
| **Dojo** on the hill: the katana (Knight) | **Rent-a-Girlfriend office** (Wizard) |
| **Oil shop:** the Curse of Oil (Witch) | **Vending machine alley** (Broken Vending Machines) |
| **The fisherman's house** with a jetty: making sushi (The Great Fisherman) | **Garage** (Goblin Auto Parts) and **driving school** (Subaru Driving Lesson) |
| **Parking** by the gate | **Night shop** and a **MagicBurger** |

**Ways out:** west to the City, north from Old Edo to Subaru Mountain, north-east to the Automan Outpost, east to the Secret Tunnels.

**The look of Old Edo (your four pictures, 2026-12-19; kept in `reference/art/subadoo_old_*`, only on your computer):**
- **Colours:** purple, pink and deep blue, with warm yellow light from the lanterns and windows.
- **Purple grass** (your idea, 2026-12-19): soft and dusky, not bright. One grass texture for three places: soft purple in Old Edo and on Mount Juji, darker and burnt in the **Dragonfields**.
- **Big cherry trees,** purple-pink (pinker than the grass, so they stand out), taller than the houses, with petals falling and lying on the ground.
- **Houses:** dark wood, dark blue tiled roofs with curled-up corners, paper windows that glow, and little open food counters with stools and carved wooden signs.
- **Ground:** worn blue-grey stone paving with a kerb, and stone lanterns along the streets.
- **The bridge:** a high red arch with round caps on the posts. Claude's pick: no steps, so you can drive over it.
- **A temple on a cliff** with a wooden walkway. Claude's pick: that's the temple on Mount Juji, and you see it up there from the city.
- **The Night sky** turns purple over Subadoo, with pink clouds and a huge moon.

**The look of the New City (your three pictures, 2026-12-19; kept in `reference/art/subadoo_new_*`, only on your computer):**
- **Main street:** tall buildings in strong colours (blue, yellow, red, purple), covered in big signs from top to bottom: upright name boards, billboards on the roofs with lamps, a giant poster on a blank wall. Street trees, wide crossings, lots of cars.
- **Electronics shops:** open to the street, stacked with boxes and screens, price cards everywhere, game and claw machines by the door, and rows of round lamps above.
- **Shopping alleys:** a brick street with low, colourful shops: pink awnings, flags, heart and paw neon, racks outside, and poles full of cables.
- **All signs are our own:** made-up shops and brands, never the real ones in the pictures.

**At Night** Old Edo glows softly with lanterns, and the New City lights up with neon.

**[Open]** The two other head offices and what you do inside them; where the Temple Monks and the Great Teacher of Juji belong (the city or the mountain); where you recruit soldiers (Automans) and where the bastion is (War with the Dark).

### 48.4 Mount Juji (Subaru Mountain) [Map "could work" (you, 2026-12-19); judge it, and the purple grass, once it is built. Nothing built]
The map: [mount_juji_map.png](mount_juji_map.png). Redraw it with `node tools/draw_juji_map.js`. About 420 by 300 m. You come in from Old Edo.

**From you:**
- "An old Subarese in the inn tells you there is a secret temple somewhere near the top of Mount Juji. There lives an old monk, who teaches mysterious magics." Step 1: find the temple, 1 gold (The Temple of Mount Juji).
- Two more quests with only a title: **Temple Monks** and **The Great Teacher of Juji**.
- **The look:** your temple picture: a dark temple on a cliff, rock pillars, wooden walkways with gold caps on the posts, pink trees, a huge moon. And **purple grass**.

**Claude's picks for the rest; overrule anything:**
- **The Red Gates:** from the parking you walk up stone steps under a long row of red gates, with yellow lanterns. This is the way everybody knows.
- **The Lookout:** the path ends at a platform with a little shrine and a view over all of Subadoo. Everyone thinks this is the top.
- **The secret way:** behind the shrine a wooden walkway goes on round the cliff. It has **blue lanterns** that only burn at Night, so the old man's hint can be: "Go at night. Follow the blue light." By day you can still find it if you look well.
- **The Gorge:** deep and full of purple mist, with three rock pillars and wooden walkways between them. If you fall, you wake up at the Lookout.
- **The Secret Temple** (+60 m): the great hall, a small tower, a guest house with a bed, and a round practice floor over the edge of the gorge. The old monk and a few other monks live here.
- **The shortcut:** steps from the temple down to the Red Gates, behind a door you open from the top. After that you don't need the walkways any more.
- **No enemies** on the mountain for now; it's a quiet, beautiful place.

**[Open]** What the old monk teaches and to which class; the two quests that only have a title; the monk's name and lines; whether you want enemies here.

### 48.5 The Automan Desert: the battlefield, the Outpost and the Secret Tunnels [Outpost and tunnels approved by you 2026-12-19 ("great for the quest, the underground works really well"); the desert map waits for your changes. Nothing built]
Two maps: the whole desert, [desert_map.png](desert_map.png) (1600 by 1100 m; `node tools/draw_desert_map.js`), and a close-up of the outpost with the tunnels under it, [automan_outpost_map.png](automan_outpost_map.png) (`node tools/draw_outpost_map.js`).

**From you (2026-12-19):**
- **The Automans are a mix of Ottomans and modern German Turks in tech tracksuits.**
- **The zone must be huge,** because it's needed for the battlefield and for **car combat**.
- From your story (§24): sneak into their camp and steal the battle plans (mission 1), sabotage (2), march east and meet them (5), an ambush and a new camp (6-7), and "the hill just across the broken Templar HQ" for the last attack (9).

**Who they are (Claude's picks; overrule anything):**
- **Look:** tech tracksuits in black, grey and dark red, a small bag across the chest, bright white sneakers and a fresh fade; with a tall Ottoman hat or a turban on top, a wide sash and a curved sword. The leader wears a fur-trimmed kaftan over his tracksuit.
- **Auto:** they love their cars: black, low, shiny, loud. That's the "Auto" in Automan.
- **Feel:** proud, stylish, hospitable and very good at fighting. The joke is the mix of old empire and street style, not where they come from or what they believe. No religion and no real flags in it.
- **The tracksuit brand is our own,** like all brands.

**The desert, for wars and car fights:**
- **Crossing it** takes just over a minute at the starter car's top speed (24 m/s), with nothing in the way.
- **The Flat:** 600 by 330 m of hard, open ground in the middle, with only a few wrecks as cover. Both armies meet here.
- **The sand tracks:** one big loop round everything, with shortcuts across, so a chase never ends in a corner.
- **The Dry River:** a deep, winding way through the south: for chases, and to get near the outpost without being seen.
- **The Big Dunes** and ramps: jumps.
- **Rock towers** to drive round and hide behind.
- **Fuel** in seven places: fill up, or blow it up next to somebody.
- **Six Automan posts** with a flag: take them one by one to weaken the outpost.
- **Our camp** in the west, where your army gathers. A **burnt Templar camp** in the north. *(The broken Templar HQ and the Hill stood there; since 2026-12-19 they're their own zone, §48.21, with a track going up to it.)*

**The Outpost:**
- **Drift Square** in the middle, with black cars round it; the **Great Tent** with the leader and the battle plans; the sleeping tents; a **workshop**, a **barber**, a **grill** and a **tea lounge**.
- **Music cannons** on the wall: cannons with loudspeakers. The bass pushes you and your car back.
- **To break in mission 2:** the fuel, the workshop and the music cannons.

**The Secret Tunnels:** the way in is an old well by the Dry River. They come up in two places: behind the mirror in the barber's, and under a car in the workshop. On the way: a store room, a pool, the den of four sleepy guards, and a treasure behind rubble you have to blow up.

**For car combat, to design later:** what you fight with from a car, how cars break, and how the Automans drive. The Knight's lance on the car already exists.

**To watch when building:** a battle with many people and cars at once is heavy. Test it early with simple figures, before making the desert pretty.

**[Open]** The leader's name; how many people fight in a battle; whether there's a desert boss; names for the six posts.

### 48.6 The East Farms [Map approved by you 2026-12-19 ("brilliant"); nothing built]
The map: [east_farms_map.png](east_farms_map.png), 560 by 580 m with the hills round it. Redraw it with `node tools/draw_east_farms_map.js`; the tool checks that every building stands on a road.

**From your notes:** small houses and farmsteads outside the city walls (Map.txt); a race-track-like road to Subadoo through flatter land, going downhill, with a gas station and a burger place; and the Witch side quest **Pumpkin Army** (turn 5 pumpkins into pumpkin men that attack the farmers, go back to the witch, learn Summon Pumpkin Man).

**Claude's picks; overrule anything:**
- **In by the City's Avenue gate,** over the moat, and straight into the fields.
- **The road to Subadoo** swings through the farms in wide bends and over a river, going down all the way. The river comes out of the hills in the north and runs into the City's moat. The gas station and a MagicBurger are on the last bends.
- **The Pumpkin Field** lies by the stream, with the five big pumpkins of the quest spread over it, so you have to cross the field while the farmers are already angry.
- **Three farms, each with a red barn:** pumpkins, apples and cows. And a windmill in the wheat, a farm stand by the road, and small houses along the lanes.
- **The farm lanes** make a loop you can drive. Fences, corn and pumpkins break when you drive through them, and the farmers get angry.
- **A peaceful zone:** farmers, cows and chickens, no mobs.

**[Open]** What the farm stand sells; whether something comes out of the corn at Night; whether the farmers stay angry after Pumpkin Army.

### 48.7 The road north: City Outskirts, Mountain Town, Mountain Peak [Outskirts "great" (you, 2026-12-19), with enemies added on the empty land; Mountain Town and Mountain Peak wait for your changes. Nothing built]
Three maps, one road going up: [outskirts_map.png](outskirts_map.png) (500 by 580 m), [mountain_town_map.png](mountain_town_map.png) (540 by 600 m) and [mountain_peak_map.png](mountain_peak_map.png) (800 by 700 m). Redraw them with `node tools/draw_north_maps.js`; the tool checks that every building stands on a road and that none overlap.

**The City Outskirts**
- **From you:** small houses and farmsteads outside the city walls; **Nedward the Foul** lives just outside the walls.
- **Claude's picks; overrule anything:** poorer and rougher than the East Farms, with mud lanes, patched roofs and vegetable patches. The **Mud Lanes** on one side of the road, the **Back Lanes** on the other, a tavern, a well, a **scrapyard** with wrecked cars, a pig farm and a grain farm.
- **Enemies on the empty land** (your idea, 2026-12-19; which ones are Claude's picks), 54 in all: a **bandits' camp** with a boss in the south-east, **road robbers** with a barricade on the road to Mountain Town, **wild dogs** in a den, **wild boars**, **crows** round a dead tree, **rats** in the scrapyard, and **muggers** by the gate, only at Night. The lanes with houses stay safe.
- **Nedward's hut** stands apart by the moat, with a telescope pointed at the City. It moves here from the west gate (§23).

**Mountain Town**
- **From you:** one of the three towns where you recruit soldiers (Automans, mission 3).
- **Claude's picks; overrule anything:** built on steps against the mountain, with one road of **hairpin bends** going up through it and stone steps as a short cut on foot. Green at the bottom, snow at the top.
- **The Square** with the inn and the town hall: you recruit here. A **mine** with a smithy, a gas station at the bottom, a MysticalEast at the top, a lookout over the river.
- **The parking at the top is the end of the road:** from there you walk, as in your story.

**The Mountain Peak (Thunder Mountain)**, straight from your "Gift of the God(s)":
- **The cottage** at the bottom: you wake up here when you fall.
- **On foot,** up a narrow, freezing path with **mountain wolves** and **the image of an angel, three times**.
- **Three jumps** over ravines, each harder than the last: the broken bridge, the ice pillars, the thin ridge.
- **The monastery:** steel gates you knock on with a charged heavy attack, empty halls, and the courtyard at the back where the monks pray. Asgrath, your own room, the target dummies.
- **Rabbits** close by for the blot, **mountain goats** a little further.
- **Claude's picks; overrule anything:** the summit behind the courtyard where the lightning strikes; an **ice cave** with the demon commander's item (the Witch's "War with the Dark"); and a **sled run** back down to the cottage, open once you've been with the monks, so you never have to do the jumps backwards.

**[Open]** Names for the inn, the tavern and the people of Mountain Town; what the angel is; a name for the bandit boss. **Beetleham** (the paladins' village with the church in your "War with the Dark") got its own zone south-east of the elves (your drawing, 2026-12-19).

### 48.8 The South Farms [Map approved by you 2026-12-19 ("great"); nothing built]
The map: [south_farms_map.png](south_farms_map.png), 1370 by 800 m. Redraw it with `node tools/draw_south_farms_map.js`.

**From you (2026-12-19):**
- **A lot bigger than planned:** a big farm zone with enough space for lots of enemies.
- **Tainted by magic leftovers:** reckless wizards leave mana everywhere, and it turns the land strange.
- **Witches** were busy here too, trying to corrupt the crops, so some **demons** have spawned.
- **A group of farmers in a hub** gives quests to help bring the zone back to peace.
- **The road breaks down the deeper you get** into demon and mana monster territory. (Claude's pick for how: whole up to the hub, then cracks, then holes, then loose slabs with mana in between. A **crater** past the Rotten Heart blocks the main road, so you go round it: over the southern farm track, or past the Wizards' Dump. Slabs make a fast car jump and shake. When the zone is at peace, the farmers mend the road, so the way to Wizard Town gets easy.)

**The places (Claude's picks; overrule anything).** You come from the City into the safe, green west. The further east you go, the stranger and harder it gets.
- **The Farmers' Hub:** behind a wooden fence, with a fire in the middle, a great barn, a kitchen, beds and a shop. Safe. The last good fields lie round it.
- **The Giant Vegetables:** mana made the cabbages, pumpkins and carrots as big as houses, and some of them bite.
- **The Lake Shore:** slugs in the reeds by Lake Sally.
- **The Black Corn:** the witches' work. A maze of black corn full of demons, with a witch circle hidden inside.
- **The Floating Fields:** pieces of farmland that hang in the air; you jump from one to the next.
- **The Wizards' Dump:** where the wizards of Wizard Town throw their old mana, in carts and barrels.
- **The Rotten Heart:** where mana and corruption meet, something grew. The boss of the zone, with a boss health bar.
- **Four witch circles:** demons keep coming out until you break the circle.
- **Empty farms** along the tracks, to win back.

**Enemies:** 264 places on the map, in packs of 6 to 10. Easy near the hub (crazy vegetables, living scarecrows), medium in the middle (slugs, small demons), hard in the east (big demons, mana monsters). Only the packs near you are switched on, so the game can handle it.

**Bringing back peace (Claude's picks):** each part has its own job. When it's done, that part turns green again, its farmers move back home, and the hub gets better.
1. **Dinner fights back:** beat the crazy vegetables and bring one home for the kitchen.
2. **Mop it up:** clean up the mana puddles.
3. **Four circles:** break the witch circles.
4. **Lost in the corn:** find a farmer who went missing in the Black Corn.
5. **Not in my field:** catch the wizards at the dump and make them stop.
6. **The Rotten Heart:** beat the boss. The whole zone turns green.

**Class ideas (Claude's picks):** a Wizard may drink from a puddle (full mana, strange side effects); a Witch may take over a circle instead of breaking it.

**[Open]** The quests' text and the farmers' names (your words, or I draft them for you to approve); what the boss looks like; whether some enemies stay after the peace, so you can still fight here; what the reward at the end is.

### 48.9 Wizard Town [Maps approved by you 2026-12-19 ("perfect!"); nothing built]

Maps: `docs/wizard_town_map.png` (from above, 1250 by 900 m) and `docs/wizard_town_side.png` (the heights). About twice as wide as first planned; new place on the world map.

**What you decided**
- A **huge** zone, and something special.
- **Special relief:** not flat.
- **Always midnight:** enchanted, because it makes the mana stronger.
- The look of your six pictures: a road of starlight under a castle with a giant planet behind it; red-roofed houses by the water; purple stone streets; a tavern under a blue tree; a hill path with round green roofs; green windows and a cold green sky.
- The maps of another game's wizard city are **inspiration only, never copied**. Taken from it: streets with a theme of their own, around a safe centre. Not taken: its layout, names, schools or street themes.
- **The town isn't a floating island.** It stands on solid ground: a mountainside that climbs from Lake Sally.

**The heights (Claude's picks; overrule anything)**
| Height | Place |
|---|---|
| under water | The drowned town, in Lake Sally |
| +5 m | The Lake Quarter: red roofs, piers, the Wizard Inn (the old wizard who tells Sally's story) |
| +15 m | Midnight Square and the Lantern Streets: purple roofs, shops, Lantern Tavern, the Blue Tree |
| +15 to +35 m | The Hill Gardens: round houses with green roofs |
| -40 m | The Gorge: a river of glowing mana, straight through the town |
| +60 m | The far side of the gorge |
| +95 m | The Wizard Academy on its rock, with the cellar for the demon item (Witch, the war) |
| +120, +145 m | The Moon Garden and the Star Tower: two small pieces of rock above the gorge, the only things that float |

- **The Star Road:** a road of light from the square, over the gorge, round and up to the Academy. Cars go faster on it.
- **The Upfall:** in the gorge the mana falls **up**. Jump in and it carries you to the Moon Garden. From there, stepping stones lead to the Star Tower and down to the Academy's side.
- A canal drops from step to step through the town into the lake.

**Always midnight (Claude's picks)**
- The sky turns to midnight as you go in, and back as you go out. The clock on the square stands still.
- The **real time keeps running** outside: the game's clock, quests and sleep don't change. So nothing that needs midnight elsewhere can be skipped by coming here.
- **Mana comes back twice as fast** here, for you and for everything magical you fight.

**Streets where magic went wrong (Claude's picks).** The centre is safe. Four streets aren't: each has a gate, its own colour and enemies, and a boss tower at the end.
| Street | What happened | Level |
|---|---|---|
| Grabby Row | The furniture came alive and grabs you | Easy |
| Page Lane | The books flew off and bite | Medium |
| Fizzle Street | A potion never stopped bubbling: slimes | Medium |
| Mirror Row | Your own reflection fights you | Hard |

- **The Wild Side** (south-east): spells that got away, and one that grew. 141 enemies in all, without the four bosses.
- Beat a street's boss and the wizards move back in. (Same idea as the South Farms.)
- **Other places:** potions, books, robes, magic weapons, pets, a MagicBurger, mana fuel, a practice ground, and glowing mushrooms to pick for potions.
- **Roads:** South Farms in the north, the Mana Well in the west, the Dragonfields in the south. The gates (17, 18, 19) stay as decided.
- **[Open]** The four bosses, quests for each street, what's in the Moon Garden and the Star Tower, and how you get down to the drowned town.

### 48.10 Lake Sally and the drowned town [Maps approved by you 2026-12-19 ("Yes good"); nothing built]

Maps: `docs/lake_sally_map.png` (from above, 1530 by 1110 m) and `docs/lake_sally_side.png` (the depths). The shores are the same as on the maps of Wizard Town, the South Farms and the Mana Well.

**What you decided**
- The story of Sally (your text): the well, the witch's laugh, the young wizard who let the water rise over the town. Nobody knows where the wizard is now.
- The plan (2026-12-19, "good plan"): piers with people who look for the town, boats, the drowned town to explore with the broken well in the middle, water elementals on the south shore, and a breathing potion from Wizard Town made with glowing mushrooms.
- The look of your picture: crooked houses with purple roof tiles, light falling through blue water, bubbles, red coral, kelp, and a dark blue fountain with yellow zigzags. That fountain is the well.

**Places (Claude's picks; overrule anything)**
| Place | What |
|---|---|
| The Mana Bay (south-west) | The lake now reaches the Mana Well, as it was already built there |
| The searchers' piers (east) | The people from your story, who want to find the town. Boats to row out with |
| The old road (east) and the south steps | The old streets still run into the water: you can walk straight in |
| The drowned town, -30 m | Crooked and broken houses to search for loot |
| The Wishing Well | In the middle, blasted to pieces, with something still glowing in it |
| The Dry Tavern | A tavern in a big bubble of air: safe, with beds and people |
| The Old Hall | At the end of the main street; drowned wizards keep watch |
| The Deep, -60 m | A dark hole in the west, with the boss: the **Old Pike** |
| The South Shore | Puddles and water elementals, along the road from the Mana Well to Wizard Town |

**Connected to every zone it touches** (your request, 2026-12-19; how is Claude's pick)
| Zone | How you get to the lake | Open |
|---|---|---|
| South Farms (25) | A farm track to the farmers' pier, with boats | From the start |
| Mana Well (26) | The planks that are already built, with boats; the stream from the well runs into the lake | From the start |
| Mountain Drive (24) | Steps down the cliff to a ledge you can dive from | From the start |
| Wizard Town (27) | The old road goes straight into the water; three piers | When Wizard Town's gate opens |

- A **shore path** on foot links them: from the south steps, past the Mana Well and the cliff steps, to the farmers' pier. In the north-east it stops at Wizard Town's wall until the gate opens.
- **When this gets built:** Mountain Drive needs a gap in its side for the steps, and the Mana Well's lake must be joined to the real one.

**Under water (Claude's picks)**
- You sink and **walk on the bottom**, slowly, with long floating jumps. Hold jump to swim up. This is new: the game has no swimming yet.
- You hold your breath for about 30 seconds. **Bubbles** from the ground fill it up again; there are eight spots in the town. A **Bubble Potion** lets you breathe for 5 minutes (one part of the day).
- Out of breath: you lose health until you breathe. No instant death.
- Guns shoot only a few metres under water; blades and magic work as normal.
- No cars in the water.
- **No way round Wizard Town's gate (17):** until that gate opens, an iron fence under water shuts the old road in the east, and Wizard Town's shore has a wall. The south steps are open from the start.
- The lake has day and night like everywhere. At Night the coral and the well give light. Midnight only starts at Wizard Town's shore.

**Enemies:** 150, without the boss. In the water pikes (easy), eels and drowned wizards (medium) and the Hall's guards (hard); on the shore small, normal and big water elementals.

**[Open]** Quests down there, what still glows in the well, whether you ever find the wizard, and what the Old Pike has swallowed.

### 48.11 The Tower of Bazel [Maps approved by you 2026-12-19 ("amazing!"); nothing built]

Maps: `docs/tower_map.png` (the land from above, 960 by 880 m), `docs/tower_inside.png` (the floors) and `docs/tower_views.png` (how big it looks from four places, at the real distances).

**What you decided**
- It is ridiculously huge and tall. You see it from far away and you are awestruck (2026-12-19).
- You learn teleporting there, because teleporting is the only way to get around in it (2026-12-19).
- The old scroll of Bazel lies at the very top (your story). It stands past the Mana Well (§31).

**The size (Claude's picks; overrule anything)**
- **1800 m tall**, 380 m wide. The Burj Khalifa, the tallest building in the real world, is 828 m. I first drew 1200 m, but from Smalltowne that looked too small.
- The top is above the clouds, broken into floating pieces, with a beam of mana going up. At Night its windows and the beam give light.

**The land around it (Claude's picks)**
| Place | What |
|---|---|
| Climbers' Camp (west) | People who gave up: beds, a shop, parking |
| The wooden stair (north) | Somebody tried to build a stair. It stops after 60 metres |
| Builders' Town (east) | Empty, broken houses to loot, with stone guards |
| The Stone Field (south) | Pieces that fell off the tower, big as houses; the big stone guards |
| The shadow | Moves over the land with the sun |

The road comes in from the Mana Well (16), a forest path goes out to the Gnomes (22). Enemies outside: 53.

**The floors (Claude's picks)**
| Floor | What | You learn |
|---|---|---|
| 1. The Hall of No Stairs | Bazel teleported, so nobody ever built stairs | Page one: teleport yourself 15 m, only in this tower |
| 2. The Clockwork | Ledges on turning gears | Timing |
| 3. The Glass Halls | You see where to go but can't walk there | Page two: through glass |
| 4. Bazel's Garden | Safe: wizards stuck here for years, beds, a shop, a balcony | - |
| 5. The Open Side | The wall is gone: clouds and wind | Page three: 25 m, and in mid-air |
| 6. The Dark | You can only teleport to what you see: light the ledges | Looking first |
| 7. The Broken Crown | Floating pieces round the beam. Boss: **Bazel's Shadow**, who teleports like you | - |
| 8. The top | The old scroll, and the whole world below you | Teleporting everywhere (Blink, as it is now: 25 m) |

- **Falling** puts you back on the last ledge you stood on and costs some health. It never throws you down the whole tower.
- **Blink stones** save your progress. Each takes you to any floor you already reached, or back to the ground.
- **Mana** comes back fast inside the tower, so you never wait long for the next jump.
- **The way down:** jump off the top and teleport just before you hit the ground.
- Enemies inside: 46, and the boss.

**When this gets built**
- The fog and the view distance would hide the tower from far away, so it needs its own simple far model that is always drawn.
- The small tower on Mountain Start goes away, and its quest moves here.

**[Open]** Which enemies live inside, whether Knights and Witches can climb it too (the pages could work for everyone in the tower), who Bazel was and where Bazel went, the lines of the people in the camp and the Garden, and the reward beside the scroll.

### 48.12 The Dragonfields [Maps approved by you 2026-12-19 ("great job again!"); nothing built]

Maps: `docs/dragonfields_map.png` (from above, 1250 by 950 m) and `docs/dragonfields_view.png` (what it looks like when you stand there).

**What you decided (2026-12-19)**
- A bit like the Automan zone but smaller: a big, open, purple zone.
- Nature is still there, but it fights for survival.
- The wizards were reckless again: they conjured a special kind of **purple mana that dragons love to eat**.
- The **Old One** stays in (my idea, you liked it): a dragon that has slept so long that it looks like a hill.
- Dark, burnt purple grass (§48.3).

**Places (Claude's picks; overrule anything)**
| Place | What |
|---|---|
| The Spill | Where the wizards did it: a broken stone circle full of purple mana. It runs out through cracks over the whole plain. Boss: **the Glutton**, a dragon that ate so much that it lives on top of it |
| Mana crystals | Grow all over the field. Dragons graze on them in herds |
| The Old One | 700 m long, its back 100 m up. One crack runs under its head, then on to the south, where it branches (your change): it smells the mana in its sleep |
| The Breath | Every few minutes the Old One breathes out and burns everything before its nose, the road too. You see the smoke first: wait, then run or drive |
| The Roost | A nest on its back, with eggs and a mother dragon. You walk up the tail |
| The Last Oak (south-west) | The biggest green place left: safe, with a clear stream |
| Old Meadow and five small green places | Nature that still holds on. Round them stand trees that are half green, half purple |
| The Sorry Camp (north) | The wizards who come to clean it up. Safe: beds, a shop |
| Dragonkin camp (west) | They herd dragons and keep them in a pen |
| Green Edge (south) | The elves' trees, which keep the purple out |
| Hot springs | Warm from the Old One's belly. Sit in them for health |

- **Open field:** cars can drive everywhere, as in the Automan Desert. The cracks are wide enough to jump with some speed.
- **Dragon bait:** break off a crystal and throw it. Dragons go for the mana first, and for you after that.
- **Grazing dragons leave you alone** until you hit them or touch their food. Small drakes and Dragonkin attack when they see you.
- **Roads:** Wizard Town in the north (gate 19), the elves in the south (gate 20).
- **Enemies:** 159, and the boss. The two mob zones that were here (Dragonkin, and the one south of the fields) are now part of this zone.

**[Open]** The first dragon quest, whether you can save the green places, what happens if the Old One wakes up (something for the end of the story?), what dragons drop, and the names of the wizards in the camp.

### 48.13 The Gnome Wizard and the Gnome Forest [Maps approved by you 2026-12-19 ("Beautiful!"); nothing built]

Maps: `docs/gnome_forest_map.png` (1680 by 1230 m), `docs/gnome_wizard_map.png` (450 by 300 m) and `docs/gnome_forest_view.png` (the mood).

**What you decided (2026-12-19)**
- **The Gnome Wizard** is obsessed with gnomes and wants to know everything about them, so the wizard set up a study on the path to their forest. It stands a bit further away, because gnomes are unpredictable. Still, things often disappear.
- **The gnomes** are shy and don't like to be followed. Most people stay away from them.
- **The forest** is deep, untouched and overrun by nature: the most magical and beautiful forest there is. No roads, only a few paths. Gnome villages here and there, but they don't want to be found.
- The paths in from the other zones are **scrambled mud paths**. The forest is much bigger than on your drawing and **connects the zones around it**.
- **Lots of animals to hunt**, and later forest creatures that you will add.
- The look of your five pictures: glowing blue mushrooms round a cauldron, a stone path between red mushrooms, a gnome in a pond with a frog, a pool full of stars under a waterfall, and a giant tree in blue mist over bright green moss.

**The forest (Claude's picks; overrule anything)**
| Place | What |
|---|---|
| Mooncap | The biggest village: blue mushrooms that give light, and a cauldron on a circle of runes |
| Redcap Row | Red mushroom houses along a path of old stones |
| Underroot | A village under the roots of a giant tree |
| Loghouse | A village in a fallen tree |
| Pocket | Six shy gnomes, the hardest to find |
| The Dreaming Tree | The biggest tree. Lie down on the moss and look up |
| The Star Pool | Water full of stars, under a waterfall |
| Frog Pond | Where gnomes bathe and talk to a frog |
| The Pile | Everything that ever disappeared |
| Stag Meadow | An open place with many deer |
| Three fairy rings | Step in one and you come out of another |
| Six empty dens | Kept free for your forest creatures |

- **Scrambled paths:** they wind, split, stop and fade away. They bring you through the forest, but never to a village. No cars, and the map doesn't show villages you haven't found.
- **How you find gnomes:** you see a pointed hat between the trees. Follow it quietly and from far away and it walks home along a trail you can't see. Come too close and it's gone in a puff of sparkles.
- **If a gnome catches you following,** something small from your bag may disappear: never quest items, gear or money. You always find it back on the Pile.
- **The light:** the trees are so thick that it is dusk under them, even by day, with beams of sun. At Night the mushrooms and the moss give light.
- **The green ones in your pictures** are forest goblins: old friends of the gnomes, calm and friendly, not like the Goblin Forest's.
- **Who lives there:** 66 gnomes; 108 animals to hunt (deer, hares, foxes); 32 boars, 42 will-o'-the-wisps that lead you the wrong way, and 24 bears. No boss.

**The study (Claude's picks).** Safe, with beds and a shop. The road stops there. A tower with a telescope on the forest, rows of garden gnomes as bait (three are missing), a gnome house nobody moved into, hides to watch from, footprints with chalk round them, strings with bells, a washing line with one sock left, and a board with everything that disappeared.

**Joins:** Gnome Wizard (21) and Hunters Lodge in the west, Tower of Bazel (22) in the north, the elves (23) in the east, the magic race track (28, new) in the south. The Dragonfields lie right behind the north-east corner, but thorns shut that side, because gate 20 has to hold. Three mob zones that lay here are now part of the forest.

**[Open]** The Gnome Wizard's name and quests (idea: a gnome book that you help to fill), what the gnomes want from you, and your forest creatures.

### 48.14 The elves' town [Maps approved by you 2026-12-19 ("Nothing, it's great"); nothing built]

Maps: `docs/elves_map.png` (680 by 800 m) and `docs/elves_view.png` (the mood).

**What you decided (2026-12-19)**
- The elves are **one with nature** and come from a **high culture far away**.
- This town is **temporary**. They are here to do **research into the dragons nearby**, and they will abandon it.
- The look of your eight pictures: a giant blue tree with lit windows and hanging homes, white marble baths with pink light, a black and white floor with pillars by the water, a tree in a glowing pool inside a hall, stairs between ivy and flowers with a blue waterfall, a stone path over a bridge with a goose, a dome in a lily pond, and a golden dome in a crystal garden.

**The town (Claude's picks; overrule anything)**
| Place | What |
|---|---|
| The Great Tree | The heart of the town: halls round the trunk, with a stair that winds up |
| The Dragon Watch | A tower with a telescope on the Dragonfields, drawings and dragon scales |
| The Nest | Three dragon eggs they found and keep warm |
| Hall of the Seed | A tree from their home, in a pool that gives light |
| The Marble Baths | Pink light, warm water |
| The Star Terrace | A black and white floor by the water, to look at the stars |
| The Gold Dome | Shops, beds and a crystal garden |
| The Ivy Steps | Stairs up to an old ivy house, with a blue waterfall |
| The Moon Garden | Rings of flowers round a fountain |
| Lily Lake and Goose Bridge | A dome on an island, swans, and a goose that won't move |
| The Hanging Homes | 35 homes that hang in the trees on strings of light |

- **One with nature:** they cut no tree. Homes hang, halls grow round trunks, and the marble only lies on the ground.
- **You can see they won't stay:** crates and carts at the road, and an empty ring where a house stood. Elves talk about home, not about here.
- **Leaving (idea for later):** when their research is done, they go. The town stays empty, the lights go out and plants grow over it, but you can still walk round in it.
- **Crystals** along the north side keep the purple mana out (this is the Green Edge of §48.12).
- **Day and night** are normal here. At Evening and at Night everything gives light.
- **Safe:** no fights. 66 elves, shops and beds. Cars stay on the road round the town.

**Joins:** Gnome Forest (23) in the west, Dragonfields (gate 20) in the north, magic race track in the south. The town is bigger than on your drawing, so it now reaches up to the Dragonfields. The mob zone beside it stays.

**[Open]** When the elves leave and whether you cause it, what they want to know about the dragons (and what they do with the eggs), where their home is, names, quests and lines.

### 48.15 The road east: Witches' Camp, First Elf Town and the magic race track [Maps approved by you 2026-12-19 ("Nothing, it's great"); nothing built]

Maps: `docs/east_ruins_map.png` (both ruins, 840 by 420 m), `docs/race_track_map.png` (1160 by 560 m) and `docs/east_view.png` (the mood).

**What you decided (2026-12-19)**
- The two "room for more" places get a story. **Closest to Smalltowne: an abandoned witches' camp**, overrun with skeletons and undead.
- **Next to it: the first elf settlement, which failed** because the witches attacked it. Nature already took it back, and there are undead monsters to fight.
- **The elves made the magic race track** to keep the witches and skeletons away from them. It is not a place you go to race: it is **the main road** from the failed settlement to the elves' town, and that road is a racetrack. The mechanics below are good.

**Witches' Camp (Claude's picks; overrule anything).** Dead trees and torn tents. Places: the Spilled Cauldron, the Bone Field (24 graves, most of them open) and the hollow of the **Bone Giant**, a boss made of all the bones the witches had left. 36 skeletons (easy) and 8 undead (medium).
- **Why it is empty (idea):** the witches woke the dead to attack the elves. The dead won, and then turned on the witches too.

**First Elf Town (Claude's picks).** Thick green over white ruins. Places: the Burned Tree (their first Great Tree), the Broken Dome, the Green Baths and the fallen homes: the same buildings as in the new town, so you see what was lost. 53 undead (medium), some with moss and flowers growing on them.

**The magic race track (Claude's picks, mechanics approved)**
| Part | What |
|---|---|
| The Light Gate | Where the old road ends. Elf guards let the living in. No car? They lend you a cart |
| The Jump | Over a pond |
| The Floating Road | A piece that hangs in the air |
| The Loop | You need speed to get round |
| The Corner that changes | Three ways; it picks another one each time |
| Speed strips | Make you faster |
| Mana puddles | Make you slide |
| Two short cuts | Hidden between the trees |

- **Why the dead can't cross:** the road gives light, a row of crystals closes the woods beside it, and skeletons are too slow for the Loop. Bones lie along the first part.
- **If you fall off or go too slowly,** you are put back at the start of that piece. You lose nothing.
- The road works both ways.

**Joins:** Smalltowne (9), Witches' Camp - First Elf Town (29), First Elf Town - race track (30), race track - the elves (31). The path from the Gnome Forest (28) comes out just behind the Light Gate.

**[Open]** Whether witches still come back to the camp, what the Bone Giant drops, whether you can save or bury the elf town, names, quests and lines.

### 48.16 Places in the story files that have no spot yet (checked 2026-12-19)

You asked whether any zones were forgotten. Claude went through all the files in the Developer Text Folder. **No whole zones are missing** now that Beetleham and the Templar HQ are on the world map. Three smaller places are:

| Place | Where it comes from | Claude's pick |
|---|---|---|
| **The elves' hospital** | Purp (the Party Orcs' quest): you get elvish medicine there, but only if you're sick | In the elves' town, by the Hall of the Seed |
| **The horse witch's ranch** | Horse Thief (Witch side quest): the undead horse lives there | Beside the Coven |
| **The Sodapoppers factory** | Purp: overrun by a new enemy, with a boss's office and a production line | At the edge of Subadoo's New City |

**Good to know**
- The elves leave one day, so the Purp quest must be possible before that, or the medicine must also be for sale somewhere else.
- **The way to Beetleham fits your story:** you flee east and then go south (Subadoo, South Farms, Wizard Town, Dragonfields, the elves, Beetleham), and heal the same zones on the way back. Gates 18 to 20 must be open by then.
- **The Templar HQ** was already small in the north of the desert map (§48.5). It is now its own zone, with the Hill across from it.

**Zones still to design:** none. The mob fields are in §48.22 and the Starting Crater in §48.23.

### 48.17 King's Keep [The feeling of the outside approved by you 2026-12-19; the maps are a proposal. Not built]
Two pictures: from above, [kings_keep_map.png](kings_keep_map.png) (720 by 520 m), and the halls, [kings_keep_inside.png](kings_keep_inside.png). Redraw both with `node tools/draw_keep_maps.js`.

**The look to keep:** [kings_keep_look.png](kings_keep_look.png), taken in the game from inside the City. The castle you see there now (`CityLook.castle`) is a placeholder; the real Keep must give the same feeling. To compare later: `city_shots.tscn` with the prefix `8`.

**From you (2026-12-19):**
- The Keep is great as it is and **feels grand when you stand in the City**. Keep that grand, imposing look.
- **The castle there now is only a placeholder.** The real one needs the same imposing feel: **it must look huge.**
- The inside has **tons of halls and rooms, fit for a true king**. Your six pictures are kept in `reference/art/kings_keep_*`, only on your computer.

**What must stay the same when it's built:**
- **The place:** about 450 m from the middle of the City, behind the north wall. The zone on the world map lay roughly a kilometre further away, where the castle would look much smaller, so it moved to where the castle stands (2026-12-19).
- **The size:** at least as big as now: about 240 m from the ground to the top of the highest tower, on a 60 m hill. Never smaller; bigger is fine.
- **What makes it look huge (Claude's picks):** it stands high above the wall and the roofs, so you always look up at it; many tiny windows and small towers next to the big one; haze round its foot; and nothing else near the City as tall.
- **The shape:** one tall tower just off the middle, twelve lower ones stepping down round it, pointed roofs, a round wall. Blue-grey in the haze by day, small warm windows against a purple sky at Night.
- It always stays visible from the City, also when the real Keep isn't loaded.

**The inside, from your pictures:**

| Place | Look |
|---|---|
| **Throne room** | Grey stone, gold ribs on the ceiling, tall stained glass, a red carpet over a black and white floor, armour along the walls, a gold throne on round steps |
| **Golden Gallery** | A very long hall: gold pillars, tall windows with red curtains and low sun, chandeliers, a painted ceiling, red sofas |
| **Guards' Hall** | Pale marble, high arches, carved wooden doors, a row of guards in dark armour with cloaks and spears |
| **Grand Stairs** | Two curved stairs round a landing with a star in the floor, red carpet, banners, white cloth and flowers |
| **Castle gardens** | Clipped hedges and round ponds inside the walls |
| **The way up** | A road past the cliff to a gatehouse with two guards |

**Claude's picks for the rest; overrule anything:**
- **The way through:** gatehouse, gardens, Guards' Hall, Grand Stairs, Golden Gallery, throne room. Each one is bigger than the last.
- **More rooms:** feast hall (the feast in the Knight story), ballroom, royal library, chapel, war room, treasury, trophy hall, portrait gallery, kitchens, guest rooms, guards' rooms, servants' passages, a dungeon, a wine cellar.
- **Ghoulie's office** is bigger than you'd expect and full of paperwork; he does the real ruling.
- **The King's rooms** at the top of the tall tower, with a balcony over the City. The Automan assassin strikes here.
- **Secret passages** behind paintings link the King's rooms, his study, the library and the wine cellar. From there a tunnel comes out in the King's Woods.
- **The King's Road:** one road from the City, round the foot of the hill and up to the gatehouse on the far side. You see the Keep from every side before you're in.
- **The halls run towards the City:** you come in at the gardens and end at the throne, with its stained glass looking out over the City. The gardens lie behind the Keep, so the view from the City stays the same.
- **Outside:** the royal stables (parking), an orchard, the Mirror Pond and the King's Woods. The open fields with mobs start where the woods end.
- **About 39 guards.** No fights here until the story brings them.
- **In the final battle:** your picture with the broken wall and daylight on the stairs is how the Grand Stairs look once the Dark Lord is there. You fight through the same rooms in the same order, up to the throne room.
- All coats of arms are our own.

**Not fixing the placeholder (you, 2026-12-19):** its round towers and hill are drawn inside out (`CityLook.lathe`). When the real Keep is built, its walls must face the right way.

**[Open]** The King's name; quests inside the Keep; which rooms you can enter before the story takes you there.

### 48.18 Knights HQ [Proposal, 2026-12-19; nothing built]
The map: [knights_hq_map.png](knights_hq_map.png), 460 by 460 m. Redraw it with `node tools/draw_knights_hq_map.js`.

**The idea:** a proud old castle in the mountains that turns out to be a bit of a clubhouse up close. Clearly smaller than King's Keep.

**From your story:** the HQ opens after the Knight quests in the City; **Ghoulie waits in your new lodgings** once you've done its first quests; it has more quests and training; and it's where the army gets ready.

**Claude's picks; overrule anything:**

| Place | What you do there |
|---|---|
| **The Great Hall** | Feasts and the bar; Bob's war room is upstairs |
| **The Yard** | Where everyone gathers, round a big sword in the floor |
| **Your room** | Sleep, store things, and get Ghoulie's missions |
| **Sword yard** | EnergyKnight's lessons |
| **Shooting range** | Bossman Steve's lessons |
| **The jousting field** | Lance and the knight cars |
| **The garage** | Rollo: fuel, repairs, knight cars |
| **The Rose Lookout** | Above the cliffs, with a view of the sunset over the ocean; for Lance's courting lessons and for dates |
| **Gym, armoury, stables** | Training, gear, horses |
| **Obstacle course** | A run beside the path to the open field with mobs |
| **The army's tents** | They fill up as the war comes closer (missions 3 to 5) |

- **You can drive all the way into the Yard.** There's one road in, from the City's west gate.
- **About 39 knights.** A safe place: no fights.

**[Open]** Whether Witches and Wizards may come in; the first quests here; names.

### 48.19 Beetleham [Proposal, 2026-12-19; nothing built]
The map: [beetleham_map.png](beetleham_map.png), 970 by 510 m. Redraw it with `node tools/draw_beetleham_map.js`.

**From you (2026-12-19):**
- A **cozy mountain village** with a **huge, beautiful church**, next to a **grand river**.
- **The road there goes up and down a mountain.**

**From your story (War with the Dark):** a small outpost posing as a village. The church is the paladins' headquarters, with an underground war room; you sleep in the monastery; you fetch water, wolf pelts, berries and grapes, get baptized in the river, and heal the sick.

**Claude's picks; overrule anything:**
- **The way in:** from the elves, hairpins up to a snowy pass and hairpins down again. On the last bends you see the whole valley, with the church in the middle.
- **The church:** by far the biggest thing here: white stone, blue roofs, gold domes, two front towers, stained glass. About 150 m long, on a white terrace, with the **Baptism steps** going down into the river.
- **The river:** about 44 m wide. It starts at a waterfall in the mountains and runs through the whole valley.
- **The village:** about 40 small buildings with warm roofs round a little square: an inn, a bakery, a mill and the House of the sick (you use the blessing there).
- **Across the bridge:** vineyards, berry bushes, and the Wolf woods for the pelts (14 wolves, medium). So every chore in your story has its own spot.
- **The joke:** it's an outpost pretending to be a village, and not very well. The haystacks have a paladin sitting in them.
- **The paladins drive little round cars** (our own make). The priest blesses one in the garage, for your drive in the final story.

**[Open]** Names for the priest and the paladins; whether you can come here before the story sends you; whether the blessed car is one of these.

### 48.20 The mob zones: the rule [From you, 2026-12-19]
- **Mob zones are open fields.**
- **They fit and attach to the areas round them, usually:** you walk in from the zone next to them, and they look like that zone.
- **No roads, not even mud ones.** A path in a neighbouring zone stops before the field starts.
- **Every zone has one to three mob fields of its own, related to that zone** (2026-12-19).

### 48.21 The Templar HQ [Proposal, 2026-12-19; nothing built]
The map: [templar_hq_map.png](templar_hq_map.png), 600 by 480 m. Redraw it with `node tools/draw_templar_hq_map.js`.

**From your story (Automans, missions 7 to 10):** the Automans wrecked the Templars' camps, so they're weak and desperate. Your army gathers on **the hill just across from the broken HQ** and finishes them. While you look after the wounded, the Automans come back and show no mercy, and you run for the City.

**Claude's picks; overrule anything:**
- **A big white fortress** with blue roofs and gold, already shot to pieces when you get there.
- **The Hill** in the west: your army, its tents and three cannons, with a clear view of the fortress.
- **Between them:** craters, wrecked cars and barricades to hide behind.
- **Three ways in:** the **big hole** in the wall facing the Hill (most of your army goes there), the **broken gate** (you can drive in), and an **old drain** that comes out in the jail.
- **The Round Temple** in the middle, with half its dome gone. The **Grand Master** waits inside with eight guards: the boss.
- **The jokes** fit the Templars you know: the **perfect parking**, with one car crooked; the **Fines office**; a **jail** for people who parked wrong; and the mast of **Templar Radio**. Knock it out and the station goes silent.
- **The enemies:** 56 Templars (medium), 8 guards and the Grand Master (hard).
- **After you win:** the Automans come in through the hole in the east wall, and you escape by the road south.

**[Open]** The Grand Master's name and what he drops; what the fortress is afterwards (Claude's pick: an Automan post with a flag to take).

### 48.22 The mob fields [Proposal, 2026-12-19; nothing built except J]
Three sheets: [the north](mob_fields_north.png), [the coast and the Black Forest](mob_fields_west.png), [the Mana Well, the Tower and the elves](mob_fields_east.png). Redraw them with `node tools/draw_mob_maps.js`; the outlines are in `tools/mob_zones.js` and the world map uses the same ones.

**From you:** open fields that attach to the areas round them, no roads (§48.20). The places are from your maps; the openings are new, and A and B moved a bit so they reach their neighbours. **Which mobs live where is Claude's pick; overrule anything.**

| | Field | You walk in from | Who | Level | The trick |
|---|---|---|---|---|---|
| A | Goat Slope | Mountain Town | 14 mountain goats, the Old Ram | Medium, hard | They ram you, off a ledge if they can |
| B | Wolf Moor | Field C | 12 wolves, 2 pack leaders | Medium, hard | Beat both leaders and the packs run off |
| C | The King's Hunting Field | King's Keep, west side | 10 royal deer, 8 poachers | Harmless, medium | The deer only run; the poachers shoot |
| D | Dummy Field | Knights HQ, past the obstacle course | 16 loose training dummies, a big one | Easy, medium | Hit once too often. Now they hit back |
| E | Rice Fields | Subaru Mountain | 12 kappas, the Old Kappa | Medium, hard | Bow: they bow back, spill the water on their head, and are weak |
| F | Gull Cliffs | Mountain Start | 18 giant gulls, the Gull King | Easy, medium | They steal food from your bag; beat them and you get it back |
| G | Web Field | Black Forest road, Gnome Wizard | 12 giant spiders, a very big one | Medium, hard | Webs slow you down; fire burns them |
| H | Bear Field | Black Forest road, Deep Black Forest | 7 bears, the Sleeping Bear | Medium, hard | The big one sleeps until you wake it |
| I | Goblin Field | Black Forest road, Deep Black Forest | 18 goblins, 3 orcs | Easy, medium | Packs of three, with piles of stolen things |
| J | Boar Grounds | Hunters Lodge | Boars and tuskers | | **Already built** (§36.1); nothing changes |
| K | Pumpkin Field | Witches' Camp | 14 walking pumpkins, a giant one | Medium, hard | They look like normal pumpkins until you come close |
| L | Goose Field | Smalltowne side of the Black Forest, Goblin Forest | 12 angry geese, the Goose King | Easy, medium | The first field you find |
| M | The South Shore | Mana Well | Water elementals | Medium, hard | Designed with Lake Sally (§48.10) |
| N | Slug Meadow | Mana Well | 14 glow slugs, a fat one | Medium, hard | They shoot mana water at you |
| O | Stone Field | Tower of Bazel, west side | 8 stone golems | Hard | Just rocks, until you walk past |
| P | Apprentice Field | Tower of Bazel, north side | 12 lost apprentices | Medium | They teleport, mostly to the wrong place |
| Q | Unicorn Field | The elves | 8 unicorns, the Old Mare | Hard | The elves say they're gentle |

**For all of them (Claude's picks):**
- **Mobs come back** after about two minutes, never while you're looking or close by (as at the hubs, §36).
- **The strong one** comes back once a day and has the 10% gear chance of a tusker (§47.2).
- **Trees or rocks close the sides.** Where they stop, you can walk in.
- **New enemies to make:** goats, poachers, dummies, kappas, gulls, bears, pumpkins, geese, glow slugs, golems, apprentices and unicorns. The others exist.

**[Open]** What each one drops.

### 48.23 The Starting Crater [From you, 2026-12-19; nothing built]
The map: [starting_crater_map.png](starting_crater_map.png), 330 by 320 m. Redraw it with `node tools/draw_starting_crater_map.js`.

**From you:** the starting hill gets its own zone right below Smalltowne, and it's a **crater** now.

**Claude's picks; overrule anything:**
- **You made the crater.** You fell out of the sky into this world, and you wake up at the bottom in a hole in your own shape. It's about 130 m across and 14 m deep, and it still smokes.
- **Walking up out of it** teaches you to move. You see only the crater at first, and then the world when you reach the edge.
- **The edge:** EnergyKnight waits there between empty cans, on the spot with the **first view of Smalltowne**. From there the race to town starts, as now.
- **All the trees are knocked over,** pointing away from you. Glowing chips lie around that came down with you.
- **A flattened car,** still warm. Nobody asks whose it is.
- **The scarecrow's field** lies by the road into town.
- **Later that day** people from town stand on the edge, looking.
- **Safe:** no enemies.

**When this gets built:** the hill leaves Smalltowne; the start of the story, EnergyKnight's spot and the race move (`story_director.gd`: HILL_SPAWN, HILL_EK), the forest path gets longer, and his lines that mention the hill need a check with you.

**[Open]** What the glowing chips are, and whether they matter later.

### 48.24 Small mob fields for every zone [Places "good" (you, 2026-12-19); the mobs are Claude's picks; nothing built]
**From you:** A to Q and the crater "all look great"; fill the empty spaces on the world map with more small mob zones; every zone has one to three of its own, related to the zone; first the places, then the mobs.

34 new fields (R to AY) on the [world map](world_map.png), most of them 150 to 400 m across, so there are 51 now:

| Zone | Fields | Zone | Fields |
|---|---|---|---|
| Mountain Peak | AI, AJ | Dragonfields | Y |
| Mountain Town | A, R | Gnome Wizard | G |
| City Outskirts | AK | Gnome Forest | Z |
| East Farms | U | Hunters Lodge | J |
| The City | S | Deep Black Forest, Black Forest | G, H, I |
| King's Keep | B, C | The elves | Q, AC |
| Knights HQ | D, AL | Beetleham | AD, AU |
| South Farms | AM | Magic race track | AT |
| Subaru Mountain | E, V | First Elf Town | AE |
| Subadoo | AN | Witches' Camp | K |
| Automan Desert | W, AO | The Coven | AX |
| Templar HQ | AP, AQ | Smalltowne | L |
| Wizard Town | X, AR | Starting Crater | AV |
| Lake Sally | M, AS | Goblin Forest | L, AF |
| The Mana Well | N, AA, AB | Orc Camps | AW |
| Tower of Bazel | O, P | Mud Swamps | AG |
| Mountain Drive | T | Beach | AH |
| Mountain Start | F | Mermaid Waterfalls | AY |

- AB is only reached through AA.

**Who lives there** (you: "choose the mobs"; each fits its zone; overrule anything). Four sheets: [the mountains and the City](mob_fields_small_1.png), [Subadoo, the desert and the farms](mob_fields_small_2.png), [the middle and the east](mob_fields_small_3.png), [the coast and the south](mob_fields_small_4.png). Redraw them with `node tools/draw_mob_maps.js`.

| | Zone | Field | Who | Level | The trick |
|---|---|---|---|---|---|
| R | Mountain Town | Mole Field | 10 mine moles and a big one | Medium, hard | They dug out of the mine. They come up right under you. |
| S | The City | Bull Field | 8 bulls and Big Bertus | Medium, hard | Escaped from the City market. Don't come in a red car. |
| T | Mountain Drive | Lizard Ledge | 10 rock lizards and a huge one | Medium, hard | They drop their tail and run. The tail fights on. |
| U | East Farms | Fox Field | 12 foxes | Easy | They stole the farms' chickens. Bring one back. |
| V | Subaru Mountain | Monkey Field | 14 monkeys and the Old Monkey | Easy, medium | They throw fruit. Block it and you can eat it. |
| W | Automan Desert | Scorpion Field | 12 scorpions and a giant one | Medium, hard | Poison. Stay away from the tail. |
| X | Wizard Town | Gargoyle Field | 8 gargoyles | Hard | They only move when you don't look. |
| Y | Dragonfields | Ember Field | 10 fire elementals and a big one | Hard | Born from dragon fire. Dodge long enough and they burn out. |
| Z | Gnome Forest | Mushroom Field | 16 angry mushrooms and a fat one | Easy, medium | Their dust makes you sneeze. |
| AA | The Mana Well | Frog Field | 12 giant frogs and the Frog King | Medium, hard | Grown huge on mana water. Their tongue pulls you in. |
| AB | The Mana Well | Troll Field | 3 trolls | Hard | Slow, and very strong. Behind the frogs. |
| AC | Elves | Bee Field | 16 giant bees and the Queen | Easy, medium | The elves' bees. Their honey heals you. |
| AD | Beetleham | Beetle Field | 12 giant beetles and a very big one | Medium, hard | Flip them on their back and they're helpless. |
| AE | First Elf Town | Ghost Field | 10 elf ghosts | Medium | From the first elf town. Magic hurts them most. |
| AF | Goblin Forest | Pig Rider Field | 8 goblins on pigs | Medium | Knock the goblin off and the pig runs away. |
| AG | Mud Swamps | Croc Field | 6 crocodiles | Hard | Right behind the Mud Swamps. Not for beginners. |
| AH | Beach | Wreck Field | 8 wreck crabs and a big one | Easy, medium | They wear car parts as a shell. |
| AI | Mountain Peak | Yeti Field | 5 yetis | Hard | They throw snowballs the size of your head. |
| AJ | Mountain Peak | Cloud Field | 10 small thunderclouds and a big one | Medium, hard | The Thunder Monks lost them. Lightning follows metal. |
| AK | City Outskirts | Scrap Field | 10 scrap men and a big one | Medium, hard | Scrapyard rubbish that got up. Arms first, then the rest. |
| AL | Knights HQ | Failed Knights' Field | 10 failed knights | Medium | Failed the exam. They block a lot, mostly the wrong way. |
| AM | South Farms | Tainted Cow Field | 8 tainted cows and a big one | Medium, hard | Two heads. They spit glowing milk. |
| AN | Subadoo | Umbrella Field | 10 one-eyed umbrellas | Medium | Old umbrellas that came alive. They hop, and they lick. |
| AO | Automan Desert | Worm Field | 4 sand worms | Hard | They hear you walk. Stand still and they lose you. |
| AP | Templar HQ | Deserters' Field | 10 Templars who ran away | Medium | Hiding from the war. They still fine you for parking. |
| AQ | Templar HQ | Vulture Field | 12 vultures and an old one | Easy, medium | They grab what your enemies drop. Be faster. |
| AR | Wizard Town | Book Field | 12 loose spell books and a thick one | Medium, hard | They bite, and open on a random spell. |
| AS | Lake Sally | Fish Field | 12 fish with legs and a fat one | Easy, medium | They walked out of the lake. Nobody knows why. |
| AT | Magic race track | Kart Field | 8 loose race karts | Medium | Nobody's in them. They still race. |
| AU | Beetleham | Imp Field | 14 imps and a big one | Medium, hard | From the Dark. They run when the church bells ring. |
| AV | Starting Crater | Star Slime Field | 8 star slimes | Easy | They came down with you. The easiest mobs there are. |
| AW | Orc Camps | Beast Field | 5 War Beasts | Hard | Run away from the camps. The orcs don't want them back. |
| AX | The Coven | Broom Field | 10 loose brooms | Easy | They sweep you off your feet. |
| AY | Mermaid Waterfalls | Jellyfish Field | 10 floating jellyfish and a big one | Medium, hard | They float over the grass. Touching them stings. |

- The rules of §48.22 count here too: they come back after two minutes, the strong one once a day.
- **Already in the game:** War Beasts, crocodiles and Templars. The goblins on pigs use the goblin and a new pig. The others are new, so they get built a few at a time, together with their zone.
- **Star slimes** are the easiest mobs, for right after the start. They "came down with you", like the glowing chips in the crater (§48.23).

**[Open]** What each one drops.
