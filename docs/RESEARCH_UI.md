# How to make Knightcore's menus and screen better (research, 2026-12-17)

What guidelines, studies and good games say, held against our own screens. Everything under "Do" is Claude's pick; overrule anything. Nothing here is built.

![Now and an idea](ui_idea.png)

## Short version
The screen while you play is good: quiet, with little on it. **The menus are the weak spot:** all text in hard letters, no pictures, no sound, and a lot of black. The three things that help most: **readable letters for everything except titles**, **pictures of your items**, and **one shared look with a frame**.

## Our own screens
Checked in the game and the code on 2026-12-17.

| What | Now | Why it matters |
|---|---|---|
| Letters | **Olde English everywhere**, also in long sentences and numbers | The shapes slow you down, even when they're big enough |
| Text size | At least 25 px at 1080p | Fine for a PC, where the guideline says 18. Just under the 26 for a TV |
| Text settings | None: no bigger text, no plain letters | The guideline asks for both |
| Pictures of items | **None.** Buffs and quick slots are coloured squares with letters: "Brg", "NRG", "Hang" | You have to read and guess |
| Comparing gear | Only in the text when you hover | You do the sums yourself |
| Sound in menus | None | Clicks feel dead |
| Controller | You can play with one, but **menu buttons can't be chosen with it** | You get stuck at the first menu |
| Changing keys | Not possible | Asked for in most games |
| Menus | Character, quests, spells and orb each have their own key and are **not linked** | You have to remember C, L, B and Tab |
| Things in the way | The quest text at the top right shows behind the quest log; the talk window covers the end of your Health bar | Looks messy |
| Character screen | The bottom half is empty black | Room for a real bag |

**Already good, keep it:** no numbers on the bars, buffs only when you have them, short words, answers you can pick with 1 to 4, and pictures with your saves.

## What the research says

### 1. Readable letters
- Microsoft's guideline for games: text at least **18 px on PC and 26 px on a TV** at 1080p, and players should be able to make it **twice as big**. If you use stylised letters, also offer a plain set. [1]
- People read very differently per font: in one large study, each person read about **35% faster** in their best font than in their slowest. [2] I found no study about Olde English itself, so that part is my judgement.
- Even Persona 5, famous for its menus, was at first **"impossible to read"** according to its director. They kept adjusting until it was. [3]

### 2. What belongs on the screen
- A study of 30 Game of the Year nominees (2014 to 2025) says they show **less all the time, and more only when it matters**. 59 people liked those screens better in short clips. But how *clear* they found it depended mostly on what they were used to. [4]
- In a test with 20 shooter players, they did better with **health on the screen**; for bullets, a number in the world worked best. [5] So: our bars stay.

### 3. Menus that belong in the world
- Firewatch gives you a **paper map** in your hands that fills in as you go. It's harder to use than a normal map, but it fits the game. [6]
- Our orb already is such a thing. It could look like one: messages inside a glass ball, instead of a black window.

### 4. Bags and shops
- Advice from designers: **4 to 6 tabs at most**, and let the game show the **difference** with what you wear, in colour. [7]
- The Witcher 3 had complaints about its bag. A patch added **sorting and a separate tab for books**, after players asked. [8]

### 5. Movement and sound
- Small things like a button: about **0.1 s**. A window that opens: **0.2 to 0.3 s**, and closing faster than opening. From 0.5 s it feels slow. [9]
- Give people a way to turn movement down. [9]

### 6. Talking
- The BBC's rule, often used for games: at most **38 characters per line and two lines**. A box behind the text helps. [10] Our talk window fits many more per line. Our lines are short, so narrower is easy.

## The list, best first

### 1. Readable letters
**Do:** Olde English stays for the logo, titles, names of places and buttons with one word. Everything else gets a readable old-book letter. In Options: **Text size** (100, 125, 150%) and **Plain letters**.
**Needs from you:** picking a font. I'd show three in the game first. They must be free to use in a game you sell.

### 2. One look: a frame, leather and gold
**Do:** a worn gold frame, dark leather and stone slots instead of flat black, like early-2000s fantasy games. Made once in one place, so every menu changes with it. Smooth, like the rest of the world.
**Extra:** a small difference per shop: MagicBurger and MysticalEast keep their own colours.

### 3. Pictures of items
**Do:** a picture for every item, buff and spell, made from our own 3D models where we have them. Use them in the bag, shops, quick slots and buffs. Pixelated, like the items themselves.

### 4. A real bag
**Do:** slots round your character and a grid beside it. Point at something and you see the difference in green and red. Click to wear it. Sorting by new, kind or price.

### 5. All menus together
**Do:** tabs along the top: Character, Quests, Spells, Orb. The old keys still work and open the right tab. Q and E go to the next one. The screen behind it hides the quest text and bars, and the talk window moves clear of your Health.

### 6. Sound and movement
**Do:** a soft page or leather sound when a menu opens, a click, coins when you buy. Windows open in 0.2 s and close in 0.1 s. No ElevenLabs credits needed: I make simple ones with a script, and you listen first.

### 7. Controller and keys
**Do:** choose everything in a menu with a controller, show the right button pictures, and change your keys in Options.

### 8. The orb as a real ball
**Do:** messages appear in the glass, with a small face of who wrote it.

## What I'd leave alone
- **The quiet screen while playing.** No minimap and no numbers.
- **Short words.** No sentences or jokes in menus.
- **Menus like Persona 5's,** with everything moving. They cost a whole team a lot of time, and they don't fit early-2000s fantasy.

## If you only do one thing
Number 1, the letters. It's the smallest job, and you notice it in every menu, every conversation and every quest.

## How sure am I
- **Checked on our own game:** the whole first table.
- **Read and checked:** 1, 2, 5, 7, 9 and 10. Number 7 is advice from a company that sells game tools, without figures.
- **Only seen as a summary or quote:** 3, 4 and 8. Those pages didn't open fully for me.
- **One person's view:** 6 is a fan's analysis, not the makers themselves.
- **My judgement:** that Olde English reads slower, the look in number 2, and the order of the list.

## Sources
1. [Xbox Accessibility Guideline 101: text](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101)
2. [Nielsen Norman Group: best font for online reading](https://nngroup.com/articles/best-font-for-online-reading)
3. [GamesRadar: Persona 5's menus "impossible to read at first"](https://www.gamesradar.com/games/jrpg/persona-director-and-jrpg-veteran-says-the-amazing-menus-in-metaphor-refantazio-were-really-annoying-to-make-just-as-persona-5s-were-impossible-to-read-at-first)
4. [Toward Minimalist HUDs? (University of Bonn, 2026)](https://bonndoc.ulb.uni-bonn.de/xmlui/handle/20.500.11811/14207)
5. [York University: screen or world for game information](https://www.yorku.ca/mack/ec2018.html)
6. [Game Developer: how Firewatch's UI helps you feel there](https://www.gamedeveloper.com/design/how-firewatch-s-ui-enhances-player-immersion)
7. [StraySpark: inventories players enjoy](https://www.strayspark.studio/blog/inventory-crafting-system-players-enjoy)
8. [Windows Central: The Witcher 3's inventory patch](https://www.windowscentral.com/huge-upcoming-witcher-3-patch-improves-inventory-management-horse-behavior)
9. [Nielsen Norman Group: how long an animation should take](https://www.nngroup.com/articles/animation-duration)
10. [CMF Trends: subtitles in games](https://cmf-fmc.ca/now-next/articles/subtitles-in-video-games-the-best-practices/)
