# Technical approaches for wearable clothing and armour on customizable 3D characters

## 1. Modular body parts vs layered clothing on one shared skeleton

### Takeaway
Both share one skeleton. "Modular parts" swaps whole body segments (torso, arms, legs) that already include clothing, so nothing sits under anything. "Layered" puts garment meshes over a full body. Low-poly indie kits such as Synty favour modular swaps because they are cheap and avoid clipping.

### Cited Findings
- Unreal defines a modular character as one built at runtime from several Skeletal Mesh assets that Blueprint logic can swap. It offers three methods: Leader Pose Component, Copy Pose from Mesh and Skeletal Mesh Merge — [Epic docs](https://dev.epicgames.com/documentation/en-us/unreal-engine/working-with-modular-characters-in-unreal-engine)
- With Leader Pose, the child meshes have to match the leader's bone structure exactly. Extra or missing joints render in the reference pose — [Epic docs](https://dev.epicgames.com/documentation/en-us/unreal-engine/working-with-modular-characters-in-unreal-engine)
- Synty's POLYGON Modular Fantasy Hero pack has about 720 modular pieces and male and female versions of each body part (some parts are unisex). Capes are rigged, a custom shader handles recolouring, and there are 120 premade characters and a random-generator demo. One reviewer says the pack has no streamlined way to assemble prefabs — [Unity Asset Store](https://assetstore.unity.com/packages/3d/characters/humanoids/143468)
- Godot 4: a clothing mesh has to be imported already bound to a skeleton. Reparenting a separately exported GLB under a Skeleton3D in the editor had no effect. The `skin` property (Skin resource) is underdocumented. Suggested workarounds are to export every piece skinned to the same rig and show or hide child meshes, or to use bone attachments for rigid items — [Godot forum](https://forum.godotengine.org/t/parent-meshinstance-to-skeleton/107687); [Godot forum](https://forum.godotengine.org/t/gdscript-how-to-assign-a-skeleton3d-to-a-meshinstance3d/119829)
- The default of MeshInstance3D's `skeleton` property changed in Godot 4.6. A compatibility setting restores the old default — [Godot docs](https://docs.godotengine.org/en/latest/classes/class_meshinstance3d.html)

### Inferences
- For a small stylized game, a practical approach is one Blender rig with every garment exported skinned to it, either in one .blend that becomes one GLB or in several GLBs with an identical armature. Godot can then toggle visibility or swap the mesh while the Skeleton3D stays the same.
- Rigid gear (helmets, pauldrons, shields, weapons) can use BoneAttachment3D and needs no skinning.

### Gaps
- I found no authoritative Godot doc page on runtime clothing swaps. It is worth a quick prototype test.

## 2. Skinning clothes to the body (weight transfer)

### Takeaway
Copy the body's skin weights onto each garment, then fix loose items by hand. Epic's Robust Skin Weights Transfer (2023) gives better results on loose garments and has a community Blender add-on.

### Cited Findings
- "Robust Skin Weights Transfer via Weight Inpainting" (Abdrashitov et al., Epic Games, SIGGRAPH Asia 2023). It copies weights only where the body-to-garment match is reliable and inpaints the rest. It targets loose, non-skin-tight garments where existing tools need manual painting. Sample Python code (libigl) is available, and a community Blender add-on and a Maya plugin exist — [Project page](https://www.dgp.toronto.edu/~rinat/projects/RobustSkinWeightsTransfer); [Code](https://github.com/rin-23/RobustSkinWeightsTransferCode)
- One practitioner reduced clipping by blending data-transfer weights (for tight areas) with automatic weights (for loose areas) — [Blender Artists](https://blenderartists.org/t/trying-to-get-changeable-clothes-to-work/1171090)
- A Blender Studio production sculpted the main garments, then rigged the rest or drove it with Surface Deform modifiers that follow the main garments — [Blender Studio](https://studio.blender.org/training/realistic-human-research/chapter/clothing-shapes-rotation)
- Surface Deform lets one mesh surface drive another's deformation, for example a proxy driving a detailed mesh. The target must not have edges shared by more than two faces, concave faces or overlapping vertices — [Blender manual](https://docs.blender.org/manual/en/latest/modeling/modifiers/deform/surface_deform.html)

### Inferences
- Use Data Transfer (vertex groups, nearest face interpolated) for tight items. Use Robust Weight Transfer or hand-cleaned weights for skirts, tabards and cloaks.

### Gaps
- I did not verify how current or reliable the community Blender add-on is.

## 3. Hiding the body under clothes

### Takeaway
There are three standard options: delete the covered body faces (fixed outfits only), split the body into segments and hide them per slot, or use an opacity mask or shader discard on the body material that is swapped per outfit.

### Cited Findings
- For fixed outfits, delete the hidden body faces. Otherwise you get clipping and a double shadow — [Unreal forum](https://forums.unrealengine.com/t/do-video-games-hide-the-player-model-underneath-the-clothing/33335/8)
- Deleting faces does not work if a character changes outfits. Use masks instead — [Diffeomorphic DAZ wiki](https://bitbucket.org/Diffeomorphic/import_daz/wiki/Setup/Visibility/Create%20Masks)
- MetaHuman-style approach: the body is split into parts, or masked by an opacity texture that changes with the clothing worn — [Unreal forum](https://forums.unrealengine.com/t/metahumans-body-mesh-depeding-on-clothes/1661087)
- Commercial tools exist that remove skeletal-mesh triangles covered by clothing (Dynamic Mesh Occluder) — [Fab](https://www.fab.com/listings/74734a8d-f8d3-4474-810b-f4577cdb769b)
- Roblox automatically hides covered body geometry. Developers asked for "contextual clipping" metadata so some parts stay visible — [Roblox DevForum](https://devforum.roblox.com/t/layered-clothing-should-support-contextual-clipping-before-it-launches/1290065)
- With see-through clothing, hiding the body can leave visible holes — [VRChat feedback](https://feedback.vrchat.com/avatar-30/p/enable-advanced-shader-based-anti-clipping-and-corrective-deformation-for-avatar)

### Inferences
- Low-poly Godot recommendation: split the body into segments as separate surfaces or meshes (head, torso, upper arms, forearms, hands, hips, thighs, shins, feet). Each item lists the segments it hides. This is cheaper and simpler than masks, and pixel-art textures make a mask-based approach less necessary.
- In Godot, a shader-discard version would use a per-vertex segment ID (vertex colour or UV2) plus a uniform bitmask.

### Gaps
- I found no Godot-specific write-up of body masking.

## 4. Clipping prevention

### Takeaway
Fix the layer order, give each layer a slight offset outward, delete what is hidden, and limit the number of layers. Advanced games deform the inner layers based on the outer layer (Roblox uses cages, Cyberpunk uses scored squish morphs).

### Cited Findings
- Cyberpunk 2077 "Garment Support": each garment gets a score (from its name prefix, s0 to t2, plus a size tag from PlayerBodyPart -2000 to XLarge +2000). Higher-scored items squish lower ones through baked morphs, for example jeans tucking into boots. Painted vertex-colour attributes control squish strength (`_GarmentSupportWeight`) and a cap (`_GarmentSupportCap`). Prefix-0 items count as body and are not deformed — [redmodding wiki](https://wiki.redmodding.org/cyberpunk-2077-modding/~/changes/1285/for-mod-creators/3d-modelling/garment-support-how-does-it-work)
- Roblox layered clothing: each item has an inner cage (fits the body or the layer below) and an outer cage (the surface the next layer wraps over). Mesh between the two cages is deformed. Mesh outside the outer cage is not deformed (for example hoods). Identical cages are read as zero volume, and an outer cage inside the inner cage fails validation — [Roblox docs](https://create.roblox.com/docs/art/accessories/caging-best-practices)
- Pose-driven corrective shape keys on garments (ClipGuard), fit-at-rest push-out tools (ClipFix) and real-time overlap fixes (ShellFit) are sold as Blender add-ons — [Superhive ClipGuard](https://superhivemarket.com/products/clipguard/docs); [ClipFix](https://superhivemarket.com/products/clipfix/docs); [80.lv](https://80.lv/articles/fix-body-clothing-clipping-in-blender-with-this-tool/)

### Inferences
- For a solo dev, use fixed tiers (body, then underlayer, then armour, then cloak) and model each tier a set distance outward. Hide the body under items, and hide or replace inner items under outer ones, for example a "chest armour" item that hides the shirt's torso mesh. That avoids any runtime deformation system.

### Gaps
- I found no sourced numeric offset guidelines. Studios choose these per project.

## 5. Body shape variation and clothes following it

### Takeaway
Use shape keys (blend shapes) on the body, with matching shape keys on every garment driven by the same value. This is reliable but multiplies the art work, so limit the number of shapes.

### Cited Findings
- All objects need the same shape keys, driven by the same value. Don't cut the body along regions that morph, because body blends caused seams where an outfit was split — [Unreal forum](https://forums.unrealengine.com/t/character-creation-body-customization-shape-keys-and-clothes-adjustment-how-to-best-practices/155194)
- Even identical blend shapes on body and clothing can still clip (Reallusion report) — [Reallusion tracker](https://reallusion.com/FeedBackTracker/Issue/Scalp-clips-through-Body-mesh-when-assigning-blend-shapes)
- One developer says avoiding clipping on every body shape is "pretty challenging" when body shapes vary widely — [itch.io](https://itch.io/post/13180876)
- Surface Deform does not carry shape keys well. Suggested routes are morph-transfer add-ons or Geometry Nodes — [Diffeomorphic issue](https://bitbucket.org/Diffeomorphic/import_daz/issues/989/geometry-nodes-clothing-projection-morphs)
- Skeletal Mesh Merge in Unreal does not support morph targets — [Epic docs](https://dev.epicgames.com/documentation/en-us/unreal-engine/working-with-modular-characters-in-unreal-engine)

### Inferences
- Workflow: model the body shape key, then on each garment use Surface Deform bound to the base body, apply it as a shape key, and name it the same. Godot imports blend shapes from glTF, and code sets the same weight on every mesh.
- Making male and female separate bodies (as Synty does), rather than a single shape key, is simpler for stylized games.

### Gaps
- I found no sourced data on how many shape keys indie games typically ship with.

## 6. Slot and layering systems

### Takeaway
Games use named slots, each with a "hides" list of body segments and of other slots or sub-meshes. Priority scores (as in Cyberpunk) decide stacking.

### Cited Findings
- The Cyberpunk score system (above) is in effect a slot-priority order — [redmodding wiki](https://wiki.redmodding.org/cyberpunk-2077-modding/~/changes/1285/for-mod-creators/3d-modelling/garment-support-how-does-it-work)
- Roblox layers are ordered, and each wraps the outer cage of the layer below — [Roblox docs](https://create.roblox.com/docs/art/accessories/caging-best-practices)

### Inferences
- Suggested slots: head, face, chest/underlayer, chest armour, hands, legs, feet, belt, back/cloak, plus weapons and shields on bone attachments. Rules: boots hide the shins and the bottom of the trousers (or use a "tucked" trouser variant), gloves hide the hands and forearm cuffs, a helmet hides the hair (or swaps it for a short "helmet hair" variant), and a cloak goes over everything.

### Gaps
- I found no sourced postmortem that lists a specific RPG's hide rules (for example Skyrim's biped slots). This could be researched further.

## 7. Performance

### Takeaway
Each separate mesh or surface is a draw call. Merging into one skinned mesh that uses a shared atlas texture is cheapest, but takes more setup and loses morphs. For a handful of on-screen low-poly characters this barely matters.

### Cited Findings
- Leader Pose: low game-thread cost, high render-thread cost. Copy Pose: highest cost on both threads. Merge: high setup cost but the lowest render-thread cost, with physics support and no morph targets. Example: a three-part character times 50 characters is 150 draw calls, or 50 when merged. Merging expects content built for it, with a shared material and texture atlas — [Epic docs](https://dev.epicgames.com/documentation/en-us/unreal-engine/working-with-modular-characters-in-unreal-engine)
- After skeletal mesh merge, cloth simulation stopped working (anecdotal) — [Unreal forum](https://forums.unrealengine.com/t/when-using-skeletal-mesh-merge-cloth-simulation-stops-working/453593)
- Synty-style packs use one shared texture or palette plus a recolour shader across all parts — [Unity Asset Store](https://assetstore.unity.com/packages/3d/characters/humanoids/143468)

### Inferences
- For a pixel-textured low-poly game: put all gear on one shared palette or atlas texture with one material, so the per-piece cost is just a mesh. Consider merging only if crowds are large. Use simplified LODs or impostors for distant NPCs.

### Gaps
- I found no Godot benchmark for skinned-mesh counts. There is no built-in Godot skinned-mesh merge, so it would need custom ArrayMesh code (not verified).
