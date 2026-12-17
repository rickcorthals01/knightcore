class_name OrcPeople
extends RefCounted
## The orcs of the Orc Camps (GDD §33.1): tusks, scraps of armour and something heavy to swing, made of
## simple shapes until they get their own models. Also their war beasts and the War Chief.

const IRON := Color(0.27, 0.26, 0.27)
const LEATHER := Color(0.3, 0.2, 0.13)
const BONE := Color(0.84, 0.8, 0.68)
const WOOD := Color(0.33, 0.25, 0.17)
const RED := Color(0.45, 0.1, 0.07)

static var _meshes: Dictionary = {}
static var _paint: StandardMaterial3D


## The boss on Skull Hill: 480 Health, hits for 20.
static func chief() -> NPC:
	var n := People.orc()
	n.npc_id = "war_chief"
	n.name = "WarChief"
	n.display_name = "War Chief"
	n.feud = "orcs"
	n.size = 1.62
	n.max_health = 480.0
	n.attack_damage = 20.0
	n.attack_range = 2.5
	n.run_speed = 4.6
	n.body_color = Color(0.2, 0.17, 0.16)
	return n


## A big angry boar with iron spikes: 150 Health, hits for 16.
static func beast() -> NPC:
	var n := People.animal("boar")
	n.team = "hostile"
	n.aggressive = true
	n.ready.connect(func() -> void:
		n.npc_id = "war_beast"
		n.display_name = "War Beast"
		n.max_health = 150.0
		n.health = 150.0
		n.attack_damage = 16.0
		n.attack_range = 2.4
		var f: Node3D = n._form_node
		f.scale = Vector3.ONE * 1.75
		for side: float in [-1.0, 1.0]:
			for i in 3:
				_add(f, _horn(Vector3(side * 0.14, 0.95, -0.2 + i * 0.3), Vector3(side * 0.34, 1.25, -0.16 + i * 0.3), 0.06, IRON))
			_add(f, _horn(Vector3(side * 0.16, 0.5, -0.95), Vector3(side * 0.34, 0.66, -1.15), 0.05, BONE)), CONNECT_ONE_SHOT)
	return n


## A friendly one: never fights first, never dies.
static func party(i: int, color: Color, lines: Array) -> NPC:
	var n := People.orc()
	n.npc_id = "party_orc_%d" % i
	n.name = "PartyOrc"
	n.display_name = "Party Orc"
	n.team = "town"
	n.aggressive = false
	n.can_die = false
	n.resolve = NPC.Resolve.ASSERTIVE
	n.body_color = color
	n.legs_color = color.darkened(0.45)
	n.idle_clip = "chat"
	n.one_liners.assign(lines)
	return n


## Puts their things on them: tusks for everyone; shoulder plates, a helmet or a crest and a weapon for
## fighters; a paper hat for the Party Orcs.
static func dress(n: NPC, i: int, kind: String) -> void:
	var head := "head_%s_%d" % [kind, i % 3 if kind == "orc" else i % 2]
	if not _meshes.has(head):
		var st := _start()
		for s: float in [-1.0, 1.0]:
			_limb(st, [Vector3(s * 0.035, -0.075, -0.115), Vector3(s * 0.05, -0.05, -0.14), Vector3(s * 0.055, 0.0, -0.145)], [0.014, 0.012, 0.0], BONE)
		if kind == "party":
			_limb(st, [Vector3(0, 0.1, 0.02), Vector3(0.02, 0.36, 0.04)], [0.1, 0.0], Color(0.95, 0.75, 0.2) if i % 2 == 0 else Color(0.3, 0.75, 0.9))
		elif kind == "chief":
			_limb(st, [Vector3(0, 0.03, 0.015), Vector3(0, 0.09, 0.015), Vector3(0, 0.15, 0.015)], [0.128, 0.122, 0.04], IRON)
			for s: float in [-1.0, 1.0]:
				_limb(st, [Vector3(s * 0.1, 0.07, 0.0), Vector3(s * 0.26, 0.1, 0.0), Vector3(s * 0.33, 0.24, -0.03), Vector3(s * 0.3, 0.38, -0.05)], [0.045, 0.038, 0.025, 0.0], BONE)
		elif i % 3 == 0:
			_limb(st, [Vector3(0, 0.04, 0.015), Vector3(0, 0.1, 0.015), Vector3(0, 0.17, 0.02), Vector3(0, 0.27, 0.03)], [0.122, 0.112, 0.05, 0.0], IRON)
		elif i % 3 == 1:  # a stiff crest
			for k in 5:
				var a := -0.5 + k * 0.42
				var d := Vector3(0, cos(a), sin(a))
				_limb(st, [Vector3(0, 0.02, 0.02) + d * 0.09, Vector3(0, 0.02, 0.02) + d * 0.2], [0.03, 0.0], RED)
		else:  # a topknot
			_limb(st, [Vector3(0, 0.1, 0.03), Vector3(0, 0.16, 0.05), Vector3(0, 0.15, 0.13), Vector3(0, 0.04, 0.17)], [0.03, 0.035, 0.03, 0.0], Color(0.06, 0.05, 0.05))
		_meshes[head] = _finish(st)
	_pin(n, "mixamorig_Head", _meshes[head], Vector3(0, 1.66, 0))
	if kind == "party":
		return
	var big := 1.3 if kind == "chief" else 1.0
	var chest := "chest_%s_%d" % [kind, i % 2]
	if not _meshes.has(chest):
		var st := _start()
		for s: float in ([-1.0, 1.0] if kind == "chief" or i % 2 == 0 else [1.0]):
			_limb(st, [Vector3(s * 0.1, 0.06, 0), Vector3(s * 0.2, 0.09, 0) * big, Vector3(s * 0.29, 0.0, 0) * big], [0.07, 0.11 * big, 0.06], IRON)
			for k in 3:
				_limb(st, [Vector3(s * (0.17 + k * 0.035), 0.14, (k - 1) * 0.06) * big, Vector3(s * (0.22 + k * 0.06), 0.3 - k * 0.04, (k - 1) * 0.09) * big], [0.022, 0.0], BONE)
		_limb(st, [Vector3(-0.17, 0.08, -0.12), Vector3(0.16, -0.22, -0.15)], [0.022, 0.022], LEATHER)
		_meshes[chest] = _finish(st)
	_pin(n, "mixamorig_Spine2", _meshes[chest], Vector3(0, 1.42, 0))
	var weapon := "weapon_%s_%d" % [kind, i % 3]
	if not _meshes.has(weapon):
		var st := _start()
		# Held in the right hand: in the body's rest pose the arm hangs to the side, so it points forward (-z).
		if kind == "chief" or i % 3 == 0:  # an axe, with two blades for the chief
			_limb(st, [Vector3(0, 0, 0.35), Vector3(0, 0, -0.75)], [0.022, 0.024], WOOD, big)
			for s: float in ([1.0, -1.0] if kind == "chief" else [1.0]):
				_blade(st, [Vector3(0, s * 0.02, -0.5), Vector3(0, s * 0.3, -0.38), Vector3(0, s * 0.36, -0.6), Vector3(0, s * 0.28, -0.82), Vector3(0, s * 0.02, -0.7)], big)
		elif i % 3 == 1:  # a spiked club
			_limb(st, [Vector3(0, 0, 0.2), Vector3(0, 0, -0.25), Vector3(0, 0, -0.6), Vector3(0, 0, -0.78)], [0.022, 0.03, 0.085, 0.06], WOOD)
			for k in 7:
				var d := Vector3(cos(k * 2.4), sin(k * 2.4), 0)
				var at := Vector3(0, 0, -0.45 - 0.045 * k)
				_limb(st, [at + d * 0.05, at + d * 0.15], [0.015, 0.0], IRON)
		else:  # a chopper
			_limb(st, [Vector3(0, 0, 0.12), Vector3(0, 0, -0.14)], [0.022, 0.022], LEATHER)
			_blade(st, [Vector3(0, -0.03, -0.12), Vector3(0, 0.05, -0.12), Vector3(0, 0.11, -0.6), Vector3(0, 0.02, -0.82), Vector3(0, -0.05, -0.6)], 1.0)
		_meshes[weapon] = _finish(st)
	_pin(n, "mixamorig_RightHand", _meshes[weapon], Vector3.INF)


# --- Little shapes ------------------------------------------------------------------------------------

static func _start() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _limb(st: SurfaceTool, points: Array, radii: Array, color: Color, size: float = 1.0) -> void:
	st.set_color(color)
	WorldLook._limb(st, points.map(func(p: Vector3) -> Vector3: return p * size), radii.map(func(r: float) -> float: return r * size), 7, false)


## A flat piece of iron, 1.5 cm thick, seen from both sides.
static func _blade(st: SurfaceTool, edge: Array, size: float) -> void:
	st.set_color(IRON.lightened(0.18))
	for x: float in [-0.0075, 0.0075]:
		for i in range(1, edge.size() - 1):
			var t := [edge[0], edge[i], edge[i + 1]]
			if x > 0.0:
				t.reverse()
			for p: Vector3 in t:
				st.add_vertex(p * size + Vector3(x, 0, 0))


static func _finish(st: SurfaceTool) -> Mesh:
	st.index()
	st.generate_normals()
	return st.commit()


static func _horn(a: Vector3, b: Vector3, r: float, color: Color) -> Mesh:
	var st := _start()
	_limb(st, [a, b], [r, 0.0], color)
	return _finish(st)


static func paint() -> StandardMaterial3D:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
		_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		_paint.roughness = 0.8
	return _paint


static func _add(parent: Node3D, mesh: Mesh) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = paint()
	parent.add_child(mi)


## Fixes a mesh to a bone: `at` is where its middle sits when the body stands still (feet at 0); INF: in the hand.
static func _pin(n: NPC, bone: String, mesh: Mesh, at: Vector3) -> void:
	var sk := n.model.skeleton
	if sk == null or sk.find_bone(bone) < 0:
		return
	var hold := BoneAttachment3D.new()
	hold.bone_name = bone
	sk.add_child(hold)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = paint()
	hold.add_child(mi)
	var to_model := n.model.global_transform.affine_inverse() * sk.global_transform
	var rest := to_model * sk.get_bone_global_rest(sk.find_bone(bone))
	if at == Vector3.INF:  # from the wrist into the palm
		var elbow := (to_model * sk.get_bone_global_rest(sk.find_bone("mixamorig_RightForeArm"))).origin
		at = rest.origin + (rest.origin - elbow).normalized() * 0.08
	mi.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, at)
	mi.layers = n.model.body_mesh().layers
