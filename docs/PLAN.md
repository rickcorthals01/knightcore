# Milestone 1 plan: the Smalltowne vertical slice

> Rewritten 2026-12-10 from everything decided in the design interview. Every item traces back to [GDD.md](GDD.md) (section numbers in brackets).
> Items marked **[Proposed]** are my suggestions that you haven't confirmed yet; they're listed together at the bottom.

**Goal:** a complete play session in Smalltowne. You create your character, wake up on the starting hill, live the Smalltowne life (eat, drink, flirt, punch people, sleep), play story beats 1–6, unlock the car, pick up Globby's potions, and drive out of town. No hard bugs, and saving and loading works throughout.

**How each phase works:**
- Each phase ends with something you can **play and test** in Godot, and a "Test" line telling you exactly what to try.
- Art is grey-box placeholders (simple shapes) until real models exist. Placeholder models are made with Blender scripts.
- After each phase: you playtest, I fix what feels off, and we commit to git (once your git name and email are set).

---

## Phase 0: project setup ✅ done
- [x] Godot 4.7 project, Forward+, full resolution (1280×720 base, scales with the window). No PS1 shader. [GDD §1]
- [x] Folders, an input map for keyboard, mouse and gamepad (`tools/setup_input_map.gd`)
- [x] Autoload systems: EventBus, ContentSettings, GameState, Clock, PlayerStats, Inventory, Relationships, QuestManager, SaveSystem
- [x] Dialogue Manager v4.2.0 for hand-written dialogue
- [x] `tools/smoke_test.gd` (a headless system check) and `scenes/tests/look_test.tscn` (render comparisons)

## Phase 1: first-person player ✅ built, waiting for your playtest
- [x] First-person controller: walk, sprint (uses Energy), jump, crouch, gravity, slopes, stairs, head bob [§1]
- [x] Mouse look and gamepad look, with a sensitivity setting
- [x] Placeholder first-person arms in view
- [x] A crosshair dot during play. The **knight's-gauntlet cursor** appears in menus, shops and dialogue. Esc frees the mouse. [§1]
- [x] A grey-box test room with ramps, stairs and a few props
- [x] Automated movement test: `scenes/tests/player_test.tscn` (20 checks)
- **Test:** walk, sprint until Energy runs low, jump, crouch, look around; press Esc and see the gauntlet cursor.

## Phase 2: stats, equipment and buffs (the core of everything) ✅ built, waiting for your playtest
- [x] **Stats:** Health, Strength, Stamina, Intelligence, Charisma, Corruption. Final value = base + gear + buffs. [§5.1]
  - Strength → melee damage
  - Stamina → max Energy, Energy regeneration, damage reduction
  - Intelligence → max Mana, Mana regeneration, spell damage
  - Charisma → flirting and dialogue
  - Corruption → dark magic and manipulation (unused until later)
- [x] **Resource bars:** Health, Energy (base 200) and Mana (base 150), with regeneration [§5.1]
- [x] **Equipment slots:** helmet/hat and hands (class-locked, and empty until you pick a class), chestpiece, legs, belt, boots and weapon. Items are data files with stat modifiers and class restrictions. [§5.2]
- [x] **Starting outfit:** Rag Chestpiece, Rag Legs, Cheap Belt, Broken Boots (no modifiers) [§5.2]
- [x] **Buff system:** [§5.3]
  - Timed modifiers in **real minutes**, to stats, max Energy/Mana or regeneration.
  - Every consumable is its own buff and stacks; the game keeps a count per item type (beers, burgers).
  - Follow-up debuffs, e.g. **Sugar Crash** after an energy drink.
  - Skipped time (sleep, blackout) runs all timers forward.
  - Untimed debuffs with their own end condition (**Fat**: walk 500 m).
- [x] **HUD**, in the placeholder "Ignite the Depths" style: [§12]
  - A thin red health bar bottom left, with Energy and Mana bars under it (no numbers or name)
  - Buff and debuff icons just above the bars (timers are on the character screen)
  - Enemy name and health bar top centre
- [x] **Character screen:** your equipped gear, your stats, and your active buffs (press **C**; the game pauses while it's open)
- [x] **Debug menu (F1):** add buffs, skip time, give test gear, change class, change bars and silver, save and load
- [x] Automated test: `tools/stats_test.gd` (69 checks against GDD §5)
- **Test:** equip and unequip test gear and watch the stats change; add test buffs with the debug menu, watch them tick down and expire.

## Phase 3: time and the day/night cycle ✅ built, waiting for your playtest
- [x] **7 stages:** Sunrise → Morning → Midday → Afternoon → Evening → Night → Midnight, **5 real minutes each** (a 35-minute day; it was 10 and 70 until 2026-12-16). [§6]
- [x] Lighting, sky and fog change per stage
- [x] Time display: a short notice when the stage changes ("Evening", "Day 2, Sunrise"), and the day and stage on the character screen. No clock on the HUD, to keep it quiet.
- [x] **Sleeping** (a bed at the Tavern) skips **3 stages**; buff timers run forward by 30 minutes [§5.3, §6]
- [x] Opening hours: the Job Center is open daytime only and closed on day 1; MagicBurger, MysticalEast and the Tavern are always open [§6]
- [x] Basic interaction, built early for the bed: look at something and press **E** ("[E] Sleep" shows under the crosshair). Phase 5 builds talking on top of it.
- [x] Debug menu: skip 1 minute, 1 stage or 3 stages, and run the clock 60× faster
- [x] Automated tests: `tools/time_test.gd` (27 checks), plus sleeping in the movement test. `scenes/tests/stage_shots.tscn` renders every stage.
- **Test:** watch a full day pass (sped up in debug); sleep and confirm the stage jumps by 3 and buffs expire correctly.

## Phase 4: consumables, drinking and eating ✅ built, waiting for your playtest
- [x] **Quick slots 1–4** for consumables: press the number and your hand drinks, eats or smokes it (placeholder motion). Pick what goes in each slot from the bag on the character screen. [§5.3a]
- [x] **Items:** [§5.3]
  - Silk Road Smokes (15 silver): +1 Charisma, −10 max Energy, −10 max Mana, 10 min
  - Magic Burger (10 silver): +5/s Energy and Mana regeneration, 10 min
  - Beer (5 silver): +1 Charisma per beer up to 5, 10 min each
  - Energy drink (EnergyKnight's gift): +50 max Energy, +10/s Energy regeneration, 10 min, then Sugar Crash (−50 max Energy, −5/s regeneration, 5 min)
- [x] **Drunk system:** [§5.4]
  - Beer count = active beer buffs; it drops as each beer's timer ends.
  - Tier bonuses: at 3, 5, 7 and 10 beers.
  - **5 drunk camera levels**, at 1, 3, 5, 7 and 10 beers, getting worse as you drink.
  - 11th beer: **projectile vomit** (clears buffs; damage and debuffs scale with buff count, capped at the 3-buff version), then **black out**: wake in the same spot, 2 stages later.
  - **Hangover** (30 min: max Energy halved, −5/s Energy regeneration) after vomiting or sleeping with 5+ beers.
- [x] **Overeating:** **Full** at 3 burgers, **Filled** at 5, **Fat** after sleeping while Filled; Fat clears after walking 500 m in total [§5.5]
- [x] A training dummy in the test room (shows its health bar and what each hit did)
- [x] Debug menu: give 12 of each consumable; walk off 100 m of Fat
- [x] Automated tests: `tools/consume_test.gd` (48 checks), plus drinking from a quick slot and vomiting on the dummy in the movement test. `scenes/tests/drunk_shots.tscn` renders the drunk levels.
- **Test:** drink your way through all 5 drunk levels and vomit on a training dummy; eat 5 burgers, sleep, and walk off the Fat.

## Phase 5: talking, dialogue and flirting ✅ built, waiting for your playtest
- [x] An interact prompt when you look at a person or object
- [x] **Text boxes:** every NPC answers with a short one-line text box [§9]
- [x] **Full conversations** (Dialogue Manager) for characters who have them: speaker name, **typewriter text**, choice buttons [§9]
- [x] Dialogue can read and change game state: items, silver, flags, affection, buffs
- [x] **Flirting:** [§9]
  - A Flirt option for young women.
  - Choosing Flirt opens 3–4 approaches. It works if the approach is one of her **likes** and you meet her **needs** (stat minimums).
  - Each girl has a **type** with likes and needs (placeholder types until we define them).
  - A failed flirt reveals one like or need, and gives the **Rejected** buff (+15 max Mana, −1 Charisma, −1 Strength, −1 Intelligence, 10 min). What you've learned is shown next time you flirt with her.
  - One flirt per girl per day. Success gives Affection only.
  - Affection per girl; dating several at once is fine.
- [x] A dialogue test room with Tessa's and Pym's scenes from `Story Knight.txt`, to prove the system (they belong in the City later)
- [x] Test people in the test room: Tessa and Pym (their story scenes), Rosie (a test girl with one-liners) and Old Gerald (one-liners only)
- [x] Automated tests: `scenes/tests/talk_test.tscn` (52 checks). `scenes/tests/talk_shots.tscn` renders the talk window.
- **Test:** talk to Tessa with and without cigarettes; flirt with a test girl until you've learned her likes.

## Phase 6: money and shops ✅ built, waiting for your playtest
- [x] Silver and gold (100 silver = 1 gold); you start with **0 silver** [§5.3]
- [x] Shops: look at the counter and press E (no cashier). Buy only, no selling.
  - MagicBurger: Magic Burgers (10)
  - MysticalEast: Silk Road Smokes (15) and beer (5)
  - Tavern bar: beer (5)
- [x] Tavern room: sleeping costs **10 silver a night**
- [x] Short notices under the crosshair: "Closed", "Not enough silver"
- [x] Automated tests: `scenes/tests/shop_test.tscn` (34 checks); the paid bed in the movement test. `scenes/tests/shop_shots.tscn` renders the shop.
- **Test:** earn test silver through the debug menu, buy everything, and see the right prices.

## Phase 7: combat ✅ built, waiting for your playtest
- [x] **Controls:** left click attacks, hold right click blocks, a key switches fists / sword / Fireball [§8]
- [x] **Fists** (10 damage, 5 Energy): punch anyone. Knocked-out townsfolk ragdoll, get up and run. They never die. No consequences yet; the wanted system comes later. [§7, §8]
- [x] **Sword** (25 damage, 10 Energy): a basic attack and **block** (drains Energy). Heavy attacks come later through a story lesson. [§8]
- [x] Hit reactions and knockback; **ragdolls as a core feature**: a jointed mannequin for now, real skeletons in Phase 8
- [x] Strength scales melee damage; Stamina reduces damage taken
- [x] **Fireball** (35 damage, 20 Mana, flies straight, small blast; Intelligence scales damage), learned in beat 5 (debug unlock for now) [§8]
- [x] Simple enemy AI: chase, attack, sometimes block; group fights with an ally (EnergyKnight)
- [x] **Death:** ragdoll, fade, wake in the **Tavern** bed 1 stage later with full bars; lose up to 20 silver [§8]
- [x] **Sparring with Pym** for real: non-lethal, ends at low HP, his victory and defeat lines
- [x] Debug menu, Combat: Templar fight, One of each Resolve, Show Resolve, Give sword, Learn Fireball, Die
- [x] **Resolve** for townsfolk (Cowardly, Assertive, Defensive, Aggressive), with their own lines. Runners stop about 15 m away, watch you, then walk home [§8]
- [x] Automated tests: `scenes/tests/combat_test.tscn` (72 checks, run in a window). `scenes/tests/combat_shots.tscn` renders combat.
- **Test:** punch townsfolk and watch them ragdoll; fight 4 grey-box Templars alongside EnergyKnight; die and respawn at the Tavern.

## Phase 8: characters and customisation ✅ built, waiting for your playtest
- [x] **Meshy body** (decided 2026-12-11): one male base body (muscular, WoW-chunky, plain shorts), rigged on the Mixamo skeleton (65 bones) by Meshy. Made from a reference picture; sources and task ids in `assets/characters/MESHY_SOURCES.md` [§4, §16]
- [x] **14 animations** from Meshy: idle, walk, run, combat idle, left and right jab, sword slash, block, hit, chat, drink (also smoking), sit, stand up, death
- [x] **Clothing painted on body regions** (chest, forearms, hands, legs, feet), WoW-style. Items get a colour (`wear_color`) and chestpieces can have long sleeves. Starting rags, legs and boots are the first pieces
- [x] **Hair and beards** as Meshy pieces on the head bone, coloured in game: Bald, Short, Long, Mohawk; None, Full, Goatee
- [x] **Character creator** at the start of a new game: hair, hair colour, beard, beard colour, face (3 skin tones for now). Debug menu: "Character creator"
- [x] **Character screen** shows your character turning, with your look and worn gear
- [x] **First-person arms** use your chestpiece colour for sleeves (bare arms without one) and your skin tone
- [x] **NPCs use the same body**: outfits as colours, looks for Tessa, Pym, Rosie, Gerald, Templars and EnergyKnight; townsfolk get random looks [§13]
- [x] **Real ragdolls**: the skeleton follows 11 physics pieces; people get up with the stand-up animation
- [x] Automated tests: `scenes/tests/character_test.tscn` (29 checks). `character_shots` and `creator_shots` render screenshots.
- Later: hard gear pieces on bones (helmets, gauntlets, weapons), more faces.
- **Test:** make a character, see them on the character screen; swap gear and see it change on the body and the arms; spawn varied townsfolk.

## Before Phase 9: first person and the female body ✅ choices approved, waiting for your playtest
- [x] **Real first-person arms** (decided 2026-12-11): your own body (look and clothes) fixed to the camera with everything but the forearms and hands hidden; looking down shows nothing else. The resting guard is the first moment of the right jab
- [x] Punches play the left and right jab clips, the sword plays the slash, blocking holds the block clip, Fireball is a quick right jab. Hits still land after 0.1 s (fists) and 0.16 s (sword)
- [x] Items sit in the real hand: the sword and the Fireball flame in the right fist; drinks, food and smokes in the left hand with the drink clip
- [x] **Female body** from Meshy (85 credits): curvy, plain crop top and shorts, same skeleton. Her own walk, run and flirt clips; every other clip is borrowed from the male body and retargeted. Sources in `assets/characters/MESHY_SOURCES.md`
- [x] 3 hairstyles for women: Bob, Pigtails, Sleek. Warmer skin tones for her pale body
- [x] **Tessa** (sleek black hair) and **Rosie** (blonde pigtails) are women; every second townsperson is a woman ("Townswoman")
- [x] A successful flirt: she plays the heart gesture (Big Heart Gesture) when the conversation closes
- Later: remake the Pigtails and Bob hair pieces (approved, 5 credits each)
- [x] Automated tests: `character_test` now 43 checks (female body, ghost-arm fix, townsfolk mix, first-person guard and jab). `female_shots` and `fp_shots` render screenshots
- **Test:** punch, block, swing the sword, drink a beer and look at your hands; walk up to Tessa and Rosie; spawn townsfolk.

## Phase 9: building Smalltowne ✅ built, waiting for your playtest
Decided 2026-12-11: walk-in interiors for the 5 proposed buildings; grey-box now, Meshy art later; compact (roundabout about 30 m across); the places outside town grey-boxed now.
- [x] **Smalltowne** (`scenes/levels/smalltowne.tscn`, now the main scene), built from [your sketch](reference/smalltowne_sketch.jpg): [§15.1]
  - The **roundabout**, with the **fountain and wizard statue** on the island, pavements and lane markings
  - The **park** (south-west): hedges, a path, benches, trees, a flower bed
  - **MagicBurger** (north) with its **drive-through** lane around the back (window on the west wall) and a terrace with tables and parasols
  - The **Job Center** (north-east) on its own square; **MysticalEast** (west), "24/7"
  - The **Tavern** (east): bar downstairs, stairs up to a landing and Room 1 (the 10-silver bed, where you respawn)
- [x] **Exits:**
  - North-west road → **Globby's workshop** and the **gas station** (canopy, pumps, a shut shop) → "Road closed" (the Road to the City later)
  - North-east → the Job Center square → dirt path → the **horse breeder** (paddock, barn, house) → a fallen log and "Road closed"
  - South forest path → the **starting hill**
  - South-west main road → "Road closed"
- [x] Interiors: MagicBurger, MysticalEast, the Tavern, the Job Center and Globby's workshop. Doors shut while a place is closed (the Job Center on day 1 and outside the day), never with you inside
- [x] People: Tessa (in the Tavern), Pym (outside it), Rosie and Old Gerald (the park), 8 townsfolk (half women), and 2 girls on the street to flirt with: Vex (by MysticalEast) and Daisy (on the MagicBurger terrace)
- [x] **Street lamps** that light up from Evening to Sunrise; nights are deep purple and blue, with fog
- [x] A forest all around (about 900 trees, never on roads or paths), walls at the map edge
- Tessa and Pym are not in Smalltowne: they live in the Knight hall and first appear when you reach the City. Move them there when the City is built (they stay in the test room until then)
- [x] Debug menu (F1): **Places** teleports you to each spot
- [x] Fix: you no longer get stuck on low kerbs (pavement and doorstep edges)
- [x] Automated tests: `scenes/tests/town_test.tscn` (82 checks: places, shops, routes, walking in, stairs, the Job Center door, lamps, trees). `town_shots` renders 18 screenshots.
- **Test:** walk the whole town; every building and exit is where it should be; every shop and NPC works.

## Phase 10: the car ✅ done (playtested and approved 2026-12-11)
Decided 2026-12-11: your car is parked by the Tavern, locked until you have the keys (debug menu until beat 6 in Phase 11); a full tank lasts about 10 minutes; people you hit go flying (townsfolk survive); at full damage the car breaks down and Globby's fixes it. Starter car look: a beat-up boxy 80s sedan (reference picture made; the Meshy model is next).
- [x] Arcade handling (`Car`), using the **same keys as walking**: forward accelerates, back brakes then reverses, left and right steer, Space is the handbrake. E gets in and out [§11]
- [x] A **heavy** starter car (0 to 40 km/h in about 3 s, top speed about 86 km/h), rear-wheel drive, hard to roll, flips back if it ends up on its side
- [x] **Inside view only**: dashboard, steering wheel that turns, speed and fuel gauges (they glow at night), a warning light; look around from the seat (not behind you). Headlights at night
- [x] **Car damage**: crashes dent it (about 40 at 50 km/h into a wall); smoke under 50; at 0 it breaks down. **Globby's** repairs it (full repair 40 silver, daytime) until the City's Car Workshop
- [x] **Fuel** and the **gas station**: refuel only at the pump, with the car parked right beside it (a full tank 30 silver). The shop sells Crisps, Silk Road Smokes and beer (approved 2026-12-11: no fuel in the shop)
- [x] **Stealing** parked cars: 3 in town (Job Center square, the gas station, the horse breeder). Breaking in takes 2 seconds [§7]
- [x] The **MagicBurger drive-through**: stop at the window and press E to order. Arrows show the way round (window on the driver's side)
- [x] Running people over: they go flying; townsfolk get up and run, the car drives on
- [x] Debug menu: Car keys, Car here, Empty tank, Break car, Fix car
- [x] Automated tests: `scenes/tests/car_test.tscn` (45 checks). `car_shots` renders 8 screenshots.
- [x] The Meshy starter car model (`assets/cars/boxy/boxy.glb`); the other cars are the same model tinted. The cabin is built in Godot and shows only from the driver's seat
- **Test:** drive around town, crash, use the drive-through, run low on fuel and refill at the pump, steal a parked car.


## Phase 11: jobs, quests and story beats 1–7 ✅ done (playtested 2026-12-11; the beat 6 Templar bug fixed)
Decided 2026-12-11: I draft the dialogue and you rewrite it later; the tracker is text plus a marker; placeholder models (tinted bodies, box horses), Meshy later; the car by the Tavern is the Templars' car; the Job Center thieves are just a fight; in beat 5 you hold the horses off while the witch chants; Fireball is locked until beat 5; a few hand-made jobs.
- [x] **Quest tracker** (top right): the beat's name, what to do now, and your job. A gold diamond marks where to go, with the distance
- [x] **`StoryDirector`** runs beats 1–7 in Smalltowne from the story flag "beat"; the debug menu (F1) jumps to any beat
- [x] **Jobs** (`JobData`, `data/jobs/`): kill, collect and deliver. 4 jobs from the Job Center clerk, one at a time, handed in for silver: Goblin trouble (30), Mushroom picking (20), two parcels (15, 25)
- [x] **Beat 1:** you wake on the starting hill; EnergyKnight talks to you, gives you an energy drink and races you to town (the Energy tutorial: sprint, then drink)
- [x] **Beat 2:** free roam; the Job Center is closed on day 1. EnergyKnight waits at the Tavern bar; he can skip to the evening for you
- [x] **Beat 3:** he insults Greta the bar wench; 4 Subaru Templars pull up in their car; you and EnergyKnight fight them (beaten, they get up and leave); Greta says yes; your room is paid for the night
- [x] **Beat 4:** "Get a job, bum"; two goblins and an orc in the Job Center queue go for your wallet; the clerk gives you the delivery job and opens the jobs; you need a steed
- [x] **Beat 5:** the witch cursed the horses; she teaches you **Fireball**; you hold the horses off for 45 s while she chants; they all die. "Oops."
- [x] **Beat 6:** 4 Templars at the Tavern; beat them and loot the **car keys** (the car outside is theirs, now yours)
- [x] **Beat 7 (start):** Globby gives you the strange potions; drive out along the north-west road: "To be continued"
- [x] Dialogue drafts in `data/dialogue/` (energy_knight, wench, clerk, witch, breeder, globby): yours to rewrite
- [x] People walk around tables and up kerbs. New people: Greta, the clerk, the horse breeder (replaces the farmer), Globby (a goblin), the witch, goblins, orcs, horses
- [x] Automated tests: `scenes/tests/story_test.tscn` plays beats 1–7 and the jobs (75 checks). `story_shots` renders 8 screenshots
- **Test:** play beats 1–7 in order without the debug menu (a new game: run the game normally).

## Phase 12: saving and menus ✅ done (playtested and approved 2026-12-11)
Decided 2026-12-11: save anywhere except in a fight (or while talking, sleeping, or driving fast); 3 rotating autosaves; the main menu is a still picture; saves show a screenshot plus text.
- [x] **Unlimited save slots** (`SaveSystem`, `user://saves/`): stats, gear, buffs and timers, time of day, flags and the story beat, quests and your job, affection, your position and facing, every car (place, fuel, damage, stolen) and whether you're driving [§20]
- [x] Each save has a small screenshot and a line like "Day 3, Evening · Get a job, bum" with the real date; Delete asks once
- [x] **Autosave** at every new quest step, every new beat, and on entering or leaving a building (at most every 30 s). Waits until a fight or conversation is over. The newest 3 are kept [§20]
- [x] Loading puts you back where you saved; the beat you were in picks up from its flags
- [x] **Main menu** (the game now starts here): Continue (newest save), New game (asks first if you have saves), Load, Options, Quit. Picture: a sunset over Smalltowne with EnergyKnight and the car (Meshy picture, `assets/ui/title_knight.png`)
- [x] **Pause menu** (Esc): Resume, Save, Load, Options, Main menu, Quit (those two ask first). Esc goes back a page
- [x] **Options**: mouse sensitivity, field of view, volume, invert look, head bob, toggle crouch, fullscreen. Saved at once
- [x] **Debug menu (F1)**: Quick save, Quick load, Autosave now (plus everything from earlier phases: buffs, time, money, gear, beats, places)
- [x] Automated tests: `scenes/tests/save_test.tscn` (39 checks, saves into a test folder, never yours). `menu_shots` renders 5 screenshots
- **Test:** save in several slots mid-quest, quit, load each one, and check everything is restored.

## Phase 13: polish and full playtest ✅ done except the m1 tag (2026-12-11)
Decided 2026-12-11: soft glow and ambient shadows; a fainter grid; a bot run first, then your own run (you'd already played the story through); your own polish notes come later.
- [x] A look pass: glow (lamps, signs, the sun), soft shadows in corners (SSAO), a little more colour and contrast, thinner fog at sunrise and evening, a warmer afternoon horizon, brighter lamps, a fainter grid. Normal materials; no PS1 shader [§1]. `look_shots` renders all 7 time stages
- [x] A full playthrough: you played the story through; the bot (`playthrough_bot`, real inputs) reached beat 5 with no script errors before being stopped. Its other findings were its own clumsiness
- [ ] Update `docs/CHANGELOG.md` and tag the commit `m1` (waiting on your OK to commit, and a git name and email)

---

## Milestone 2: decisions so far (design interview, 2026-12-11)
- **Story:** beats 7–13, ending on the class-choice texts. The class paths themselves are M3.
- **The drive:** the roads through the Black Forest, Mountain Start and Mountain Drive, with scenery and a gas station. The turn-offs (Creepy Path, Beach Drive) are blocked for now. The full areas are designed later.
- **The City** (layout in GDD §15.1b): walk-in story buildings and a few shops: the hospital, the Gentleman's Club, the Inn, the Arms Shop and gun range, Wizard HQ, Knight HQ (closed in beat 10), Burgers and a night shop. The rest are closed fronts for now. You can drive anywhere.
- **Systems in M2:** successful dating and dates. Audio, the wanted system and NPC traffic stay later.
- **Dates:**
  - Ask her out and she names a place and time. Show up and a short hand-written scene plays, with choices that raise or lower Affection. Miss it and she's annoyed.
  - Dates go as written: no random mishaps.
  - Rewards:
    - a **Smitten** buff (bigger Mana pool and faster Mana regen, stronger as Affection grows);
    - **Affection milestones** (girlfriend, gifts, unlocks);
    - at high Affection a date can **fade to black** (adults only).
  - One datable girl, fully written: **Rosie** (Smalltowne).
- **Guns (beat 11):** the magic bullets spell; each shot costs Mana. No ammo.
- **The orb (beat 12):** messages only, for the class-choice texts and your date texting you.
- **Dying after beat 8:** you wake up in the City hospital and pay a hospital bill in silver.
- **Beat 9, the night out:** a scripted bender led by EnergyKnight. Drinks at the Gentleman's Club and his Knight's Guild pitch, then a Templar fight in the shady district, then you wake up in the Shady Inn with a hangover. Short fades between the stops.
- **The Gentleman's Club:**
  - Suggestive dancers on a stage and walking around the floor, GTA-style. Adults only, comedic, nothing explicit.
  - You can tip the dancers.
  - A private dance option comes later.
- **Beat 13, the class choice:** three texts arrive on your orb, from the Knight friend, the Wizard and the mysterious witch. Replying to one locks your class, and the others go quiet.
- **Dating Rosie:** dates happen at Smalltowne places only (the Tavern, the MagicBurger terrace, the park bench), so you drive back from the City to see her.

### Milestone 2 phases [Proposed, waiting for your OK]
Each phase is built, then played by you, like Milestone 1.
1. **Phase 14: regions and the drive** ✅ done (playtested and approved 2026-12-11). Loading the next region while you drive, so the world feels like one piece. The roads through the Black Forest, Mountain Start and Mountain Drive, with trees, rocks and a gas station. The turn-offs (Creepy Path, Beach Drive) are blocked for now. Medium scale: about 2–3 minutes per road.
2. **Phase 15: the City, grey-boxed** ✅ done (playtested 2026-12-11; made more compact). The layout from GDD §15.1b. Walk-in: the hospital, the Inn, the Arms Shop and gun range, Burgers, a night shop, Knight HQ, Wizard HQ, the Gentleman's Club and the Shady Inn. Every other building is a closed front. Parking lots, gas stations and City folk.
3. **Phase 16: beats 7–8** ✅ done (playtested 2026-12-11). The potion delivery to the hospital, getting paid, the hospital as your respawn point, and the hospital bill.
4. **Phase 17: beat 9, the night out** ✅ done (playtested 2026-12-11). The Gentleman's Club (dancers on the stage and on the floor, tipping), the scripted bender, the Templar fight in the shady district, and waking up in the Shady Inn with a hangover.
5. **Phase 18: beats 10–11 and guns** (built 2026-12-11, waiting for your playtest). Knight HQ is closed; the wizard sends you to the Arms Shop. Guns: the magic bullets spell, where each shot costs Mana. Shooting at the gun range.
   - **City rework: medieval Bruges** (built 2026-12-12, waiting for your look). Oval wall with gates, moat, canals you can wade in, the market square with the belfry, cobbled curving streets, terraces with stepped gables, a ring street inside the wall, fields and windmills outside. GDD §15.1b+.
6. **Phase 19: beats 12–13 and the orb** (built 2026-12-12, waiting for your playtest). The night at Wizard HQ (the brew, Fireball at a dummy, lighting a smoke with magic, the Orb Room). Your orb, with messages only. The three class texts; replying to one locks your class.
7. **Phase 20: dating Rosie** (built 2026-12-12, waiting for your playtest). Her type (likes and needs), asking her out, dates at Smalltowne places, the Smitten buff, Affection milestones (girlfriend, gifts) and the fade to black.
8. **Phase 21: polish and a full playthrough**, then tag `m2`. Polish built 2026-12-12 (frame rate, the City at night, markers, save/load at every beat); waiting for your playthrough.
   - Decided 2026-12-12: **you** play it through (no bot run). Polish: a **frame rate pass** (the City and the drive), a **look pass on the City** (night lighting, lamps, canals, the Sanctum), the **tracker and markers** (every beat, date and job points somewhere clear), and **save/load everywhere** (every beat, each region). Only `m2` gets a tag. Your note so far: keep flirting after a success (done).

**Still open:** where the King's Keep sits on the world map (not needed for M2).

---

## Milestone 3: the class paths (design interview, 2026-12-12)
- **Scope:** all three class paths, each up to where your notes end (`Developer Text Folder/Story Knight.txt`, `Story Wizard.md`, `Story Witch.txt`). Your playthrough of Milestone 2 and the `m2` tag wait until the systems and quests are done; looks and feel get polished after that.
- **Side places:** only the ones a path's own steps send you to. The "go find this scroll" places (Tower of Bazel, Nedward the Foul, the Thunder Monks, Subadoo, Mermaid Waterfalls) are mentioned in dialogue and come later. **Before building any new place I ask you for reference photos.**
- **Systems:** the car workshop (Globby's) and NPC traffic. The wanted system, the orb's extra features and audio stay later.
- **Renames:** Knight HQ becomes the **Knight Hall** (the class hub for Knights: bar, courtyard, Tessa and Pym). Wizard HQ becomes the **Wizard Guild**.
- **Lessons:** one lesson per mentor per in-game day, any time of day. Free play in between.
- **Wizard Mana:** for a Wizard, a fade to black lowers max Mana by 10 for a day; dates, dancers and flirts give the bigger Mana bonuses.
- **The Knight path past the notes:** I draft placeholder dialogue for every lesson; you rewrite what you like.

### Milestone 3 phases [Proposed]
Each phase starts with its own short design interview.
1. **Phase 22: groundwork** (built 2026-12-12). The renames. Mentor lessons (one a day) and ranks. The class shown everywhere it matters. Class gear slots.
2. **Phase 23: Knight 1** (built 2026-12-12). Joining (EnergyKnight's text), the Knight Hall inside (bar, courtyard), Tessa and Pym move there. EnergyKnight's lessons: blocking, parrying, dodging, heavy blows (they use Energy).
3. **Phase 24: Knight 2** (built 2026-12-12). Bossman Steve (guns; ammo and where to find it), Lance (lancing; courting, the Knight date mechanics), Rollo (the drive: fill up, repair at the shop, back to the Hall).
4. **Phase 25: Knight 3** (built 2026-12-13; the Keep and the camp wait for your photos). Bob's quest to be knighted by the King (the King's Keep, up the north-west road), then the King's quest: the big battle against the Templars. Knight ending.
5. **Phase 26: Wizard** (built 2026-12-13). The five lessons with Archibald: Mana, teleportation (items), divination (stats, bags, thoughts), conjuration (a fire stream at the dummy), transfiguration (apple into a chicken). Becoming a Wizard. The Wizard Mana rule.
6. **Phase 27: Witch 1** (built 2026-12-13; the cottage is a placeholder until your photos). The Creepy Path and the cottage. The three choices, and the fight if you refuse (beating her locks the Witch path). The hospital quest; the midnight ritual, off-screen (only implied, a fade and the aftermath). Waking up female, with the creator's female presets.
7. **Phase 28: Witch 2** (built 2026-12-15; plain shapes). Dancing Hill at midnight: the coven, the dance minigame, the Lord of Darkness's shadow. Esmerelda's Frenzy lesson with the sacrificial blade; the séance; living at the coven.
8. **Phase 29: Witch 3** (built 2026-12-15; plain shapes). The Broodmother's cave and spider summoning. Corruption: the corrupted forms by Resolve (slugs, demons, Leadheads, succubi). Step 10: commune with the Lord at the altar. Witch ending point.
9. **Phase 30: the car workshop and NPC traffic** (built 2026-12-15). Globby's upgrades and customisation; cars driving the roads and City streets.
10. **Phase 31: checks** (2026-12-15: all 21 test sets pass; the `m3` tag waits for your OK). Every path played through by the tests, save/load on every path, then tag `m3`.
- **After your playtest (2026-12-15):** your notes are built, see GDD §23 and the changelog.
- **Loverboy, the Witch Club and the quest icons** (built 2026-12-15): GDD §26 and §27.
- **Signposts and map boards** (built 2026-12-16): GDD §28.


## Not in Milestone 1 (later)
- Your notes (2026-12-12), fixes and ideas for later:
  - (Done 2026-12-17) The base body had shorts and a bra built in; it is a smooth Ken-doll body now (nothing explicit).
  - **Pixel censor icons (your idea, 2026-12-17, not built yet):** funny 2D pixelated icons over the sensitive areas when the player undresses or during a witches' dance. Male: a sword. Female: two cherries above, a tree leaf below. Not part of the model: the plain doll is the normal look.
  - (Fixed 2026-12-15) NPCs in the open world walked one way while their walk animation played another way.
  - Hairstyles and beards still don't fit the heads right.
  - The City is hard to find your way round: (signposts and map boards built 2026-12-16, GDD §28) finish designing it.
  - ✅ The City, laid out again (built 2026-12-17, GDD §38). Still to do there: back gardens, things along the canal, shop fronts.
  - More quests in Smalltowne before you're sent off to the City (you're writing them).
  - Animation reference videos are in "Developer Text Folder/Video Animation References" for when animations are made in Blender.
- **Your side quests (2026-12-15), in `Developer Text Folder/Side Quests`:** after Milestone 3.
  - **Granny Smallville:** built (2026-12-16, GDD §32). In Smalltowne ("Smallville" and "Smalltowne" are the same village). Waldo and Nancy's potion shop, three jobs (the thugs' supplies, the boar man, the delivery to a witch), illegal potions unlocked, Grandma's Knitted Sweater. Not for Witches.
  - **Knights' Guild and Wizard Guild quest boards:** the files are still empty.
  - **Boar Hunt:** built (2026-12-17, GDD §36.3).
  - [x] **Hunters Lodge** (GDD §36.1): built 2026-12-17.
  - [x] **Mana Well** (GDD §36.2), its road and the water elementals: built 2026-12-17.
  - [x] **Boar Hunt** (GDD §36.3): built 2026-12-17, `boar_test`. The hunter's extra lines are drafts for your approval.
  - **Smalltowne, GDD §34:** the square, Back Lane and the ways in are built (2026-12-16). People's days: not yet (your word).
  - [x] **Orc Camps:** built (GDD §33.1).
  - [x] **Goblin Forest:** built (GDD §33); Smalltowne's south-west road is open and goes through it to the Orc Camps.
  - [x] **Mud Swamps:** built (GDD §33.2). Still open: who lives in the witch's hut.
  - **Witch side quests:** not finished yet, so not to be built for now (your note, 2026-12-15).
    - **Loverboy** is finished and built (2026-12-15, GDD §26). The other Witch side quests still wait.
- **The Automans arc** (your text, updated 2026-12-15 with the Witch side): see GDD §24. Needs its own design round and phases.
- **The Witch side of the later arcs** (Witches rise, War with the Dark, the ending; your text, 2026-12-15): see GDD §25.
- Models and textures stay plain until we design them all together (your note, 2026-12-15).
- The girl types and their dates (Witch, Cutie, Daring, Nerd, the Beach girl, the Subarese): see GDD §9 (your note, 2026-12-12)
- Side quests that grow out of jobs, starting with the knights' camp in the goblin zone: see GDD §10. Needs reference photos first (your note, 2026-12-12)
- A 2004-era MMO look for the UI: chunky framed panels, ornate borders and icon-based bars, in our own art (your note, 2026-12-12)
- Jiggle physics for comedic effect (like Conan Exiles), on male and female characters: secondary-motion bones on the skeleton only, no explicit skins (your note, 2026-12-12)
- The Black Forest darker and thicker, when its full area is designed (your note, 2026-12-11)
- The wanted system (Templars respond to crime) [§7]
- Heavy attacks (story lesson), guns, class lessons and class gear [§8, §14]
- Successful dating and dates, girl types defined in full [§9]
- Car customisation and the Car Workshop [§11, §16]
- The orb [§17]
- **XP and levels** (your note, 2026-12-17): a future milestone, not started. First proposal in GDD §35.
- [ ] **The road** (your request, 2026-12-17): speed, three events and the radio are built, GDD §41. Seven events to go, after you've played the first three. The lines wait for your OK (docs/road_lines.md).
- [ ] **Better menus** (your request, 2026-12-17): researched, docs/RESEARCH_UI.md and GDD §42. Waits for your pick.
- [ ] **The world answers you** (your request, 2026-12-17): GDD §43. Step 1, the walls, is built. Next: people notice, things break (with your exploding bushes), fire and water, they remember.
- [x] **Fights** (your request, 2026-12-17): built, GDD §40. Still to do: you play them in the fight room (F1) and say what's too fast, too slow or too hard.
- [x] **Quest log** (your design, 2026-12-17): built, GDD §37. Still to do: you read the step lines (docs/quest_lines.md).
- Audio and music
- NPC traffic
- Corrupted gear and the Witch transformation (the female body exists now)
- EnergyKnight's second energy drink when he leaves for the City
- The Road to the City, the City, and everything after beat 7
- The Knight hall (City): move Tessa and Pym there; they first appear when you reach the City

## My suggestions awaiting your OK [Proposed]
- None right now

---

## Writing dialogue: cheat sheet

Dialogue lives in `.dialogue` files in `data/dialogue/`. Example (Tessa):

```
~ tessa_intro
Tessa: I'm Tessa. You got any cigarettes?
- Yes [if Inventory.has("silk_road_smokes") /]
	$> Inventory.remove("silk_road_smokes", 1)
	$> GameState.set_flag("tessa_got_cigs")
	Tessa: Thanks. I got a feeling we'll get along.
- No
	Tessa: No? What are you some vaping pussy? Grow some balls and start smoking.
=> tessa_menu

~ tessa_menu
- Introduce yourself
	Tessa: That's nice. I hope you can handle yourself out there in the battlefield.
- Flirt
	Tessa: Did you think you could flirt with me? Honestly look at yourself. Hmp.
	if GameState.get_flag("tessa_got_cigs")
		Tessa: Thanks for the cigs, tho. I'll be sure to remember it.
=> END
```

- `~ name` starts a cue (a named section).
- `Name: text` is a spoken line.
- `- text` is a choice the player can pick.
- `[if ... /]` after a choice hides it unless the condition is true.
- `if` / `elif` / `else` branch a block of lines.
- `$> ...` runs game code (give items, set flags, change affection).
- `=> name` jumps to a cue, and `=> END` ends the conversation.
