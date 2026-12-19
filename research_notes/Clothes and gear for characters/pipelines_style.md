# Art pipelines, tools and styles for character clothing and gear (small indie)

Note: these findings come from search-result summaries. I opened few full pages, so check prices and licence wording on the vendor's own page before relying on them.

## Tools: what each does, costs and licences

### Takeaway
For a solo Godot developer, the cheapest workable route is Blender with MPFB2 (CC0 core assets) and Mixamo (free, royalty-free). Character Creator, Marvelous Designer and Meshy cost money and add licence conditions. Meshy's free tier needs attribution, and I found no evidence that it makes rigged, wearable separate clothing.

### Cited Findings
- **MPFB2 / MakeHuman:** the plugin code is GPLv3 and the bundled assets are CC0 — [CG Channel 2025](https://www.cgchannel.com/2025/03/check-out-open-source-blender-character-generation-plugin-mpfb-2). The core assets (proxies, eyes, teeth and so on) are CC0, so you may do what you like with them and anything made from them — [MakeHuman licence](https://static.makehumancommunity.org/about/license.html). Assets from the community repository are CC0 or CC-BY, and CC-BY needs attribution, so check each clothing item — [MakeHuman FAQ](https://static.makehumancommunity.org/oldsite/faq/what_do_i_need_to_do_when_i_use_a_ccby_asset.html). The MakeClothes tool turns your own meshes into clothes for MakeHuman — [MakeClothes intro](https://static.makehumancommunity.org/assets/creatingassets/makeclothes/introduction.html). MPFB is on Blender Extensions — [extensions.blender.org](https://extensions.blender.org/add-ons/mpfb/).
- **Blender weight transfer:** the Data Transfer modifier copies vertex groups (skin weights) from body to clothing — [Blender manual](https://www.blender.org/manual/en/modeling/modifiers/modify/data_transfer.html). Advice from the community: parent the clothes to the armature, add an Armature modifier, and run the transfer in rest pose. Known bug: the transfer of every group fails if the source has an extra vertex group the target lacks — [developer.blender.org T53988](https://developer.blender.org/T53988). Paid add-ons automate this, with Surface, Normal or Proximity sampling (Proximity is suggested for loose garments). These are the vendor's own claims — [Weight Transfer add-on](https://superhivemarket.com/products/weight-transfer-addon/docs).
- **Surface Deform vs Shrinkwrap:** forum users say Surface Deform can't be adjusted and doesn't work with shape keys, and some prefer Shrinkwrap for fitting clothes. This evidence is anecdotal — [Diffeomorphic issue tracker](https://bitbucket.org/Diffeomorphic/import_daz/issues/989/geometry-nodes-clothing-projection-morphs); [Blender Artists](https://blenderartists.org/t/how-to-perfectly-sync-leggings-mesh-with-character-movement/1329466).
- **Marvelous Designer:** perpetual licences are being dropped — [80.lv](https://80.lv/articles/marvelous-designer-will-stop-selling-perpetual-licenses). A new Indie licence (Jan 2026) has its price on request. It needs at least 2 employees, under US$500k yearly revenue and a registered company, and has the same features as Enterprise — [Marvelous Designer news](https://www.marvelousdesigner.com/support/news/view/b9471a7acc77478a863fd114756d5c19); [Digital Production](https://digitalproduction.com/2026/01/12/marvelous-designer-adds-indie-pricing-quietly/). A solo developer with no company likely does not qualify, so they would need the regular subscription.
- **Reallusion Character Creator 5:** the perpetual licence is about £369 / $498 per a review; launch-offer prices were lower — [Creative Bloq](https://www.creativebloq.com/3d/character-creator-5-review-unreal-engine-support-and-auto-rigging-make-it-a-joy-to-use); [Reallusion store](https://www.reallusion.com/plan-and-pricing/individual/perpetual/character-creator-5-3101). The Standard licence allows exporting characters to other software. An Extended Licence applies to "CC Components" content in games — [Reallusion content policy](https://www.reallusion.com/license/content.html). A 2022 thread discusses this for indie games, and the rules may have changed since — [Unreal forum](https://forums.unrealengine.com/t/iclone-character-creator-extended-license-indie/643238).
- **VRoid Studio:** preset meshes, textures and items may be used and sold commercially unless an item's licence has special clauses. Exported models can be edited in other software — [VRoid guidelines](https://vroid.com/en/studio/guidelines). Third-party Booth textures have their own terms (often a separate commercial tier, no redistribution) — [Booth example](https://booth.pm/en/items/8340743). The style is anime, which is a poor fit for an early-2000s fantasy look (my inference).
- **Meshy (AI 3D):** models made on the free plan are CC BY 4.0, so commercial use needs credit to Meshy. Paid plans remove attribution and give full ownership — [Meshy help](https://intercom.help/meshy/en/articles/16102098-can-i-use-meshy-assets-commercially); [Meshy pricing docs](https://docs.meshy.ai/en/webapp/pricing). The free plan doesn't include downloads of Meshy 6/7 models — [Meshy free plan](https://intercom.help/meshy/en/articles/15696428-what-is-included-on-the-free-plan). Rigging is listed at 0 credits — [Meshy pricing docs](https://docs.meshy.ai/pricing).
- **Mixamo:** free with an Adobe ID. Characters and animations are royalty-free for commercial projects, including games, and credit is optional — [Adobe Mixamo FAQ](https://helpx.adobe.com/ca/creative-cloud/faq/mixamo-faq.html). Reselling or redistributing the raw files and ML training are not allowed — [Adobe community FAQ](https://community.adobe.com/t5/mixamo-discussions/mixamo-faq-licensing-royalties-ownership-eula-and-tos/td-p/13234775).
- **Mixamo bone names in Godot:** bones use a `mixamorig:` or `mixamorig_` prefix (for example mixamorig:Hips). Godot's SkeletonProfileHumanoid auto-maps them when retargeting — [Godot docs](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html). The MixaBridge plugin (MIT, Godot 4.4+) maps over 80 Mixamo bones and handles both prefixes — [Godot Asset Library](https://www.godotengine.org/asset-library/asset/5096). T-pose source and target work best — [Godot forum](https://forum.godotengine.org/t/retargeted-animations-look-weird/108751).

### Inferences
- Clothing on the same Mixamo or MPFB skeleton can reuse the body's weights through Data Transfer. That makes Blender alone enough for low-poly gear, and Marvelous Designer or Character Creator would be overkill for a PS1/PS2-style look.
- AI generators make single fused meshes. Treat Meshy output as props and accessories (helmets, shields, weapons) or as a base to remodel, not as clothing that fits and deforms.

### Gaps
- I found no source testing whether Meshy, or other AI tools such as Tripo or Rodin, can make separate, fitted, skinned clothing layers.
- No exact current subscription price for Marvelous Designer and no public Indie price. The Character Creator Extended Licence rules for 2025-26 are not confirmed.

## Stylized low-poly / PS1-PS2 / early-2000s gear

### Takeaway
Retro indie games usually build gear as swappable skinned meshes on one skeleton with small low-res textures. They make variety with palette swaps or grayscale-plus-tint, not unique textures.

### Cited Findings
- PS1 textures max out at 256x256, and 128x128 was most common — [itch.io post](https://itch.io/post/7722439). One retro developer needed several materials per model because of that limit — [IndieDB devlog](https://www.indiedb.com/news/corporate-entity-devlog-1-edit).
- One customisation setup exported each garment as its own skinned mesh and swapped meshes and materials at runtime — [itch.io devlog](https://itch.io/devlog/157008/devlog-character-customization-setup-and-pipeline.amp).
- One developer painted clothes in grayscale and applied colours at customisation — [itch.io devlog](https://itch.io/devlog/625084/dev-log-2-characters-and-player-customization.amp). Another found that skin and clothes on one texture forced a new texture for every colour combination — [itch.io devlog](https://itch.io/devlog/241217/character-customiser.amp).
- Runtime palette swapping: each asset uses one fixed palette and a shader swaps the colours — [itch.io devlog](https://itch.io/devlog/75412/recoloring-assets-at-runtime-in-elf-game.amp). A shader reads the palette index from the red channel and looks it up in a palette texture — [itch.io devlog](https://itch.io/devlog/28336/new-map-new-monster-and-technical-blog-on-using-a-shader-to-render-paletted-images-efficiently-on-unity.amp). One sprite was turned into many cowboy variants by recolouring — [Bad Pixels devlog](https://dadako.itch.io/bad-pixels/devlog/635486/one-sprite-one-hundred-cowboys).

### Inferences
- For Knightcore's "pixelated characters" look: 64-128px textures per garment, nearest filtering, and a grayscale or indexed base with tints in the shader.

### Gaps
- No detailed write-up from a named retro 3D RPG on its gear pipeline.

## Material approaches: atlases, one material per character, tint masks, trim sheets

### Takeaway
Dyeable gear in shipped games uses a grayscale base colour plus a tint mask (RGB channels = dye zones) or gradient maps. Trim sheets let many items share one texture.

### Cited Findings
- **Conan Exiles:** a tint mask marks which region takes which colour, and the base colour is kept grayscale so the game can colourise it. Filling unused channels with white limits bleeding after compression — [Conan Exiles wiki](https://www.conanexiles.com/wp-content/wiki/1954024001.html).
- **ARK Dev Kit (Studio Wildcard):** up to six dyeable zones are defined by mask colours, and only certain zone colours can sit next to each other without a white seam — [ARK devkit colorization](https://devkit.studiowildcard.com/guides/colorization).
- **Warframe:** layered masks beat a flattened colour map. Extend each mask under the edges of the tint it overlaps to avoid halos — [Warframe texturing guide](https://www.warframe.com/en/steamworkshop/texturing-guide).
- **Baldur's Gate 3:** a colour map defines per-area material colours so dyes work — [bg3.wiki](https://bg3.wiki/wiki/Guide:Colour_Map).
- **Gradient map:** a grayscale value samples a colour ramp. One mask gives one extra tint, so more colours need more masks — [itch.io post](https://itch.io/post/18262).
- **Trim sheets:** textures are reused across models and edited in one place — [Outset devlog](https://nrposey14.itch.io/outset/devlog/765911/trim-sheets).

### Inferences
- In Godot, a ShaderMaterial with an albedo, a mask (R/G/B = primary, secondary, metal or trim) and 3 colour uniforms per item gives dyes at almost no art cost. A per-character atlas would cut draw calls but makes item swapping harder, so I suggest one material per garment until performance needs otherwise.

### Gaps
- No Godot-specific benchmark of draw calls for multi-mesh characters vs atlased ones.

## Fast workflows for making many items solo

### Takeaway
Reuse is the main lever: one body and skeleton, garments modelled as offsets of the body mesh, weights copied with Data Transfer, then many variants by recolour, kitbashing and swapping emblems or decals.

### Cited Findings
- Recolour variants from one asset (palette swap, grayscale tint) — see the devlogs above ([Bad Pixels](https://dadako.itch.io/bad-pixels/devlog/635486/one-sprite-one-hundred-cowboys), [Elf game](https://itch.io/devlog/75412/recoloring-assets-at-runtime-in-elf-game.amp)).
- Shared textures through trim sheets — [Outset devlog](https://nrposey14.itch.io/outset/devlog/765911/trim-sheets).
- Weight transfer from the body to each garment in Blender — [Blender manual](https://www.blender.org/manual/en/modeling/modifiers/modify/data_transfer.html).
- CC0 MPFB clothes and proxies as base meshes to start from — [MakeHuman licence](https://static.makehumancommunity.org/about/license.html).

### Inferences
- A suggested pipeline: duplicate body faces in Blender, then Solidify or inflate them to make a garment, decimate to a low-poly count, Data Transfer the weights, paint a grayscale 64-128px texture plus an RGB mask, export glTF, and tint in Godot. Per item this is likely hours, not days.
- Use AI generators only for rigid gear attached to bones (BoneAttachment3D in Godot), not for skinned clothing.

### Gaps
- No sourced timings for how long solo developers spend per item. Procedural generation of clothing meshes was not covered by any source I found.
