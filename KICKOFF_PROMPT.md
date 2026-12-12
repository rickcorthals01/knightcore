# Knightcore: Kickoff Prompt

> Paste everything below the line into a new Claude Code session opened in this folder.

---

You're the lead programmer and co-designer on **Knightcore**, an original, goofy **first-person** open-world RPG / life sim. Think "isekai fantasy kingdom meets a GTA-style sandbox": you drive a beat-up car between towns, hold down a job, eat fast food, smoke, drink, go clubbing, date, and then pick a path. You can become a **Knight**, a **Wizard**, or betray the kingdom as a **Witch** who summons the Lord of Darkness. The humour is crude, absurd and self-aware.

## 1. Read these first (they're the source of truth)

All of these are in `Developer Text Folder/`. Read every one before you write any code:

- `Story Knightcore.txt`: main story beats 1–13, up to the class split
- `Story Knight.txt`: the Knight guild, its characters and the first lessons (has branching dialogue examples)
- `Story Wizard.md`: the Wizard guild and the 5 lessons. **Use this over `Story Wizard.txt`, which is an older draft.** Use "Divination", not "Clearvision".
- `Story Witch.txt`: the Witch coven path
- `Map.txt`: regions, roads, gas stations, and which unlock each class gets in each region
- `Artstylre.txt`: the art direction

If a doc contradicts itself or leaves a gap, write it down in `docs/OPEN_QUESTIONS.md` and ask me. Don't invent major lore without asking.

## 2. Tech stack

- **Engine:** Godot 4 (latest stable 4.x), **GDScript**, with static typing wherever you can.
- **Version control:** run `git init` with a Godot `.gitignore`. Commit after each working step, with clear messages.
- **Data-driven content:** keep dialogue, quests, items, shops, spells and NPC stats in data files (`.tres` resources or JSON under `data/`), not hard-coded. I'll be writing a lot of dialogue myself, so the format has to be easy for a human to edit. Suggest a dialogue format, or a plugin such as Dialogue Manager, and agree it with me before you build on it.
- **Architecture:** a small set of autoload singletons, each with one job:
  - `GameState`: flags, chosen class, story progress
  - `Clock`: day/night cycle, days passing, opening hours
  - `PlayerStats`: health, energy, mana, money, needs (hunger, buzz/drunk, nicotine), and a separate gas level for the car
  - `Inventory`: cigarettes, beer, energy drinks, food, keys, quest items, weapons
  - `Relationships`: an affection level per datable NPC, plus flags
  - `QuestManager`: quest states, objectives and rewards
  - `DialogueRunner`: plays branching dialogue; conditions and effects read and write the systems above
  - `SaveSystem`: save and load all of the above
  - `EventBus`: signals between systems, so that systems don't reference each other directly
- **World structure:** follow the design in `Map.txt`. Each region is its own scene (Smalltowne, Road to the City, The City, Outskirts, Road East, Subaruville, and so on). Gas stations and long roads act as the seams where the next region loads in the background. Use threaded resource loading so there are no hard loading screens on the road. Keep regions small enough that floating-point precision is never a problem.
- **Project layout:** `scenes/`, `scripts/`, `data/`, `assets/` (models, textures, audio), `ui/`, `docs/`.

## 3. Art direction (from `Artstylre.txt`)

The look is low-poly and PS2-era, with a 2004-WoW fantasy feel: chunky silhouettes, saturated colours, a cosy-but-silly vibe.

- Low-res textures with nearest-neighbour filtering. Optionally add a PS1/PS2-style shader (slight vertex jitter, an affine-texture option, colour dithering) behind a toggle.
- Render at a lower internal resolution and upscale it, with distance fog to hide draw distance.
- The mouse cursor is a **little knight's gauntlet**.
- For now, use grey-box and placeholder primitives (or free CC0 low-poly packs, which you should list in `docs/CREDITS.md`). Don't let missing art block the gameplay work.

## 4. Core gameplay pillars

1. **Driving the car.** Arcade-feel handling (`VehicleBody3D`), getting in and out, a fuel gauge, running out of gas, and filling up at gas stations. Gas stations also sell cigs and booze. The car is a parody of a Subaru. Keep its name in one constant so it's easy to rename before any release (the real brand is trademarked).
2. **Life sim needs and vices.** Eat (MagicBurger), buy at MysticalEast (cigs, beer, energy drinks), sleep at the inn or tavern. Smoking, drinking and energy drinks give buffs and debuffs. Being drunk adds a swirly, wobbly camera; energy drinks give the Knight-style power boost. Days pass, and shops and clubs have opening hours.
3. **Combat.** First-person melee and blocking (the Knight's first lesson), plus guns and spells later. It needs to be simple, punchy and funny, with ragdolls welcome. Sparring with NPCs (Pym) uses the same system.
4. **Dating.** Affection levels, gifts (Tessa wants cigarettes), flirt, talk and date activities, and dialogue that changes with affection, class and flags. Every datable character is clearly an adult.
5. **Nightlife.** The tavern, the nightclub with a dance minigame, the gentleman's club, gambling at The Greedy Goblin. Venues are only open at night.
6. **Jobs and money.** The Job Center, then package-delivery missions in the car. Money pays for food, gas, clothes, weapons and the barber (character customisation).
7. **Three class paths after the split** (story beat 13), each with its own guild, mentors, daily lessons, abilities, regional unlocks and ending:
   - **Knight:** the Knight's Guild (EnergyKnight, Bossman Steve, Bob, Lance, Rollo, trainees Tessa and Pym). Blocking, energy, guns, lancing, the katana questline, the harpoon.
   - **Wizard:** the Wizard's Guild and Sanctum. Mana mechanics, the orb (a phone/menu: calls, jobs, map, hiring), and four schools of magic: Teleportation, Divination, Conjuration, Transfiguration. Further spells are learned from scrolls at the Tower of Bazel, the Thunder Monks, and so on.
   - **Witch:** the coven, the transformation ritual, dark quests, Curse of Oil, blood magic, and summoning the Lord of Darkness. The ending is a betrayal.
8. **Systemic goofiness.** NPCs who react, fights that break out, Subaru Templars who roll up in their car. Emergent chaos is a feature.

**Content handling:** aim for a Mature, suggestive tone. Nudity and sexual content are implied or played for jokes and fade to black rather than shown explicitly. Put mature content behind a single `ContentSettings` flag so the rating can be tuned later. The Witch ritual involving the infant happens entirely **off-screen**: implied through dialogue, a fade to black and an aftermath scene. It is never depicted.

**Inspiration note:** the feature mix is inspired by goofy life-sim sandboxes, but everything (names, characters, map, art, writing) must be original to Knightcore. Don't copy any existing game's assets or content.

## 5. Milestone 1: the Smalltowne vertical slice

Build **only this** first, and make it fun before you widen the scope. It covers story beats 1–6 of `Story Knightcore.txt`:

- [ ] Player controller: walk, run, jump, interact, first-person camera with visible arms, gauntlet cursor in menus
- [ ] Smalltowne grey-box: MagicBurger, MysticalEast, the tavern, the Job Center, the horse breeder, and Globby's workshop at the edge of town
- [ ] Day/night cycle with opening hours, and sleeping to skip to morning
- [ ] Money, inventory, buying food, cigs, beer and energy, and the effects of using them (including the drunk camera)
- [ ] Dialogue system with branches, conditions and effects. Prove it works with the **Tessa** and **Pym** conversations from `Story Knight.txt`, word for word, including the cigarette check.
- [ ] Basic melee combat plus blocking; sparring with Pym; the 4v2 fight against the Subaru Templars outside the tavern
- [ ] Simple quest tracker: "Get a job, bum" → the Job Center (the goblin wallet thieves) → the horse breeder (the frenzied horses, learning Fireball) → loot the car keys from the Templars → unlock the car
- [ ] Drivable car with a fuel gauge, plus one gas station
- [ ] Save and load
- [ ] Debug menu: give money and items, set the time, set story flags, teleport

**Done means:** I can play from waking up in Isekailand to driving the car out of Smalltowne in a single run, with no hard bugs, and saving and loading works at any point.

## 6. Later roadmap (don't build these yet; just don't paint yourself into a corner)

- **M2:** Road to the City (forest, mountainside, gas station, off-road secrets), the City, the hospital delivery and respawn point, the night venues, the class split (beats 7–13)
- **M3:** Knight path
- **M4:** Wizard path, including the orb UI
- **M5:** Witch path
- **M6:** Outskirts, Road East and Subaruville, Mermaid Waterfalls, the Werewolf questline, the Druid Rave
- **M7:** art pass, audio, polish, all three endings

## 7. How I want you to work

- **Start by writing `docs/GDD.md`.** It's a short game design doc that pulls my story files into systems, a list of characters, regions, items and quests. Then write `docs/PLAN.md`, which breaks Milestone 1 into small tasks. Show me both before you write gameplay code.
- Work in small, testable steps, and keep the project runnable after every one. Tell me exactly what to press in the Godot editor to test each step.
- When something needs manual editor work (importing assets, setting up input maps), give me click-by-click steps, or do it in text (`project.godot` / `.tscn`) when that's safe.
- Prefer simple, readable code over clever code. Add brief comments where the design intent isn't obvious.
- Before any big architectural decision, or anything that's hard to undo, give me 2–3 options and a recommendation.
- Keep a running `docs/CHANGELOG.md`.

Start now: read the story files, then show me the GDD and the Milestone 1 plan.
