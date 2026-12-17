# The world answers you (research, 2026-12-17)

Your question: Gabe Newell's idea that the world should react to what you do. You punch a wall, you hear that wall, and you see a mark on it.

## 1. What Valve said

While making Half-Life, Valve needed to agree on what "fun" is. Newell didn't accept "realistic" as the answer. Their working definition: **how much the game notices and answers what you choose and do.**

- **Newell on walls:** "If I shoot the wall, the wall should change, you know?" [1] In shooters before it, the wall ignored you. He calls that a "narcissistic injury" [4]: your pride gets hurt because the world acts as if you aren't there.
- **Newell on enemies:** kill a group of marines, and the others have to run from you [4].
- **Newell on the crowbar:** with the first version, the team just ran around smacking walls, and that alone felt great [5]. Their simplest weapon was fun before there was anything to fight.

Ken Birdwell, who worked on the game, wrote down the three ideas behind it in 1999 [2]:

| Idea | What it means | Their examples |
|---|---|---|
| **The world notices you** | "The game world must acknowledge players every time they perform an action." | Bullet marks on walls. Something you push moves. Something that looks breakable breaks. People at least look at you |
| **Enough happens** | Count the things that happen to you and that you do, per minute and per room | More to do in the same room, not a bigger room. One history of the game gives their rule of thumb as never 5 seconds without something [1] |
| **It's your own fault** | When you fail, you should blame yourself and not the game | Show the danger first, and always leave a way out |

The line to remember: **"If the world ignores the player, the player won't care about the world."** [2]

## 2. What others add

- **Half-Life 2** gives every surface a type, such as metal or wood. The type decides which mark a bullet leaves and which sounds you hear [6]. You set up a material once, and it works everywhere.
- **Zelda: Breath of the Wild** does the same with a few rules: fire, water, ice, wind and electricity change things, and they change each other [7]. Few rules, endless little surprises.
- **People and enemies** [3], from a programmer who makes them for a living:
  - Answer the big things you do, every time.
  - People need 0.2 to 0.4 seconds to react. Give everyone a slightly different delay.
  - Repeating the same line breaks the spell quickly, so wait before someone says it again.
  - Don't overdo it. The reaction has to fit what you did.

## 3. What our world ignores now

I checked the code:

| You do this | What happens now |
|---|---|
| Punch or slash a wall, tree, door or rock | **Nothing.** Your hand goes through the air |
| Shoot a wall | A flash. No sound, no mark |
| Fireball against a wall | A flash, a bang and a push. No burn mark |
| Hit a barrel, crate, bottle or fence | **Nothing** |
| Give someone the finger (G) | **Nobody cares** |
| Honk at people | Only the road events answer |
| Walk past someone, or bump into them | They don't look up |
| Draw a sword in the middle of town | Nobody cares |
| Knock someone out in front of others | The others carry on |
| Hit a car | It's damaged, but you don't see or hear it |

**What already answers you:** people you hit, parries, footsteps that sound different per floor, the radio, and the road events that remember you.

The footsteps help a lot: the game can already tell wood, stone, earth and grass apart under your feet. Walls can use the same idea.

## 4. The rule I'd use from now on

> **Everything you can do gets an answer you can see and one you can hear, straight away.**

And three limits:
1. **Small action, small answer.** A punch is a thud and a scuff. A fireball is a black burn mark.
2. **Never in the way.** A reaction doesn't stop you, break a quest or cost you anything you couldn't see coming.
3. **Not the same twice in a row.** A few sounds and marks for each, and people wait before repeating themselves.

The plan is in the GDD, §43.

## Sources

Read in full or in part:
1. Jimmy Maher, [Half-Life](https://www.filfre.net/2024/12/half-life/), The Digital Antiquarian, 2024
2. Ken Birdwell, [The Cabal: Valve's Design Process for Creating Half-Life](https://www.gamedeveloper.com/design/the-cabal-valve-s-design-process-for-creating-i-half-life-i-), 1999
3. Sergio Ocio Barriales, [On the Importance of Reactions in Game AI](https://gamedeveloper.com/design/you-had-me-at-aaaahhh-on-the-importance-of-reactions-in-game-ai), 2020

Couldn't be opened; I only saw them summed up in search results, so the wording may be slightly off:

4. [Niche Gamer on Newell in the Half-Life documentary](https://nichegamer.com/gabe-newell-realism-isnt-fun-i-play-games-to-have-fun), 2023
5. [PC Gamer on the crowbar](https://www.pcgamer.com/gabe-newell-on-making-half-lifes-crowbar-fun-we-were-just-running-around-like-idiots-smacking-the-wall/), 2023
6. Valve Developer Community, [surface properties](https://developer.valvesoftware.com/wiki/Material_surface_properties) and [material types](https://developer.valvesoftware.com/wiki/Material_Types)
7. [GamesBeat on Breath of the Wild's "chemistry"](https://gamesbeat.com/the-legend-of-zelda-breath-of-the-wild-makes-chemistry-just-as-important-as-physics/), 2017
