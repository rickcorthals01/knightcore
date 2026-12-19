# Wearable clothing and gear in Godot 4 (4.3-4.7)

## Attaching clothing meshes to an existing Skeleton3D (skeleton path, Skin, glTF, bone names, BoneAttachment3D)

### Takeaway
Clothes that bend must be skinned to the same armature in Blender and exported as children of it. In Godot, each MeshInstance3D then points its `skeleton` NodePath at the body's Skeleton3D and keeps its own `Skin`. Rigid gear (helmets, swords, shoulder pads) goes under a BoneAttachment3D.

### Cited Findings
- MeshInstance3D has `skeleton` ("NodePath to the Skeleton3D associated with the instance"; its default value changed in 4.6) and `skin` ("The Skin to be used by this instance") — [Godot docs: MeshInstance3D](https://docs.godotengine.org/en/stable/classes/class_meshinstance3d.html)
- A Skin holds bind-pose matrices plus bone names (or indices if bones are unnamed). `add_named_bind(name, pose)`, `set_bind_name` and `set_bind_pose` exist. The bind pose is the offset from vertex space to bone space — [Godot docs: Skin](https://docs.godotengine.org/en/latest/classes/class_skin.html)
- Godot 4.4.1 user: separately exported clothing GLBs did not deform when parented to a skeleton. Cause: Blender drops vertex groups if the mesh is not parented to the armature at export. Fix: export each piece as a child of the armature. A reply says assets must be imported already bound to a skeleton, and only then can they move to a similar skeleton. The poster also noted the Skin property is poorly documented — [Godot Forum: Parent MeshInstance to skeleton](https://forum.godotengine.org/t/parent-meshinstance-to-skeleton/107687)
- All swappable parts must share the same skeleton. Premade assets from different sources generally won't work — [Godot Forum: Swapping a skeleton's 3D models](https://forum.godotengine.org/t/swapping-a-skeletons-3d-models-while-having-them-look-normal/140811)
- Common pattern: model each clothing piece as its own object weighted to the rig, then show/hide it in Godot or copy it into the character node by code — [Godot Forums: rigged characters and interchangeable clothing](https://godotforums.org/d/28258-3d-rigged-animated-characters-and-interchangeable-clothing)
- Community Godot 4 + Blender clothing tutorial: "retro" armour is parented rigidly to bones, while "modern" clothes use automatic weights plus weight-painting fixes. Body and pieces export together as one .glb. A Data Transfer modifier copies body normals and weights onto split-off pieces to avoid seams. Equipping instantiates a PackedScene per item under a loader node and frees it on unequip — [Godot Forum: 3D RPG clothing and inventory system](https://forum.godotengine.org/t/3d-rpg-clothing-and-inventory-system-using-godot-4-and-blender/114842)
- BoneAttachment3D: `bone_name`/`bone_idx` choose the bone. With `override_pose` false (default) it copies the bone's transform on every skeleton update. `use_external_skeleton` + `external_skeleton` let it follow a skeleton that is not its parent. The docs warn that override_pose can act oddly alongside SkeletonModifier3D — [Godot docs: BoneAttachment3D](https://docs.godotengine.org/en/stable/classes/class_boneattachment3d.html)
- Loading clothes as separate scenes only when selected costs less than keeping all clothes in the character scene and hiding them — [Godot Forum: Configura plugin release](https://forum.godotengine.org/t/plugin-release-configura-a-character-creator-creation-tool/141683)

### Inferences
- Recommended runtime flow: instance the clothing .glb scene, find its MeshInstance3D, reparent it under (or near) the body's Skeleton3D, and set `mesh_instance.skeleton = mesh_instance.get_path_to(body_skeleton)`. Keep its imported `skin`. Because glTF-imported skins bind by bone name, this works if bone names match, even when the clothing rig is a separate export. Free the clothing file's own Skeleton3D afterwards.
- Keep one "master" Blender file with the armature, and export every garment from it with the same armature to avoid differences in rest pose and bone roll.

### Gaps
- I found no official doc or GitHub issue spelling out exactly how Skin binds resolve when a mesh is moved to another skeleton, or about mismatched bind poses. This needs testing in the project.

## Blend shapes at runtime on body and clothes together; performance

### Takeaway
Use `find_blend_shape_by_name` + `set_blend_shape_value` on the body and on every garment that has a matching shape key (clothes need the same shape keys authored in Blender). Blend shapes run on the GPU, but VRAM grows with shape count and affected vertices. Bake shapes after character creation if there are many NPCs.

### Cited Findings
- `find_blend_shape_by_name(name)` returns -1 if no such shape exists (or if the mesh is null). `set_blend_shape_value(idx, value)` errors if the index is invalid — [Godot docs: MeshInstance3D](https://docs.godotengine.org/en/stable/classes/class_meshinstance3d.html)
- Godot 4.5.1 user: a model with 237 blend shapes used far more VRAM in Godot than in Unity — [Godot Forum: Extreme VRAM use for meshes with blendshapes](https://forum.godotengine.org/t/extreme-vram-use-for-meshes-with-blendshapes/128808)
- Advice: blend shapes are GPU-side and fairly fast. Use them during customization, then bake (`bake_mesh_from_current_blend_shape_mix()`). One user with about 200 shapes reported 10 characters ≈ 1 GB VRAM, versus about 2.5 MB for one character without shapes — [Godot Forums: customizable 3D character generation](https://godotforums.org/d/27685-customizable-3d-character-generation-easy-hard-or-really-hard)
- (Unity profiling, general) Blend shape VRAM is proportional to the vertices each shape moves. Strip unused shapes — [d4rkc0d3r gist](https://gist.github.com/d4rkc0d3r/f77c1e96d4aeefd0d1eaf13fb096a2de)
- The Configura plugin advertises blend-shape deformation for modular hair and clothes — [Godot Asset Store: Configura](https://store.godotengine.org/asset/configura-team/configura/)

### Inferences
- With a low-poly, pixel-textured style and few shapes (e.g. body weight, chest), the cost is negligible. A small helper that applies a Dictionary of shape values to all MeshInstance3D children keeps the body and clothes in sync.

### Gaps
- No official Godot benchmark for blend shape cost across many characters was found.

## Hiding body parts under clothes

### Takeaway
There are three options: (1) split the body into per-region meshes or surfaces (torso, upper arms, legs, feet...) and hide the ones each garment covers, (2) a body shader that uses `discard` on masked regions, (3) a slight vertex push-out on clothes. Option 1 is the simplest and the best documented for Godot.

### Cited Findings
- Tagging system: Blender object names carry group lists such as `WornPants,Pants,-Legs,-Pelvis`, where `-` marks body groups the item hides. Custom `NodeGroup`/`NodeGroupSet` resources track visibility, since Godot has no scene-local groups — [Godot Forum: 3D RPG clothing system](https://forum.godotengine.org/t/3d-rpg-clothing-and-inventory-system-using-godot-4-and-blender/114842)
- Hiding body under a dress: options are deleting body faces in Blender (some clipping may remain at the edges) or a clothes shader that scales vertices outward slightly — [Godot Forum: hide poly behind clothes](https://forum.godotengine.org/t/how-can-i-hide-poly-behind-clothes/30980)
- `discard` in a spatial fragment shader can mask regions — [Godot Forum: Quad mesh mask perspective](https://forum.godotengine.org/t/quad-mesh-mask-perspective/78586)
- Vertex-colour mask slots used in production (BG3 modding) as a reference for masking by vertex colour — [bg3.wiki: VertexColorMaskSlots](https://bg3.wiki/wiki/Modding:VertexColorMaskSlots)
- Alternative: a full naked body texture plus a clothing texture, or outfits sampling the character's skin colour for exposed parts — [Godot Forum: NPCs with interchangeable clothes and heads](https://forum.godotengine.org/t/making-npcs-with-interchangeable-clothes-and-heads/145616); [Blender Artists: modular characters](https://blenderartists.org/t/modular-characters-for-game-project/1651881)

### Inferences
- A shader-mask variant for Godot: paint body regions into vertex colour or a UV-region ID, pass a `uniform int hidden_mask` bitfield and `discard` when the region's bit is set. Every garment declares which bits it covers. This gives a single body mesh with one draw call. Note that `discard` disables some early-depth optimisations, which is minor at this scale.
- Splitting into surfaces on one mesh: `set_surface_override_material(i, invisible_mat)` cannot truly hide a surface without a discard shader. Separate MeshInstance3Ds with `visible` are cleaner.

### Gaps
- No maintained, ready-made Godot 4 body-mask shader was found.

## Runtime mesh merging for skinned characters, draw calls, many NPCs

### Takeaway
Existing Godot 4 merge add-ons target static meshes only. Merging skinned clothes would need a custom SurfaceTool/ArrayMesh pass that keeps ARRAY_BONES/ARRAY_WEIGHTS and remaps bone indices to one Skin. For a low-poly game, a few MeshInstance3Ds per character are usually fine.

### Cited Findings
- Static Mesh Merger (4.x) is editor-only, with no runtime or dynamic support — [Godot Asset Library #5429](https://godotengine.org/asset-library/asset/5429)
- Merging Meshes (4.4) and Mesh Merge Tool (4.4) combine MeshInstance3Ds and group by material, with no documented skinning support — [Asset Library #4538](https://www.godotengine.org/asset-library/asset/4538); [Asset Library #4994](https://www.godotengine.org/asset-library/asset/4994)
- Godot 3.x had MergeGroup for runtime merging. It is a 3.6 doc, not confirmed in 4.x — [Godot 3.6 docs: merge groups](https://docs.godotengine.org/en/3.6/tutorials/3d/merge_groups.html); [GitHub issue #91988](https://github.com/godotengine/godot/issues/91988)
- Godot's GPU optimization guide recommends reusing materials and shaders to cut state changes — [Godot docs: GPU optimization](https://docs.godotengine.org/en/4.5/tutorials/performance/gpu_optimization.html)

### Inferences
- Cheap wins: share one texture atlas and material across all clothing (the pixel-art style suits a palette/atlas), unload unequipped items instead of hiding them, and use visibility ranges/LOD on distant NPCs.

### Gaps
- I found no Godot 4 add-on that merges skinned meshes at runtime, and no draw-call numbers specific to modular characters.

## Retargeting and Mixamo skeletons (BoneMap, SkeletonProfileHumanoid) and clothes

### Takeaway
Retargeting fixes animation sharing, not clothes. Clothes must use the same rest pose as the body. If the import applies BoneMap + "Overwrite Axis" to the body, the same import settings must go on every clothing .glb, or garments must be exported with the body's skeleton.

### Cited Findings
- Matching bone names is not enough, because rests differ between exporters (Blender vs Maya). Godot 4 Bone Pose includes the rest — [Godot docs: Retargeting 3D Skeletons](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html)
- BoneMap + SkeletonProfileHumanoid sit in the advanced import, under the Skeleton3D node. Auto-mapping matches common English names. "Rename Bones" renames to profile names. "Unique Node" gives a stable skeleton path. Rest Fixer offers Apply Node Transforms, Normalize Position Tracks, Overwrite Axis (key for sharing, but can damage rests) and Fix Silhouette (A-pose to T-pose) — same source
- Track-removal options (Unmapped Bones etc.) can stop animated accessories from animating — same source

### Inferences
- If Mixamo animations are used: rig the body and all clothes on the Mixamo skeleton in Blender, import every file with the same BoneMap/Rename/Overwrite Axis preset so names and rests are identical, then attach as in section 1.

### Gaps
- No official guidance found on retargeting meshes that are already skinned (as opposed to animations).

## Known bugs/limitations and community addons

### Takeaway
There is no built-in customization system. Options are DIY, or small community add-ons and kits of varying maturity.

### Cited Findings
- Configura (character creator tool): clothing as separate scenes loaded on demand, blend shapes, `apply()` on the generated BaseModel, save/load. It did not yet support several accessories per slot — [Godot Forum: Configura](https://forum.godotengine.org/t/plugin-release-configura-a-character-creator-creation-tool/141683)
- Modular 3D Character System for Godot 4.7, listed as in development — [itch.io](https://imp0str.itch.io/modular-3d-character-system)
- Godot Character Creation Suite — [itch.io](https://thowsenmedia.itch.io/godot-character-creation-suite)
- Full CC BY-NC 4.0 tutorial with project files (inventory + occlusion) — [Godot Forum](https://forum.godotengine.org/t/3d-rpg-clothing-and-inventory-system-using-godot-4-and-blender/114842)
- Limitations: high VRAM with many blend shapes (see above), Skin is poorly documented, and the Blender export must parent meshes to the armature — sources above
- Discussion on scaling skeletons and outfits from Blender to Godot — [Godot Forum](https://forum.godotengine.org/t/managing-scalability-of-skeleton-animation-and-outfits-for-3d-characters-from-blender-to-godot/130681)

### Gaps
- Licences and prices of the add-ons were not verified.

## First-person arms showing sleeves/gloves

### Takeaway
There are two patterns: (a) separate first-person arms rig plus a full-body mesh set to `cast_shadow = Shadows Only`, or (b) the camera on the full body with the head hidden. For sleeves and gloves, the same equip code must also attach the sleeve/glove meshes to the arms rig (skinned to the arms skeleton, or to shared bone names).

### Cited Findings
- To hide the head (or body) from the player but keep its shadow, set GeometryInstance3D `cast_shadow` to Shadows Only — [Godot Forum: can't render head shadow](https://forum.godotengine.org/t/cant-render-head-shadow/112746)
- Usual setup: a separate first-person model visible to the player and a third-person model for shadows/others. Shadows may look disconnected from the arms. The alternative is a camera on the body with the head hidden — [Godot Forum: Character mesh structure in FPS](https://forum.godotengine.org/t/character-mesh-structure-in-fps/129048)
- Godot shadow casting is hard to customize without engine changes — [Godot Forum: limiting shadows](https://forum.godotengine.org/t/limiting-shadows-to-exclude-self-shadowed-fragments/143183)
- GDQuest open-source FPS arms rig for Godot 4 — [GitHub gdquest-demos/godot-4-fps-arms](https://github.com/gdquest-demos/godot-4-fps-arms)

### Inferences
- If the first-person arms rig uses the same bone names as the body (e.g. a trimmed copy of the body skeleton), a garment's arm portion can be bound to both skeletons by instancing the mesh twice: once on the body (Shadows Only) and once on the arms. Alternatively, author separate "FP sleeve" meshes per garment. Use render layers / camera cull mask to keep FP arms off other cameras.

### Gaps
- No Godot-specific tutorial found that shows sleeves on FP arms driven by an equipment system.
