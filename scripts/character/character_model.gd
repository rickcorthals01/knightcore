class_name CharacterModel
extends Node3D
## A real person: the Meshy body (Mixamo skeleton), its animations, hair and beard on the head
## bone, and clothing painted onto body regions (chest, forearms, hands, legs, feet), WoW-style.
## Faces -Z like the player. The same model is the player (character screen, creator) and every NPC.

## The bodies. "own" clips were made on that body; the rest are borrowed from the male body and
## retargeted (same Mixamo bone names, different proportions).
const BODIES := {
	"male": {"file": "res://assets/characters/humblehero/humblehero.glb", "anims": "res://assets/characters/humblehero/anims/", "own": []},
	"female": {"file": "res://assets/characters/female/female.glb", "anims": "res://assets/characters/female/anims/", "own": ["walk", "run", "flirt", "dance_1", "dance_2", "dance_3", "sword_right", "sword_left", "sword_guard", "sword_block", "sword_charge", "sword_heavy",
		"fist_guard", "fist_right", "fist_left", "cast_guard", "cast", "bird", "drink_pov"], "fix_arms": true},
}
## Clip name -> [file, loops].
const CLIPS := {
	"idle": ["idle", true], "walk": ["walk", true], "run": ["run", true],
	"combat_idle": ["combat_idle", true], "jab_left": ["jab_left", false], "jab_right": ["jab_right", false],
	"slash": ["slash", false], "block": ["block", false], "hit": ["hit", false],
	"chat": ["chat", true], "drink": ["drink", false], "sit": ["sit", true],
	"stand_up": ["stand_up", false], "death": ["death", false],
	"flirt": ["flirt", true],
	# Filmed dances (tools/mocap_to_clip.py); the woman's body only.
	"dance_1": ["dance_1", true], "dance_2": ["dance_2", true], "dance_3": ["dance_3", true],
	# Filmed two-handed sword swings (tools/mocap_sword.py), for your own arms.
	"sword_right": ["sword_right", false], "sword_left": ["sword_left", false], "sword_guard": ["sword_guard", true],
	"sword_block": ["sword_block", true],
	# The heavy blow (tools/mocap_charge.py): drawn back while you hold the button, then the cut.
	"sword_charge": ["sword_charge", false], "sword_heavy": ["sword_heavy", false],
	# Posed from the filmed first-person videos (tools/pov_clips.py), for your own arms.
	"fist_guard": ["fist_guard", true], "fist_right": ["fist_right", false], "fist_left": ["fist_left", false],
	"cast_guard": ["cast_guard", true], "cast": ["cast", false], "bird": ["bird", false], "drink_pov": ["drink_pov", false],
}
const POV_CLIPS := ["fist_guard", "fist_right", "fist_left", "cast_guard", "cast", "bird", "drink_pov"]
const HAIR := {
	"none": "", "short": "res://assets/characters/hair/hair_short.glb",
	"long": "res://assets/characters/hair/hair_long.glb", "mohawk": "res://assets/characters/hair/hair_mohawk.glb",
	"bob": "res://assets/characters/hair/hair_bob.glb", "pigtails": "res://assets/characters/hair/hair_pigtails.glb",
	"sleek": "res://assets/characters/hair/hair_sleek.glb",
}
const BEARD := {
	"none": "", "full": "res://assets/characters/hair/beard_full.glb",
	"goatee": "res://assets/characters/hair/beard_goatee.glb",
}
## Body regions, stored in each vertex's colour (red channel = region / 8).
enum Region { SKIN, CHEST, FOREARM, HANDS, LEGS, FEET }
const REGION_UNIFORMS := ["", "chest_color", "forearm_color", "hands_color", "legs_color", "feet_color"]
## Ragdoll pieces: [bone, end bone, radius, mass, parent piece, swing degrees].
const RAGDOLL := {
	"hips": ["mixamorig_Hips", "mixamorig_Spine1", 0.16, 10.0, "", 0.0],
	"chest": ["mixamorig_Spine1", "mixamorig_Neck", 0.19, 16.0, "hips", 25.0],
	"head": ["mixamorig_Head", "headfront", 0.13, 5.0, "chest", 35.0],
	"upper_arm_l": ["mixamorig_LeftArm", "mixamorig_LeftForeArm", 0.07, 2.5, "chest", 80.0],
	"forearm_l": ["mixamorig_LeftForeArm", "mixamorig_LeftHandMiddle1", 0.06, 2.0, "upper_arm_l", 70.0],
	"upper_arm_r": ["mixamorig_RightArm", "mixamorig_RightForeArm", 0.07, 2.5, "chest", 80.0],
	"forearm_r": ["mixamorig_RightForeArm", "mixamorig_RightHandMiddle1", 0.06, 2.0, "upper_arm_r", 70.0],
	"thigh_l": ["mixamorig_LeftUpLeg", "mixamorig_LeftLeg", 0.09, 6.0, "hips", 55.0],
	"shin_l": ["mixamorig_LeftLeg", "mixamorig_LeftFoot", 0.07, 4.0, "thigh_l", 60.0],
	"thigh_r": ["mixamorig_RightUpLeg", "mixamorig_RightLeg", 0.09, 6.0, "hips", 55.0],
	"shin_r": ["mixamorig_RightLeg", "mixamorig_RightFoot", 0.07, 4.0, "thigh_r", 60.0],
}

## Building a body's mesh and animations takes most of a second (13 animation files, each a whole
## model, and the woman's fitted to her body), so the result is saved once to BAKED_DIR and loaded
## from there after. Bump BAKE_VERSION after changing how they're built (_prepare_shared,
## _build_library and what they call); CLIPS and BODIES changes are noticed by themselves.
const BAKED_DIR := "res://assets/characters/baked/"
const BAKE_VERSION := 2

## Body name -> {"mesh": ArrayMesh with regions, "head_box": AABB, "library": AnimationLibrary}.
static var _shared: Dictionary = {}
static var _shader: Shader
## The same, for clothes (GDD §44): one colour all over, and the inside drawn too.
static var _garment_shader: Shader
static var _hair_meshes: Dictionary = {}

var skeleton: Skeleton3D
var anim: AnimationPlayer
var material: ShaderMaterial
var current_clip: String = ""
## "male" or "female" (see BODIES).
var body: String = ""

var _scene: Node3D
var _mesh: MeshInstance3D
var _head: BoneAttachment3D
var _head_box: AABB
var _hair: MeshInstance3D
var _beard: MeshInstance3D
var _ragdoll: Node3D
## Clothes you can see (GDD §44): item id -> its MeshInstance3D on the skeleton.
var _garments: Dictionary = {}
## Ragdoll piece -> [bone index, offset from the body to the bone].
var _ragdoll_bones: Dictionary = {}


func _init(body_name: String = "male") -> void:
	name = "Model"
	material = ShaderMaterial.new()
	_set_body(body_name)


## Swaps the body (keeps the clothing colours; hair is put back by set_look).
func _set_body(body_name: String) -> void:
	if not BODIES.has(body_name):
		body_name = "male"
	if body_name == body:
		return
	body = body_name
	if _scene:
		_scene.free()
		_hair = null
		_beard = null
		_garments.clear()  # (they were on the old skeleton: wear() puts them on again)
	_scene = (load(BODIES[body].file) as PackedScene).instantiate()
	# The Meshy body faces +Z; the game faces -Z.
	_scene.rotation.y = PI
	add_child(_scene)
	skeleton = _scene.find_children("*", "Skeleton3D", true, false)[0]
	_mesh = _scene.find_children("*", "MeshInstance3D", true, false)[0]
	var shared := _prepare_shared(body, _mesh, skeleton)
	_head_box = shared.head_box
	_mesh.mesh = shared.mesh
	_mesh.extra_cull_margin = 2.5
	material.shader = _shader
	var tex: Texture2D = null
	var src := _mesh.get_active_material(0)
	if src is BaseMaterial3D:
		tex = (src as BaseMaterial3D).albedo_texture
	material.set_shader_parameter("albedo_tex", tex)
	_mesh.material_override = material
	anim = AnimationPlayer.new()
	anim.name = "AnimationPlayer"
	_scene.add_child(anim)
	anim.add_animation_library("", shared.library)
	_head = BoneAttachment3D.new()
	_head.bone_name = "mixamorig_Head"
	skeleton.add_child(_head)
	current_clip = ""
	play("idle")


## The body mesh (for the first-person view, which hides the head).
func body_mesh() -> MeshInstance3D:
	return _mesh


# --- Looks -------------------------------------------------------------------------------------

## Applies a look: {"body", "hair", "hair_color", "beard", "beard_color", "skin"} (Colors for colours).
func set_look(look: Dictionary) -> void:
	_set_body(look.get("body", body))
	material.set_shader_parameter("skin_tint", look.get("skin", Color.WHITE))
	_hair = _set_piece(_hair, HAIR.get(look.get("hair", "none"), ""), look.get("hair_color", Color.BLACK), true)
	_beard = _set_piece(_beard, BEARD.get(look.get("beard", "none"), ""), look.get("beard_color", Color.BLACK), false)


# --- Clothes you can see (GDD §44) -----------------------------------------------------------------

## Item covers -> body region.
const COVERS := {"chest": Region.CHEST, "forearms": Region.FOREARM, "hands": Region.HANDS, "legs": Region.LEGS, "feet": Region.FEET}


## Puts on a piece of clothing made on this body's skeleton (a .glb with the same bones), in a colour.
## hides: the body regions under it (they aren't drawn). Rigid things (hats) still go on a bone.
func put_on(id: String, file: String, color: Color, hides: Array[Region] = [], hides_hair: bool = false, layer: int = 1, dyed: bool = false) -> MeshInstance3D:
	if _garments.has(id) and (_garments[id] as Node).get_meta("file") == file:  # already on: only the colour
		var on: MeshInstance3D = _garments[id]
		if on.get_meta("own") and not dyed:
			color = Color(0, 0, 0, 0)
		for u: String in REGION_UNIFORMS:
			if u != "":
				(on.material_override as ShaderMaterial).set_shader_parameter(u, color)
		return on
	take_off(id)
	var scene := (load(file) as PackedScene).instantiate()
	var from: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var piece := MeshInstance3D.new()
	piece.name = "Wear_" + id
	piece.mesh = _garment_mesh(from)
	piece.skin = from.skin
	# Its own texture (a made piece, like the Meshy helmet), or else the body's, coloured.
	var own: Texture2D = null
	var src_mat := from.get_active_material(0)
	if src_mat is BaseMaterial3D:
		own = (src_mat as BaseMaterial3D).albedo_texture
	scene.free()
	if own and not dyed:
		color = Color(0, 0, 0, 0)  # its own texture as it is
	skeleton.add_child(piece)
	piece.skeleton = NodePath("..")
	piece.extra_cull_margin = 2.5
	piece.add_to_group("garment")
	if _garment_shader == null:
		_garment_shader = Shader.new()
		_garment_shader.code = _shader.code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;\n#define GARMENT").replace("filter_linear_mipmap", "filter_nearest_mipmap")
	var m := ShaderMaterial.new()
	m.shader = _garment_shader
	m.set_shader_parameter("albedo_tex", own if own else material.get_shader_parameter("albedo_tex"))
	m.set_shader_parameter("arms_only", material.get_shader_parameter("arms_only"))
	for u: String in REGION_UNIFORMS:
		if u != "":
			m.set_shader_parameter(u, color)
	piece.material_override = m
	piece.set_meta("hides", hides)
	piece.set_meta("hides_hair", hides_hair)
	piece.set_meta("layer", layer)
	piece.set_meta("file", file)
	piece.set_meta("own", own != null)
	_garments[id] = piece
	_update_hidden()
	return piece


func take_off(id: String) -> void:
	if _garments.has(id):
		(_garments[id] as Node).queue_free()
		_garments.erase(id)
		_update_hidden()


func garments() -> Array:
	return _garments.values()


## First person: only the arms of the body and of the clothes.
func set_arms_only(on: bool) -> void:
	material.set_shader_parameter("arms_only", on)
	for g: MeshInstance3D in _garments.values():
		(g.material_override as ShaderMaterial).set_shader_parameter("arms_only", on)


func _update_hidden() -> void:
	var bits := 0
	var hair := false
	for g: MeshInstance3D in _garments.values():
		for r: int in g.get_meta("hides"):
			bits |= 1 << r
		hair = hair or g.get_meta("hides_hair")
	material.set_shader_parameter("hidden_regions", bits)
	# Under an outer layer that covers all of it: not drawn.
	for g: MeshInstance3D in _garments.values():
		var mine: Array = g.get_meta("hides")
		var under := false
		for h: MeshInstance3D in _garments.values():
			if h != g and int(h.get_meta("layer")) > int(g.get_meta("layer")) and not mine.is_empty() \
					and mine.all(func(r: int) -> bool: return r in h.get_meta("hides")):
				under = true
		g.set_meta("under", under)
		if under:
			g.visible = false
		else:
			g.visible = true
	if _hair:
		_hair.visible = not hair


## The clothing's mesh with the body's markings: its region and whether it's part of the arm (red, green).
func _garment_mesh(from: MeshInstance3D) -> ArrayMesh:
	var arrays := from.mesh.surface_get_arrays(0)
	# Built pieces (one bone per block, tools/make_clothes.py) are weighted right already.
	if BODIES[body].get("fix_arms", false) and not String(from.name).ends_with("_built"):
		_fix_arm_weights(arrays, from.skin)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / verts.size()
	var skin := from.skin
	var joint := {}
	for i in skin.get_bind_count():
		joint[skin.get_bind_name(i)] = skin.get_bind_pose(i).affine_inverse().origin
	var colors := PackedColorArray()
	colors.resize(verts.size())
	for v in verts.size():
		var best := 0
		var best_w := -1.0
		for k in per:
			if weights[v * per + k] > best_w:
				best_w = weights[v * per + k]
				best = bones[v * per + k]
		var bone_name := skin.get_bind_name(best)
		var b := bone_name.trim_prefix("mixamorig_")
		var arm := 0.0
		if b.contains("ForeArm") or b.contains("Hand"):
			arm = 1.0
		elif b == "LeftArm" or b == "RightArm":
			var a0: Vector3 = joint.get(bone_name, verts[v])
			var a1: Vector3 = joint.get(bone_name.replace("Arm", "ForeArm"), a0)
			var seg := a1 - a0
			arm = 1.0 if (verts[v] - a0).dot(seg) / maxf(seg.length_squared(), 0.000001) > 0.55 else 0.0
		colors[v] = Color(_region_for(bone_name) / 8.0, arm, 0, 1)
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, from.mesh.surface_get_format(0) | Mesh.ARRAY_FORMAT_COLOR)
	return mesh


## Paints clothing on a body region. Alpha 0 = bare.
func set_region_color(region: Region, color: Color) -> void:
	if region != Region.SKIN:
		material.set_shader_parameter(REGION_UNIFORMS[region], color)


## Dresses the body in the worn items: their clothing models (GDD §44), or else their colour painted on:
## chest (and forearms with long sleeves), hands, legs, boots.
## slots: ItemData.Slot -> item id, as Equipment keeps them. dyes: item id -> its colour, if dyed.
func wear(slots: Dictionary, dyes: Dictionary = {}) -> void:
	for r in [Region.CHEST, Region.FOREARM, Region.HANDS, Region.LEGS, Region.FEET]:
		set_region_color(r, Color(0, 0, 0, 0))
	var keep := {}
	for slot: int in slots:
		var item: ItemData = Database.get_item(str(slots[slot]))
		if item == null:
			continue
		var file := item.wear_female if body == "female" else item.wear_male
		if file != "" and ResourceLoader.exists(file):
			var hides: Array[Region] = []
			for c: String in item.covers:
				if COVERS.has(c):
					hides.append(COVERS[c])
			# Not dyed: its own colour, or (alpha 0) just its own texture.
			var color: Color = dyes.get(item.id, item.wear_color)
			put_on(item.id, file, color, hides, item.hides_hair, item.layer, dyes.has(item.id))
			keep[item.id] = true
			continue
		if item.wear_color.a <= 0.0:
			continue
		match slot:
			ItemData.Slot.CHEST:
				set_region_color(Region.CHEST, item.wear_color)
				if item.long_sleeves:
					set_region_color(Region.FOREARM, item.wear_color)
			ItemData.Slot.HANDS:
				set_region_color(Region.HANDS, item.wear_color)
			ItemData.Slot.LEGS:
				set_region_color(Region.LEGS, item.wear_color)
			ItemData.Slot.BOOTS:
				set_region_color(Region.FEET, item.wear_color)
	for id: String in _garments.keys():
		if not keep.has(id):
			take_off(id)


func hair_id() -> String:
	return _hair.get_meta("id", "none") if _hair else "none"


func beard_id() -> String:
	return _beard.get_meta("id", "none") if _beard else "none"


func _set_piece(old: MeshInstance3D, path: String, color: Color, is_hair: bool) -> MeshInstance3D:
	if old:
		old.queue_free()
	if path == "":
		return null
	var piece := MeshInstance3D.new()
	piece.mesh = _piece_mesh(path)
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	piece.material_override = m
	piece.set_meta("id", (HAIR if is_hair else BEARD).find_key(path))
	# Fit it to the head: hair sits on top and covers the back, the beard sits on the chin.
	var box := piece.mesh.get_aabb()
	var head_rest := skeleton.get_bone_global_rest(skeleton.find_bone("mixamorig_Head"))
	var target: Transform3D
	if is_hair:
		# Width to fit the head; the top of the hair just above the top of the head.
		var s := minf(_head_box.size.x * 1.18 / box.size.x, _head_box.size.z * 1.3 / box.size.z)
		var top := Vector3(_head_box.get_center().x, _head_box.end.y + _head_box.size.y * 0.06,
			_head_box.get_center().z - _head_box.size.z * 0.08)
		var box_top := Vector3(box.get_center().x, box.end.y, box.get_center().z)
		target = Transform3D(Basis.from_scale(Vector3.ONE * s), top - box_top * s)
	else:
		# Anchored by its back edge along the jaw, so deep beards grow forward from the face
		# instead of hovering in front of it (fixed 2026-12-11).
		var s := _head_box.size.x * 0.9 / box.size.x
		var jaw := Vector3(_head_box.get_center().x, _head_box.position.y + _head_box.size.y * 0.22,
			_head_box.get_center().z - _head_box.size.z * 0.3)
		var box_back := Vector3(box.get_center().x, box.get_center().y, box.position.z)
		target = Transform3D(Basis.from_scale(Vector3.ONE * s), jaw - box_back * s)
		if path == BEARD.get("goatee", ""):
			# The goatee is a thin piece on the chin: centred just behind the front of the face.
			var chin := Vector3(_head_box.get_center().x, _head_box.position.y + _head_box.size.y * 0.2,
				_head_box.end.z - _head_box.size.z * 0.12)
			var sg := _head_box.size.x * 0.95 / box.size.x
			target = Transform3D(Basis.from_scale(Vector3.ONE * sg), chin - box.get_center() * sg)
	piece.transform = head_rest.affine_inverse() * target
	_head.add_child(piece)
	return piece


static func _piece_mesh(path: String) -> Mesh:
	if not _hair_meshes.has(path):
		var n: Node = (load(path) as PackedScene).instantiate()
		var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
		_hair_meshes[path] = mi.mesh
		n.free()
	return _hair_meshes[path]


# --- Animation ---------------------------------------------------------------------------------

## Plays a clip (see CLIPS), blending from the last one. Same clip again does nothing unless restart.
func play(clip: String, blend: float = 0.2, speed: float = 1.0, restart: bool = false) -> void:
	if _ragdoll:
		return
	if not anim.has_animation(clip):
		clip = "idle"
	if clip == current_clip and not restart and anim.is_playing():
		anim.speed_scale = speed
		return
	current_clip = clip
	anim.speed_scale = speed
	anim.play(clip, blend)
	if restart:
		anim.seek(0.0, true)


## Holds a clip at a moment (e.g. the guard held up), blending in like any clip. The held
## moment is made into a still, looping clip of its own the first time.
func hold(clip: String, at: float, blend: float = 0.12) -> void:
	if _ragdoll:
		return
	var still := "%s@%d" % [clip, roundi(at * 100.0)]
	var lib := anim.get_animation_library("")
	if not lib.has_animation(still):
		lib.add_animation(still, _still_of(anim.get_animation(clip), at))
	play(still, blend)


static func _still_of(a: Animation, at: float) -> Animation:
	var s := Animation.new()
	s.length = 0.5
	s.loop_mode = Animation.LOOP_LINEAR
	for t in a.get_track_count():
		var n := s.add_track(a.track_get_type(t))
		s.track_set_path(n, a.track_get_path(t))
		match a.track_get_type(t):
			Animation.TYPE_ROTATION_3D:
				s.rotation_track_insert_key(n, 0.0, a.rotation_track_interpolate(t, at))
			Animation.TYPE_POSITION_3D:
				s.position_track_insert_key(n, 0.0, a.position_track_interpolate(t, at))
			Animation.TYPE_SCALE_3D:
				s.scale_track_insert_key(n, 0.0, a.scale_track_interpolate(t, at))
	return s


func clip_length(clip: String) -> float:
	return anim.get_animation(clip).length


# --- Ragdoll -----------------------------------------------------------------------------------

## Goes limp: one physics piece per limb, joined at the joints; the skeleton follows them.
## Returns the ragdoll root (Mannequin.ragdoll_position / push_ragdoll work on it).
func start_ragdoll(world: Node, velocity: Vector3, push: Vector3) -> Node3D:
	anim.pause()
	_ragdoll = Node3D.new()
	_ragdoll.name = "Ragdoll"
	world.add_child(_ragdoll)
	var bodies := {}
	var sk_xform := skeleton.global_transform
	for piece: String in RAGDOLL:
		var def: Array = RAGDOLL[piece]
		var bone := skeleton.find_bone(def[0])
		var end_bone := skeleton.find_bone(def[1])
		var a := sk_xform * skeleton.get_bone_global_pose(bone).origin
		var b := sk_xform * skeleton.get_bone_global_pose(end_bone).origin
		var body := RigidBody3D.new()
		body.name = piece
		body.mass = def[3]
		body.collision_layer = Mannequin.RAGDOLL_LAYER
		body.collision_mask = 1 | Mannequin.RAGDOLL_LAYER
		body.linear_damp = 0.2
		body.angular_damp = 2.0
		body.continuous_cd = true
		var col := CollisionShape3D.new()
		var shape := CapsuleShape3D.new()
		shape.radius = def[2]
		shape.height = maxf(a.distance_to(b) + def[2] * 2.0 * 0.6, def[2] * 2.0 + 0.01)
		col.shape = shape
		body.add_child(col)
		_ragdoll.add_child(body)
		body.global_transform = Transform3D(_basis_y_along(b - a), (a + b) * 0.5)
		body.linear_velocity = velocity
		bodies[piece] = body
		var bone_world := sk_xform * skeleton.get_bone_global_pose(bone)
		_ragdoll_bones[piece] = [bone, body.global_transform.affine_inverse() * bone_world]
	for piece: String in RAGDOLL:
		var parent_piece: String = RAGDOLL[piece][4]
		if parent_piece == "":
			continue
		var joint := ConeTwistJoint3D.new()
		_ragdoll.add_child(joint)
		var bone: int = _ragdoll_bones[piece][0]
		var at := sk_xform * skeleton.get_bone_global_pose(bone).origin
		var along := (bodies[piece] as Node3D).global_basis.y
		if piece == "head" or piece == "chest":
			along = -along
		joint.global_transform = Transform3D(Mannequin._basis_x_along(-along), at)
		joint.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, deg_to_rad(RAGDOLL[piece][5]))
		joint.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, deg_to_rad(15.0))
		joint.node_a = joint.get_path_to(bodies[parent_piece])
		joint.node_b = joint.get_path_to(bodies[piece])
	for piece: String in bodies:
		var share := 0.35 if piece in ["chest", "hips"] else 0.03
		var body: RigidBody3D = bodies[piece]
		body.apply_central_impulse(push * body.mass * (share / 0.35) * 0.9)
	return _ragdoll


## Stands back up from the ragdoll (call after moving the model to where the hips lie).
func stop_ragdoll() -> void:
	if _ragdoll:
		_ragdoll.queue_free()
	_ragdoll = null
	_ragdoll_bones.clear()
	skeleton.reset_bone_poses()
	current_clip = ""


func is_ragdoll() -> bool:
	return _ragdoll != null


func _physics_process(_delta: float) -> void:
	if _ragdoll == null or not is_instance_valid(_ragdoll):
		return
	var inv := skeleton.global_transform.affine_inverse()
	# Parents first (RAGDOLL is listed parents before children).
	for piece: String in RAGDOLL:
		var body := _ragdoll.get_node_or_null(piece) as Node3D
		if body == null:
			continue
		var info: Array = _ragdoll_bones[piece]
		var pose: Transform3D = inv * (body.global_transform * (info[1] as Transform3D))
		skeleton.set_bone_global_pose(info[0], pose.orthonormalized())


static func _basis_y_along(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var helper := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := helper.cross(y).normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


# --- Shared setup (once per body) --------------------------------------------------------------

static func _prepare_shared(body_name: String, mesh_instance: MeshInstance3D, sk: Skeleton3D) -> Dictionary:
	if _shared.has(body_name):
		return _shared[body_name]
	_shader = load("res://scripts/character/character_body.gdshader")
	var baked := _load_baked(body_name)
	if not baked.is_empty():
		_shared[body_name] = baked
		return baked
	# Body regions from the bone each vertex follows most.
	var src := mesh_instance.mesh
	var arrays := src.surface_get_arrays(0)
	var skin := mesh_instance.skin
	var bind_bones := []
	for i in skin.get_bind_count():
		var bname := skin.get_bind_name(i)
		bind_bones.append(sk.find_bone(bname) if bname != "" else skin.get_bind_bone(i))
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	if BODIES[body_name].get("fix_arms", false):
		_fix_arm_weights(arrays, skin)
		bones = arrays[Mesh.ARRAY_BONES]
		weights = arrays[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / verts.size()
	var colors := PackedColorArray()
	colors.resize(verts.size())
	# Joint positions in the mesh (from the bind poses).
	var joint := {}
	for i in skin.get_bind_count():
		joint[sk.get_bone_name(bind_bones[i])] = skin.get_bind_pose(i).affine_inverse().origin
	var head_box := AABB()
	var head_started := false
	for v in verts.size():
		var best := 0
		var best_w := -1.0
		for k in per:
			if weights[v * per + k] > best_w:
				best_w = weights[v * per + k]
				best = bones[v * per + k]
		var bone_name := sk.get_bone_name(bind_bones[best]) if best < bind_bones.size() else ""
		var region := _region_for(bone_name)
		# Green marks the arms for the first-person view: hands, forearms, and the half of the upper
		# arm nearest the elbow (the shoulder end would hang in the corners of the screen).
		var b := bone_name.trim_prefix("mixamorig_")
		var arm := 0.0
		if b.contains("ForeArm") or b.contains("Hand"):
			arm = 1.0
		elif b == "LeftArm" or b == "RightArm":
			var a0: Vector3 = joint.get(bone_name, verts[v])
			var a1: Vector3 = joint.get(bone_name.replace("Arm", "ForeArm"), a0)
			var seg := a1 - a0
			arm = 1.0 if (verts[v] - a0).dot(seg) / maxf(seg.length_squared(), 0.000001) > 0.55 else 0.0
		colors[v] = Color(region / 8.0, arm, 0, 1)
		if bone_name == "mixamorig_Head" or bone_name == "headfront":
			if head_started:
				head_box = head_box.expand(verts[v])
			else:
				head_box = AABB(verts[v], Vector3.ZERO)
				head_started = true
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		src.surface_get_format(0) | Mesh.ARRAY_FORMAT_COLOR)
	mesh.surface_set_material(0, src.surface_get_material(0))
	_shared[body_name] = {"mesh": mesh, "head_box": head_box, "library": _build_library(body_name, sk)}
	_save_baked(body_name, _shared[body_name])
	return _shared[body_name]


## What a saved body must match to be used.
static func _bake_key(body_name: String) -> String:
	return "%d|%s|%s" % [BAKE_VERSION, str(CLIPS), str(BODIES[body_name])]


## The saved mesh and animations for a body, or {} if there are none (or they're out of date).
static func _load_baked(body_name: String) -> Dictionary:
	var path := BAKED_DIR + body_name + ".res"
	if not ResourceLoader.exists(path):
		return {}
	var lib := load(path) as AnimationLibrary
	if lib == null or lib.get_meta("bake_key", "") != _bake_key(body_name):
		return {}
	return {"mesh": lib.get_meta("mesh"), "head_box": lib.get_meta("head_box"), "library": lib}


## Saves a freshly built body (only when running from the project, not in a release build).
static func _save_baked(body_name: String, shared: Dictionary) -> void:
	if OS.has_feature("template"):
		return
	DirAccess.make_dir_recursive_absolute(BAKED_DIR)
	var lib: AnimationLibrary = shared.library
	lib.set_meta("bake_key", _bake_key(body_name))
	lib.set_meta("mesh", shared.mesh)
	lib.set_meta("head_box", shared.head_box)
	var err := ResourceSaver.save(lib, BAKED_DIR + body_name + ".res", ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_warning("Couldn't save the baked %s body: %s" % [body_name, error_string(err)])


static func _region_for(bone_name: String) -> int:
	var b := bone_name.trim_prefix("mixamorig_")
	if b.begins_with("Spine") or b.ends_with("Shoulder") or b in ["LeftArm", "RightArm"]:
		return Region.CHEST
	if b.ends_with("ForeArm"):
		return Region.FOREARM
	if b.contains("Hand"):
		return Region.HANDS
	if b == "Hips" or b.ends_with("UpLeg") or b in ["LeftLeg", "RightLeg"]:
		return Region.LEGS
	if b.ends_with("Foot") or b.ends_with("ToeBase") or b.ends_with("Toe_End"):
		return Region.FEET
	return Region.SKIN


## All clips in one library. Walk and run stay in place (no drifting forward).
## Clips this body doesn't have are borrowed from the male body and retargeted onto it.
static func _build_library(body_name: String, sk: Skeleton3D) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	var male: Node = null
	var male_sk: Skeleton3D = null
	for clip: String in CLIPS:
		var own: bool = body_name == "male" or clip in BODIES[body_name].own
		var path: String = (BODIES[body_name].anims if own else BODIES.male.anims) + CLIPS[clip][0] + ".glb"
		if not ResourceLoader.exists(path):
			continue
		var n: Node = (load(path) as PackedScene).instantiate()
		var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
		var a: Animation = ap.get_animation(ap.get_animation_list()[0]).duplicate(true)
		n.free()
		if not own:
			if male_sk == null:
				male = (load(BODIES.male.file) as PackedScene).instantiate()
				male_sk = male.find_children("*", "Skeleton3D", true, false)[0]
			a = _retarget(a, male_sk, sk)
		a.loop_mode = Animation.LOOP_LINEAR if CLIPS[clip][1] else Animation.LOOP_NONE
		_hold_extra_bones(a, sk)
		if clip.begins_with("dance_") or clip.begins_with("sword_") or clip in POV_CLIPS:
			_hold_still_bones(a, sk)
		# (A dance sways over feet that stand still, so its hips keep their sideways movement.)
		for t in (0 if clip.begins_with("dance_") else a.get_track_count()):
			if a.track_get_type(t) == Animation.TYPE_POSITION_3D and str(a.track_get_path(t)).ends_with(":mixamorig_Hips"):
				var first: Vector3 = a.track_get_key_value(t, 0)
				for k in a.track_get_key_count(t):
					var p: Vector3 = a.track_get_key_value(t, k)
					a.track_set_key_value(t, k, Vector3(first.x, p.y, first.z))
		lib.add_animation(clip, a)
	if male:
		male.free()
	return lib


## The female rig tied some of each arm's skin to the other hand (ghost arms flying about when
## the hands move). Arm skin (out past the shoulder, at arm height) is given back to the nearest
## bone of its own arm (upper arm, forearm or hand), blended near the joints. Fingers that lean
## on the other side's bones go to their own hand.
static func _fix_arm_weights(arrays: Array, skin: Skin) -> void:
	var bind_of := {}
	var pos := {}
	for k in skin.get_bind_count():
		bind_of[skin.get_bind_name(k)] = k
		pos[skin.get_bind_name(k)] = skin.get_bind_pose(k).affine_inverse().origin
	var segments := []
	for side in ["Left", "Right"]:
		var chain := ["Arm", "ForeArm", "Hand", "HandMiddle1"]
		for i in 3:
			var a: String = "mixamorig_" + side + chain[i]
			var b: String = "mixamorig_" + side + chain[i + 1]
			if bind_of.has(a) and bind_of.has(b):
				segments.append([bind_of[a], pos[a], pos[b]])
	if segments.is_empty():
		return
	var shoulder: Vector3 = pos.get("mixamorig_LeftArm", Vector3.ZERO)
	var hand_x: float = absf(pos.get("mixamorig_LeftHand", Vector3.ZERO).x)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / verts.size()
	var side_of := {}
	for k in skin.get_bind_count():
		var nm := skin.get_bind_name(k)
		side_of[k] = 1.0 if nm.contains("Left") else (-1.0 if nm.contains("Right") else 0.0)
	for v in verts.size():
		var p := verts[v]
		if absf(p.x) < absf(shoulder.x) + 0.04 or p.y < shoulder.y - 0.2:
			continue
		var my_side := signf(p.x) * signf(shoulder.x)
		if absf(p.x) > hand_x + 0.02:
			# Fingers: only fix weights on the wrong side.
			var wrong := false
			for k in per:
				if weights[v * per + k] > 0.0 and side_of[bones[v * per + k]] == -my_side:
					wrong = true
			if not wrong:
				continue
			for k in per:
				bones[v * per + k] = 0
				weights[v * per + k] = 0.0
			bones[v * per] = bind_of["mixamorig_" + ("Left" if my_side > 0 else "Right") + "Hand"]
			weights[v * per] = 1.0
			continue
		# Two nearest arm segments on this side, blended by distance.
		var best := [-1, 1e9]
		var second := [-1, 1e9]
		for s: Array in segments:
			if signf((s[1] as Vector3).x) != signf(p.x):
				continue
			var d := p.distance_to(Geometry3D.get_closest_point_to_segment(p, s[1], s[2]))
			if d < best[1]:
				second = best
				best = [s[0], d]
			elif d < second[1]:
				second = [s[0], d]
		if best[0] < 0:
			continue
		for k in per:
			bones[v * per + k] = 0
			weights[v * per + k] = 0.0
		var w2 := 0.0
		if second[0] >= 0 and second[1] < best[1] + 0.03:
			w2 = 0.5 * (1.0 - (second[1] - best[1]) / 0.03)
		bones[v * per] = best[0]
		weights[v * per] = 1.0 - w2
		if w2 > 0.0:
			bones[v * per + 1] = second[0]
			weights[v * per + 1] = w2
	# Anywhere else (hips, legs): drop weights on hand bones far away from the skin.
	for v in verts.size():
		var total := 0.0
		var dropped := false
		for k in per:
			var b := bones[v * per + k]
			var nm := skin.get_bind_name(b)
			if weights[v * per + k] > 0.0 and nm.contains("Hand") and verts[v].distance_to(pos[nm]) > 0.3:
				weights[v * per + k] = 0.0
				dropped = true
			total += weights[v * per + k]
		if not dropped:
			continue
		if total > 0.0:
			for k in per:
				weights[v * per + k] /= total
		else:
			var near := ""
			for nm: String in pos:
				if nm.begins_with("mixamorig_") and not nm.contains("Hand") and (near == "" or verts[v].distance_to(pos[nm]) < verts[v].distance_to(pos[near])):
					near = nm
			bones[v * per] = bind_of[near]
			weights[v * per] = 1.0
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights


## The female rig has extra bones on the head that her clips throw about (spikes). Holds every
## bone that isn't a Mixamo bone still at its rest pose.
static func _hold_extra_bones(a: Animation, sk: Skeleton3D) -> void:
	var prefix := ""
	for t in range(a.get_track_count() - 1, -1, -1):
		var tp := a.track_get_path(t)
		prefix = str(tp).get_slice(":", 0)
		if not tp.get_concatenated_subnames().begins_with("mixamorig_"):
			a.remove_track(t)
	for i in sk.get_bone_count():
		var bone_name := sk.get_bone_name(i)
		if bone_name.begins_with("mixamorig_"):
			continue
		var rest := sk.get_bone_rest(i)
		var rt := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(rt, NodePath(prefix + ":" + bone_name))
		a.rotation_track_insert_key(rt, 0.0, rest.basis.get_rotation_quaternion())
		var pt := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(pt, NodePath(prefix + ":" + bone_name))
		a.position_track_insert_key(pt, 0.0, rest.origin)


## The import drops bones that never move in a clip, so they'd keep the turn the last clip left them
## in. The filmed clips get those back, held at rest.
static func _hold_still_bones(a: Animation, sk: Skeleton3D) -> void:
	var prefix := str(a.track_get_path(0)).get_slice(":", 0)
	for i in sk.get_bone_count():
		var path := NodePath(prefix + ":" + sk.get_bone_name(i))
		if a.find_track(path, Animation.TYPE_ROTATION_3D) < 0:
			var t := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(t, path)
			a.rotation_track_insert_key(t, 0.0, sk.get_bone_rest(i).basis.get_rotation_quaternion())


## Moves a clip from one skeleton to another with the same bone names. Each bone turns the same
## way in the world as it does on the source (relative to its T-pose); the hips move scaled to
## the new leg length. Sampled at 30 frames a second.
static func _retarget(a: Animation, src: Skeleton3D, dst: Skeleton3D) -> Animation:
	var out := Animation.new()
	out.length = a.length
	var prefix := ""
	var rot_tracks := {}
	var hips_track := -1
	for t in a.get_track_count():
		var tp := a.track_get_path(t)
		var bi := src.find_bone(tp.get_concatenated_subnames())
		if bi < 0:
			continue
		prefix = str(tp).get_slice(":", 0)
		if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			rot_tracks[bi] = t
		elif a.track_get_type(t) == Animation.TYPE_POSITION_3D and src.get_bone_name(bi) == "mixamorig_Hips":
			hips_track = t
	var src_rest_l := []
	var src_rest_g := []
	for i in src.get_bone_count():
		src_rest_l.append(src.get_bone_rest(i).basis.get_rotation_quaternion())
		src_rest_g.append(src.get_bone_global_rest(i).basis.get_rotation_quaternion())
	var dst_rest_l := []
	var dst_rest_g := []
	var src_of := []
	var out_track := {}
	for d in dst.get_bone_count():
		dst_rest_l.append(dst.get_bone_rest(d).basis.get_rotation_quaternion())
		dst_rest_g.append(dst.get_bone_global_rest(d).basis.get_rotation_quaternion())
		var s := src.find_bone(dst.get_bone_name(d))
		src_of.append(s)
		if s >= 0:
			var t := out.add_track(Animation.TYPE_ROTATION_3D)
			out.track_set_path(t, NodePath(prefix + ":" + dst.get_bone_name(d)))
			out_track[d] = t
	var frames := int(ceil(a.length * 30.0))
	var gs := []
	gs.resize(src.get_bone_count())
	var gd := []
	gd.resize(dst.get_bone_count())
	for f in frames + 1:
		var time := minf(f / 30.0, a.length)
		for i in src.get_bone_count():
			var l: Quaternion = a.rotation_track_interpolate(rot_tracks[i], time) if rot_tracks.has(i) else src_rest_l[i]
			var p := src.get_bone_parent(i)
			gs[i] = (gs[p] as Quaternion) * l if p >= 0 else l
		for d in dst.get_bone_count():
			var p := dst.get_bone_parent(d)
			var parent_g: Quaternion = gd[p] if p >= 0 else Quaternion.IDENTITY
			var s: int = src_of[d]
			var g: Quaternion
			if s >= 0:
				g = (gs[s] as Quaternion) * (src_rest_g[s] as Quaternion).inverse() * (dst_rest_g[d] as Quaternion)
				out.rotation_track_insert_key(out_track[d], time, (parent_g.inverse() * g).normalized())
			else:
				g = parent_g * (dst_rest_l[d] as Quaternion)
			gd[d] = g
	if hips_track >= 0:
		var sh := src.find_bone("mixamorig_Hips")
		var dh := dst.find_bone("mixamorig_Hips")
		var src_o := src.get_bone_rest(sh).origin
		var dst_o := dst.get_bone_rest(dh).origin
		var ratio := dst_o.y / src_o.y if src_o.y != 0.0 else 1.0
		var t := out.add_track(Animation.TYPE_POSITION_3D)
		out.track_set_path(t, NodePath(prefix + ":mixamorig_Hips"))
		for k in a.track_get_key_count(hips_track):
			var p: Vector3 = a.track_get_key_value(hips_track, k)
			out.position_track_insert_key(t, a.track_get_key_time(hips_track, k), dst_o + (p - src_o) * ratio)
	return out
