# How to make Knightcore play better (research, 2026-12-17)

What the best games and studies say, held against our own numbers, with a ranked list. Everything under "Do" is Claude's pick; overrule anything. Nothing here is built.

## Short version
The game has a lot to do. What it lacks is **feel** (hits, sound, speed), **variety in fights** and **things that happen on their own**. So: no bigger map and no new zones for a while. Make the first ten seconds of every fight, drive and quest better.

## Our own numbers
Measured in the game on 2026-12-17.

| What | Now | Why it matters |
|---|---|---|
| Sound | **0 sound files** | Sound is one of the three things that decide whether hits feel good |
| When you hit someone | They stumble. No pause, no camera kick, no difference between a hit and a miss in your arms | Same |
| How many enemies attack at once | **No limit.** Each swings about every 1.9 s | Granny's 7 thugs, if all reach you: a swing every 0.3 s |
| Warning before a person's swing | **Always 0.4 s**, the same jab | You react in 0.2-0.3 s, so there's little time left to choose what to do |
| Road to the City | 5.5 km, **almost 4 minutes** at the starter car's top speed | There's a place at least every 32 s, so the spacing is fine. But the places stand still: nothing happens on the road itself, apart from traffic and animals |
| Speed in the car | 86 km/h, the view never changes | It looks slower than it is |
| Job Center | 4 jobs, all "beat 3" or "bring this" | The kind The Witcher 3 tried to get rid of |
| Best coat in the shop | 400 silver = 13 goblin jobs | Fine, if the jobs are fun |
| Wanted system | None | Attacking people has no follow-up |

## The list, best first

### 1. Hits you can feel, and sound
**Research.** A study of 281,720 player comments compared the 8 best and 8 worst action games for how hits feel. Three things stood out: **hit stop** (a tiny freeze on contact), **sound that fits the hit**, and **camera control**. Almost all of the best ones have hit stop; the two games without it are both in the bottom group. One top game freezes 7 frames on a light hit and 10 on a heavy one. [1] Obsidian (Avowed) found the same in first person: a swing that connects gets its **own animation**, different from a miss, and the blade bounces off strong armour. They shake the screen's bars instead of the camera, because camera shake was too disorienting. [2] Too much is also bad: another study found that both no effects and extreme effects made games worse. [3]

**Do**
- Freeze 0.05 s on a punch, 0.08 s on a sword hit, 0.12 s on a heavy or a knockout (then tune by playing).
- Your arm or blade stops in the target on a hit and goes through on a miss. A clang and a bounce on a block.
- A very small camera nudge in the direction of the hit, with a setting to turn it off. No shake.
- First sounds: swing, hit, block, parry, knockout, footsteps, engine, spells, coins, menus. Then wind, birds and a City hum.

### 2. Fair and readable group fights
**Research.** In good melee games enemies **don't swing at the same moment**. One analysis puts it at about one attack every 2 to 3 seconds for the whole group, with a few enemies close and the rest waiting further off; they almost never hit you from off screen, and stronger attacks get clearer warnings. [4] Doom uses tokens: an enemy needs a free token to attack, and higher difficulty means more tokens. [5]

**Do**
- At most **2** attackers at a time. The others circle, taunt and swap in.
- Three kinds of attack you can tell apart: quick (0.5 s), heavy (0.9 s, arm far back), special (1.2 s, with a sound).
- Nobody starts a swing from behind you without a shout first.

### 3. Enemies that ask for different moves
**Research.** Every enemy should ask a question: "can you avoid this? can you hit me?" [6] Useful roles: easy ones, ones that invite a certain move, ones that demand it, and tests of skill. [4] Doom makes you go forward instead of back: a stunned enemy is safe to rush and gives health. [7]

**Do**
- Goblin: quick, weak, in groups. Orc: slow heavy swing, **dodge** it. Templar: blocks a lot, **heavy attack** breaks it. Templar captain: combos, **parry** them.
- A finishing blow on a staggered enemy gives back Energy. That rewards being brave and fits EnergyKnight.
- The four Knight lessons each get an enemy that needs them soon after.

### 4. A road where something happens
**Research.** The Witcher 3's world team wanted players to **see something every 40 seconds**. It can be small: animals, a campfire, soldiers passing. [8] GTA makes driving fun with radio and with encounters along the road; GTA VI is said to have over 1,000. [9] A wider view makes speed feel faster; one team doubled the speed and nobody noticed until the camera changed. [10]

**Do**
- Don't add more places: ours already pass the 40-second rule. Add things that happen. Start on Mountain Drive, the emptiest part (30 s or more between stops).
- 10 short hand-written road events, one or none per drive: a goblin toll, a broken-down Templar who insults your car, a hitchhiking wizard, a race, a runaway horse.
- A car radio: EnergyKnight's show, a Templar station, a witch at night. Hand-written, in our own humour.
- The view widens a little with speed, plus wind and engine sound. A setting to turn it off.

### 5. Trouble has a follow-up: the Templars
**Research.** The best wanted systems are **chases, not punishment**: someone has to see you and report it, and the fun is getting away. GTA's old system gets criticised for going straight to deadly force and for being boring to sit out. [11]

**Do**
- Someone has to see it. Three levels: a telling-off, a chase, the whole gang.
- Ways out that use what we already have: break their line of sight, **change clothes**, **repaint the car**, pay them off, or a drink with them if your Charisma is high.
- Caught: a fine and a silly ride out of town. Never lost gear.

### 6. Systems that touch each other
**Research.** Zelda's makers call it multiplicative play: a few simple rules (fire, water, ice, wind, electricity against wood, metal, grass) that work everywhere, so players invent things. [12] Far Cry 2's best stories come from fire, crashes and camps falling into chaos. [13]

**Do.** A small table that works everywhere:

| | Wet | Wood, grass | Drunk people |
|---|---|---|---|
| **Fire** | Steam, no damage | Burns and spreads a bit | A burp of fire |
| **Lightning** | Double damage, jumps on | Sets it on fire | Wakes them up |

Plus: enemies hurt each other, cars knock things over, animals run from fire.

### 7. Every job gets one twist
**Research.** The Witcher 3's team calls "bring me 10 pelts" a shopping list and tried to ban it. Bringing something is fine if it leads to a good talk, a choice or a secret. [14] They threw away over 90% of quest ideas. [15] Other rules of theirs: hold back information so players want it; put small talk during the walk and big news at a standstill; let early choices pay off later. [16]

**Do**
- Every Job Center job and board quest gets one surprise: the goblins want to hire you too; the parcel ticks; the mushrooms answer.
- At least one real choice per side quest, and someone mentions it later.

### 8. Levels that give choices, not just numbers (with XP, GDD §35)
**Research.** Players do best when a game gives them **freedom, skill and other people**. [17] A 2025 study of three large games found people like medium difficulty that matches what they expected, and their own progress. [18]

**Do**
- Every level: one stat point. Every third level: pick one of two new tricks for your class.
- A thin XP bar that's always nearly somewhere: small wins every few minutes.

### 9. A day that ends well
**Research.** Stardew Valley works because you can't do everything in one day and tomorrow is already waiting. [19] Players leave a game happy when they reach an ending point and stop by their own choice. [20]

**Do.** In bed, a small page: silver earned, quests done, who likes you more, and **tomorrow**: lesson, date, new board quests. Then sleep or stop. It saves by itself.

### 10. Girls who notice you
**Research.** Games where you pay in gifts and compliments feel like a vending machine. Better: each person has her own mix of tastes, and **how you dress, fight and behave counts**, not only what you say. [21]

**Do.** She says something about your outfit, your car, a fight she saw, or that you're drunk. Her type decides if she likes it. It's all hand-written, and our outfits and buffs already exist.

### 11. Teach by doing
**Research.** Over 45,000 players: tutorials only helped in the most complex game (29% more play time), and tips shown **at the moment you need them** worked better. [22] The maker of Plants vs. Zombies: at most 8 words on screen, let them do it once, and only tell players who are doing it wrong. [23]

**Do.** Our short texts are already right. Add tips that only show when you struggle: "Hold right click to block", after three hits without blocking.

### 12. Watch people play
**Research.** 3 to 5 players find most big problems. Sit next to them and say nothing. [24] Most players never finish big games: about 1 in 4 saw the end of Elden Ring and Baldur's Gate 3 on Steam. [25] So the first hour matters most.

**Do.** Ask 3 friends to play the first hour. Claude can make the game keep a list on your own computer of where they died, got lost or stopped.

## What not to do
- **No bigger map.** CD Projekt sized its world by the number of quests, not the other way round. [26]
- **No pile of map icons.** Let people see things. Zelda's hills hide and then show places, so you choose. [27]
- **No hunger bars or other chores.** You decided that already, and it's right.
- **Don't explain the jokes.** The maker of Saints Row 3 says: settle the tone first, cut harder. [28] A joke is best when the player makes it happen and the game keeps a straight face. [29]

## The order I'd build it
1. **Fights:** hits and first sounds, two attackers at a time, then enemy roles (1, 2, 3).
2. **Road:** speed, events, radio (4).
3. **XP and levels** together with the end-of-day page (8, 9).
4. **Templars** (5), then fire and lightning (6).
5. **Job twists, girls who notice, tips** (7, 10, 11) whenever we touch those parts.
6. A first play session with friends after step 1 (12).

## How sure is this?
- **Studies:** 17, 18 and 22 measured real players. 1 is a good study but only counted Chinese comments and mostly fighting games.
- **Developers about their own games:** 2, 4, 5, 8, 14, 15, 16, 23, 26, 27, 28. Experience, not proof.
- **Opinion pieces:** 7, 11, 19, 21, 29.
- **Only read in search summaries, not in full:** 3, 8, 9, 10, 11, 12, 13, 15, 17, 18, 19, 20, 24, 25.
- The exact seconds, the numbers of attackers and the table in 6 are my own picks. They need playing to get right.

## Sources
1. [What Features Influence Impact Feel?](https://ar5iv.labs.arxiv.org/html/2208.06155) (Lin and others, 2022)
2. [What Obsidian learned making Avowed](https://gamedeveloper.com/art/what-obsidian-entertainment-learned-making-avowed-a-first-person-fantasy-game)
3. Kao 2020, quoted in [this paper on juiciness](https://arxiv.org/pdf/2011.09201)
4. [Enemy design and AI for melee combat](https://gamedeveloper.com/design/enemy-design-and-enemy-ai-for-melee-combat-systems)
5. [The AI of Doom (2016)](https://www.gamedeveloper.com/design/cyber-demons-the-ai-of-doom-2016-)
6. [Enemy attacks and telegraphing](https://gamedeveloper.com/design/enemy-attacks-and-telegraphing)
7. [How Doom encourages aggression](https://gamedeveloper.com/design/how-doom-encourages-aggression)
8. [The Witcher 3's 40-second rule](https://www.tweaktown.com/news/59420/witcher-3s-40-second-rule-kept-players-engaged/index.html)
9. [Rockstar on GTA VI's encounters](https://www.destructoid.com/gta-6-setting-npc-design-rockstar-interview/), [GTA's radio](https://gameinformer.com/opinion/2022/05/30/the-most-immersive-part-of-gta-vs-open-world-is-its-radio)
10. [How to make a racing game feel fast](https://www.itechguides.com/how-to-make-a-racing-game-feel-fast-and-responsive/), [All-Star Fruit Racing](https://pcgamesn.com/all-star-fruit-racing/all-star-fruit-racing-unreal-engine-4)
11. [GTA's wanted level as a chase](https://www.prismnews.com/hobbies/gta/how-gtas-wanted-level-turns-every-crime-into-a-chase), [criticism of it](https://www.gtabase.com/articles/gta-6/gta-6-needs-to-reinvent-the-series-outdated-wanted-system)
12. [Zelda's chemistry engine](https://www.tomsguide.com/us/zelda-breath-wild-design,news-24586.html)
13. [Far Cry 2, the anecdote factory](https://frvr.com/blog/far-cry-2-mastered-ubisofts-goal-of-an-open-world-anecdote-factory-says-designer-as-everything-was-dialled-towards-chaos/)
14. [War on fetch quests](https://mcvuk.com/the-witcher-3-quest-designers-talk-balancing-story-with-gameplay-and-declaring-war-on-fetch-quests/)
15. [Over 90% of pitches rejected](https://pcgamer.com/games/rpg/how-are-cd-projekts-side-quests-so-good-cyberpunk-quest-designer-says-they-reject-over-90-of-their-pitches)
16. [10 takeaways from CD Projekt's quest design](https://www.gamedeveloper.com/marketing/10-key-takeaways-from-the-quest-design-of-cyberpunk-2077-and-the-witcher-3)
17. [The motivational pull of video games](https://link.springer.com/content/pdf/10.1007%2Fs11031-006-9051-8.pdf) (Ryan, Rigby, Przybylski, 2006)
18. [Leveling up fun](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC12488971/) (Brändle and others, 2025)
19. [Why Stardew Valley is hard to stop](https://medium.com/super-jump/what-makes-a-game-about-mundane-chores-hopelessly-addictive-ab136266ebcf), [its map design](https://www.pcgamesn.com/stardew-valley/map-design)
20. [How players end a play session](https://arxiv.org/html/2406.00189v1) (2024)
21. [Old-school romance mechanics](https://www.gamedeveloper.com/marketing/old-school-romance-mechanics-sell-players-characters-and-game-developers-short), [Romance in system-driven games](https://gamedeveloper.com/design/thoughts-on-romance-in-system-driven-games)
22. [The impact of tutorials](https://grail.cs.washington.edu/projects/game-abtesting/chi2012/) (Andersen and others, 2012)
23. [10 tutorial tips from George Fan](https://gamedeveloper.com/design/gdc-2012-10-tutorial-tips-from-i-plants-vs-zombies-i-creator-george-fan)
24. [How many players to playtest with](https://gamedeveloper.com/design/how-many-players-should-you-playtest-with-), [testing without a team](https://gtstu.com/playtest-indie-game-solo-developer/)
25. [Hogwarts Legacy and others](https://www.denofgeek.com/?p=824046), [Baldur's Gate 3](https://mein-mmo.de/en/baldurs-gate-3-nur-23-prozent-beendet,1529540/)
26. [How The Witcher 3's world was sized](https://kotaku.com/how-the-witcher-3s-developers-ensured-their-open-world-1734855380)
27. [Nintendo's talks on Breath of the Wild, translated](https://gist.github.com/idbrii/e39fe96279aa1670319bfa521d907399)
28. [What makes a Saints Row game](https://gamedeveloper.com/design/gdc-2012-what-makes-a-i-saints-row-i-game-anyway-)
29. [Funny games: comedy through gameplay](https://www.gamedeveloper.com/design/funny-games-comedy-and-horror-through-gameplay)
30. [Human reaction times](https://ki.infil.net/reaction.html) (the 0.2-0.3 s above)
