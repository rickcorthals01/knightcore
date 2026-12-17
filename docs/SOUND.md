# Knightcore: sound direction

> 2026-12-17. The first sound effects are made and picked by you (`assets/audio/`), and the first music track: Smalltowne (also on the car radio). Ask before spending ElevenLabs credits. **Yours:** a good mix of dark fantasy and whimsy, dungeon synth for the music, and ElevenLabs to make the sounds. Everything else is Claude's pick; overrule anything.

## 1. The direction

**A dark fairy tale: crooked, spooky and playful.** Like a music box in a haunted forest.

Both moods are always there, but one leads:

| | Leads | The other one peeks through |
|---|---|---|
| **Towns, shops, people, menus** | Whimsy | A minor key, a far bell, something slightly off |
| **Wild places, night, the Coven** | Dark | A music box, a crooked little tune, odd creatures |
| **Fights** | Dark and heavy | The enemies' voices are funny, the hits are not |
| **Big story moments** | Dark | None: this is where it gets serious |
| **Modern things** (Subaru, MagicBurger, energy drinks) | Whimsy | Played with old instruments |

## 2. Five rules

1. **Real materials.** Iron, wood, leather, bone, wet earth. The whimsy comes from odd instruments and creatures, not cartoon noises: no boings or slide whistles.
2. **Playful tunes, dark room.** Bouncy melodies in a minor key, with wind and space around them.
3. **Magic is strange and a bit naughty.** A whisper, a giggle or crooked bells first, then real power.
4. **A little worn.** Slightly rough, like an early-2000s game, to fit the pixelated characters.
5. **Fights come first.** A hit, a block and a warning are always heard over music and wind.

## 3. Music: dungeon synth (your decision, 2026-12-17)

Like a 90s fantasy tape recorded on one cheap keyboard in a castle cellar: simple, slow melodies, fake strings, flutes, harpsichord, choir and bells, with tape hiss and lots of echo. It's dark and a bit silly at the same time, so it suits the mix.

**Whimsy:** plinky harpsichord and flute, music box, clumsy little tunes.
**Dark:** low organ, synth choir, long drones, slow timpani, bells.

The places below are Claude's picks.

| Place | Music | Around you |
|---|---|---|
| **Smalltowne** | A cosy, clumsy flute and harpsichord tune. Night: the same tune, slow, on a music box | Birds, a hammer, chickens |
| **The road** | A slow travelling theme, fake strings | Wind, the engine |
| **Black Forest** | Long drones, now and then a lonely flute | Creaking trunks, far wolves |
| **Creepy Path, graveyard** | Organ and synth choir, a crooked waltz near the cottage | Whispers, one bell |
| **The City** | A pompous keyboard fanfare, slightly out of tune | Bells, crowds, carts |
| **Goblin Forest** | Sneaky plucked notes, fast and crooked | Bone rattles, giggling |
| **Orc Camps** | Timpani and cheap synth brass | War drums |
| **Mud Swamps** | One low drone and a few wet notes | Frogs, bubbles |
| **Coven, Dancing Hill** | A playful waltz with synth choir | A slow drum, fire |
| **Druid Rave** | Dungeon synth with a heavy beat under it | Throat singing |
| **The Club** | The same, slower and darker; muffled from outside | People |
| **MagicBurger** | A cheerful jingle on the same cheap keyboard | |
| **Fights** | Fast harpsichord over timpani; bosses get organ and choir | |

## 4. Sounds

| Group | How it sounds |
|---|---|
| **Sword** | Heavy blade through the air; a hit is a dull thud, not a clean "shing"; a block is a rough iron clang |
| **Fists** | Cloth and a low thump |
| **Fireball** | A quick crackling giggle of sparks, then a deep roar |
| **Other spells** | Crooked bells and whispers; witch spells lower, with a cackle in them |
| **Enemies** | Goblins snicker and squeal, orcs grumble and huff, Templars sound pompous and hollow inside their helmets |
| **Items** | Drinking, smoking and eating: close and a bit too loud. Gulps, a burp, a cough |
| **Car** | A tired engine that coughs and rattles, and a sad horn |
| **Menus** | Parchment, wooden clicks, a small plucked note |

**Voices:** grunts, shouts, breathing and laughs only. No spoken lines: the design doc rules out voice acting (§22). ElevenLabs could do it later if you change your mind.

## 4b. Voices (your decision, 2026-12-17: this method for all characters)
The lines stay hand-written. The voices are made beforehand and the game only plays files.

1. **Profile:** who they are, age, how deep and rough, how they talk, what they never sound like. In `PROFILES` in `tools/make_voices.py`.
2. **Three choices:** `design` makes three voices that say five of their real lines, with acting notes like `[deadpan]`. About 450 credits.
3. **You pick.** Not right? Change the profile and make three more.
4. **Save it** (`save`), so they always sound the same. Who has which voice: `tools/voices.json`.
5. **The lines:** one scene at a time, with acting notes. You listen, and only bad lines are made again. About 1 credit a letter.

Only made-up voices, never copies of real people.

| Who | Voice |
|---|---|
| EnergyKnight | `energyknight_4`: rugged, cocky, takes nothing seriously. (1-3 were too nerdy: no "bright" or "nasal") |
| Bossman Steve | `energyknight_6` |
| Bob | `energyknight_5`, the deepest |

**Voice ideas (not made yet):**
- Crazy Man
- Crazy Wizard

## 4c. Still to improve
- **Glass breaking:** good enough for now, not exactly what you want yet. Short, not bubbly, not sharp.
- **Hits on cloth, leather and plate:** all sound like the plain hits now. Made by script they sounded like wood, so these need real recordings (ElevenLabs credits, only when you say so).

## 5. Order

1. **Test set, both moods:** sword swing, hit, block, parry, Fireball, goblin warning, and the backgrounds of Smalltowne and the Black Forest. You judge the feel before more gets made.
2. **The other fight sounds** (design doc §40.3). ElevenLabs replaces the plan there to make them with a script.
3. **Places:** footsteps and a background for each place.
4. **Music**, starting with Smalltowne, the Black Forest and fights.
5. **The rest:** items, car, menus, animals.

Each common sound gets 3 to 5 versions, so it doesn't repeat.

## 6. How it works

- A small tool on your PC sends a description to ElevenLabs and saves the result in `assets/audio/`. The game only plays the files.
- Every description is kept in one list, so a sound can be made again or changed.
- Separate volumes for music, sounds and places, next to the one that exists.

## 7. Cost and rights (read 2026-12-17; check before you sell)

- **Sound effects:** may be used in a game you sell if your plan has the commercial licence. Starter lists it; Free doesn't. You can't sell the sounds on their own.
- **Music:** may be used on the normal plans only if the game counts as an "Indie Game": under $500,000 net revenue over its lifetime, and you under $1,000,000 a year from all games. Those plans are for individuals, not companies. Free can't download music.
- **Price per month:** Free $0 (10,000 credits), Starter $6 (30,000), Creator $22 (121,000). Music costs about 900 credits a minute.
- Sources: [music terms](https://elevenlabs.io/music-terms), [sound effects terms](https://elevenlabs.io/sound-effects-terms), [pricing](https://elevenlabs.io/pricing).
