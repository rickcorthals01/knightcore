# Knightcore today: how characters and clothes work (read from the project, 2026-12-17)

- Engine: Godot 4.7, GDScript. First-person game; your own body is drawn with only the arms visible (shader flag `arms_only`), so sleeves and gloves show on your arms.
- Bodies: two base bodies (male "humblehero", female), made with Meshy, Mixamo skeleton (bone names `mixamorig_*`). Clips are retargeted between them by bone name. Recently reworked as nude "doll" base bodies so clothes can go on top. Baked to assets/characters/baked/*.res.
- Hair and beards: separate meshes (glb) on the head, tinted with a colour.
- Clothes now: **no clothing meshes.** `CharacterModel.wear()` paints body regions a colour: CHEST (+ FOREARM if `long_sleeves`), HANDS, LEGS, FEET. Each item (ItemData, .tres) has `wear_color` and `long_sleeves`. NPCs get `body_color`, `legs_color`, `feet_color`.
- Item slots: HEAD, HANDS, CHEST, LEGS, BELT, BOOTS, WEAPON (enum ItemData.Slot). Items carry stats (modifiers, multipliers), allowed classes, price. Classes: Knight, Wizard, Witch and others.
- Rigid things already attached by BoneAttachment3D: goggles, wizard hats, a held sword, orc weapons.
- Art style (GDD §30, decided): world smooth; **characters and usable things pixelated** (a pixel-over shader), early-2000s fantasy, low poly with rich textures. Short, plain UI text.
- Ideas saved for later: pixel censor icons for the nude bodies (not to be built yet).
- Tools available: Blender (scripted), Meshy (3D generation, credits), Python and Node scripts, no paid DCC tools known.
- Many NPCs share the same two bodies (townsfolk, Templars, knights, thugs, orcs/goblins use other builds).
- The user prefers: plan into the design document before building; systems before polish.
