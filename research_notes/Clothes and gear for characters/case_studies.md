# Case studies: clothing, armour and gear on customizable characters

Note: primary-source developer docs were scarce; most sources are modding wikis and forums. Budget was ~12 tool calls, so several games (Elden Ring, Bannerlord, Fortnite, RuneScape, EverQuest, DAoC, Fable, Mirror's Edge, Valheim vanilla) are in Gaps.

## Skyrim / Fallout (Bethesda): slot-replaced body parts, weight morphs, first-person meshes

### Takeaway
Armour is a whole mesh that replaces the body section for its biped slot (body, hands, feet, head...). Each armour needs a thin (_0) and heavy (_1) version for the weight slider, plus separate first-person data; slot info must agree in three places or the piece is invisible.

### Cited Findings
- Biped slot must be set in three places (Armor form, ArmorAddon form, and the nif's dismemberment/partition data), otherwise items do not display — [Nexus forum](https://forums.nexusmods.com/topic/2190014-changing-biped-objects-of-armor); [UESP CK wiki: bodyparts numbers](https://ck.uesp.net/wiki/Skyrim_bodyparts_number)
- ArmorAddon records hold the per-race models, including separate male/female and first-person models — [Fallout CK wiki: ArmorAddon](https://falloutck.uesp.net/wiki/ArmorAddon)
- Weight slider blends between _0.nif (thin) and _1.nif (heavy) meshes; when the two do not align vertex-for-vertex, the result snaps instead of blending — [Nexus forum: mesh body types](https://forums.nexusmods.com/topic/559722-mesh-body-types); [Nexus forum: weight slider support](https://forums.nexusmods.com/topic/6131168-le-adding-weight-slider-support-for-armor-vanilla-bodies)
- By default only meshes in Body, Hands, Forearms, Ring and Shield slots show in first person; other slots need enabling per race — [Nexus forum: invisible 1st person](https://forums.nexusmods.com/topic/1020486-invisible-meshtexture-in-1st-person-view)
- Refits that skip first-person meshes produce invisible arms in first person — [Nexus forum: vanishing 1st person after refit](https://forums.nexusmods.com/topic/9980103-vanishing-1st-person-after-armor-refit); [Nexus forum: invisible arms](https://forums.nexusmods.com/topic/8586388-trying-to-fix-invisible-arms-in-first-person-for-immersive-armor-spellbinder)

### Inferences
- "Gear replaces the body part under it" avoids skin poking through clothes (the part is not drawn) and is cheap for a solo dev: author per slot, one skeleton.
- First-person view only needs the arms/hands slots; a first-person game can author gear arms as the main asset and the full body second.
- Body-shape morphs multiply asset work (every item x every shape); skip or limit to one blendshape that every item also carries.

### Gaps
- No official Bethesda postmortem on the system found.

## World of Warcraft: geosets, texture compositing, attachments

### Takeaway
One character model per race/gender contains every hair style and armour variant as toggleable submeshes (geosets); most armour is texture painted into fixed body-texture regions and composited at runtime; shoulders/helmets/weapons are separate attached models.

### Cited Findings
- Character skin is assembled from several source textures and mesh parts rather than a baked texture per variation; geosets have a type (gloves 04, boots 05, robe 13, cape 15, torso 22...) and variant, toggled on/off — [wowdev wiki: Character Customization](https://wowdev.wiki/Character_Customization)
- Helmets: item geometry is made per race/gender and the item's texture applied; each geoset has its own UV so textures are not interchangeable — [WoW modding forum archive](https://elijahketchersid.com/forums/thread-85447.html)
- Helmet hair-hiding is driven by a data table (HelmetGeosetVisData) referenced from ItemDisplayInfo — [forum archive](https://elijahketchersid.com/forums/thread-93701.html); table page [wowdev](https://wowdev.wiki/DB/HelmetGeosetVisData) (not read)
- Component textures are merged onto a fixed-size final texture, so higher-res component textures gain nothing (unverified forum recollection); baked NPC textures 256x256 vs player 512x512 — [forum archive](https://elijahketchersid.com/forums/thread-89576.html)

### Inferences
- Texture compositing on one body mesh is very cheap per item (a painted texture region, no new mesh) and fits a low-poly / pixelated art style well.
- Per-item "hide hair/ears" flags are a simple, data-driven fix for helmet clipping.

### Gaps
- Exact texture region layout (arm upper/lower, torso, legs, feet) not confirmed from a reliable source.

## The Sims 4: body morphs and recolours

### Takeaway
Clothing is fitted to one base body and deformed by the same body sliders via a second UV set; recolours are swatches.

### Cited Findings
- Each clothing item carries two UV maps; the second drives body morphs, and bad UVs cause wrong regions to deform — [sims4studio](https://sims4studio.com/thread/10806/)
- Sliders built with DeformerMaps/BGEO (TS4 MorphMaker) — [ModTheSims](https://modthesims.info/d/613061)
- Players report clothing morphs poorly to the opposite body frame — [EA forums](https://forums.ea.com/discussions/the-sims-4-feedback-en/clothes--frame-update/13853513)

### Inferences
- Shape-morphing clothing is a heavy, AAA-level system; not suited to a solo dev.

### Gaps
- No official EA technical source.

## Neverwinter Nights (early 2000s): part-based armour + tintable textures

### Takeaway
Player models are made from many swappable parts; armour textures are PLT "packed layer textures" where each pixel belongs to a colour layer (skin, hair, metal1/2, cloth1/2, leather1/2, tattoo1/2) tinted from palettes.

### Cited Findings
- PLT supports multiple layers for tintable armour/body parts of multipart player models; layers mark which colour option affects which pixel — [nwn.wiki](https://nwn.wiki/x/3I_iAw)
- 10 palettes: skin, hair, two each of tattoo, cloth, leather, metal — [nwn.wiki](https://nwn.wiki/x/vQ3f)
- Armour is a multi-part, phenotype-based model system — [nwn.wiki](https://nwn.wiki/x/iYW3)

### Inferences
- A mask texture with a few colour channels (cloth/leather/metal) gives dye/recolour cheaply for a solo dev; maps well to a Godot shader.

### Gaps
- Exact NWN body part list not retrieved.

## Baldur's Gate 3: dye colour maps

### Cited Findings
- 15 dye channels for armour/clothing in 5 groups of Primary/Secondary/Tertiary — [Nexus dye test mod](https://www.nexusmods.com/baldursgate3/mods/4772)
- A colour map texture (MSKColor/MSKcloth) defines material colours by area and is needed for dyes — [bg3.wiki Colour Map](https://bg3.wiki/wiki/Guide:Colour_Map)
- In practice only Primary/Secondary channels are widely used — [Nexus Polychrome Jewels](https://www.nexusmods.com/baldursgate3/mods/23949)

### Inferences
- Same idea as NWN PLT at modern scale; a solo dev needs only 2-3 channels.

## Morrowind: body parts and first-person

### Cited Findings
- Vanilla Morrowind considers only arms and hands in first person — [Nexus mod page](https://www.nexusmods.com/morrowind/mods/54409)
- Armour parts map to body-part slots (e.g. upper arm) and must match the body replacer's slot names — [Nexus posts](https://www.nexusmods.com/morrowind/mods/44155?tab=posts)
- Races had separate 1st-person hand meshes (some wrong, needing a fix) — [Nexus](https://www.nexusmods.com/morrowind/mods/55119)

### Inferences
- Morrowind/Skyrim pattern: first person = arm/hand meshes from the equipped gear. Directly reusable for Knightcore.

## Kingdom Come: Deliverance: layered clothing

### Cited Findings
- 16 item slots with layering (e.g. legs: trousers, chainmail, armour, boots; head: coif, chainmail, helmet, necklace); other sources count 14 or 20 — [Wikipedia](https://en.wikipedia.org/wiki/Kingdom_Come:_Deliverance); [DSOGaming](https://www.dsogaming.com/news/kingdom-come-deliverance-armor-rpg-systems-explained/); [Fextralife](https://kingdomcomedeliverance.wiki.fextralife.com/Clothing)
- GDC talk "Adaptive Clothing System" (Tomas Barak, Warhorse): procedurally adapts multiple clothing layers so they do not intersect, results comparable to handmade — [GDC Vault](https://gdcvault.com/play/1022822/Adaptive-Clothing-System-in-Kingdom)

### Inferences
- True layering needs an anti-clipping system; a small team should fake layers (outer layer hides/replaces inner) instead.

## Valheim (community view)

### Cited Findings
- A mod splits the player model into pieces so armour can hide body parts to prevent clipping — [Nexus](https://www.nexusmods.com/valheim/mods/1215)
- Body changes break fit of existing armour — [Nexus](https://www.nexusmods.com/valheim/mods/984)

### Inferences
- Lesson repeated across games: split the base body into hideable sections from day one; changing the body later breaks all gear.

## Overall lessons for a solo first-person dev (inferences)
- One shared skeleton; base body split into sections (head, torso, upper/lower arms, hands, legs, feet); each gear item lists which sections it hides (Skyrim/Valheim/WoW).
- First-person: show only arms/hands sections and the gear covering them (Skyrim/Morrowind).
- Recolours via a mask texture with 2-3 channels (NWN/BG3) rather than new textures.
- Avoid body-shape sliders and true multi-layer clothing (Sims, KCD) - large asset multiplier.
- Hair/ear hiding per helmet as a data flag (WoW).

## Gaps (not researched for lack of budget)
- Elden Ring/Dark Souls, Mount & Blade Bannerlord, Fortnite modular parts, RuneScape, EverQuest, Dark Age of Camelot, Fable, Mirror's Edge first-person body, transmog systems details.
