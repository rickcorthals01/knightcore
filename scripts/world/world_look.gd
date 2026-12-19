class_name WorldLook
extends RefCounted
## The smooth world style (GDD §30), shared by every place that has it: materials, ground with
## roads, trees, grass, arched windows and crooked roofs.

const TEX := "res://assets/textures/world/%s.png"
const GROUND := preload("res://assets/shaders/world_ground.gdshader")
const MAX_LINES := 48

static var _materials: Dictionary = {}
static var _leaves: Dictionary = {}
static var _trees: Array = []
static var _tuft_mesh: Mesh
static var _glass: StandardMaterial3D


# --- Materials ---

## A smooth material; `tile` is how many metres one texture covers. `world`: the texture lies on the
## world instead of the thing (for things that get merged, and floors that meet).
static func material(file: String, tile: float = 2.5, tint: Color = Color.WHITE, world: bool = false) -> StandardMaterial3D:
	var key := "%s%s%s%s" % [file, tile, tint, world]
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(TEX % file)
		m.albedo_color = tint
		m.uv1_triplanar = true
		m.uv1_world_triplanar = world
		m.uv1_triplanar_sharpness = 8.0
		m.uv1_scale = Vector3.ONE / tile
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.roughness = 1.0
		m.metallic_specular = 0.1
		_materials[key] = m
	return _materials[key]


## The same, for meshes with their own UVs (roofs).
static func uv_material(file: String, tint: Color) -> StandardMaterial3D:
	var key := "uv%s%s" % [file, tint]
	if not _materials.has(key):
		var m := material(file, 1.0, tint).duplicate() as StandardMaterial3D
		m.uv1_triplanar = false
		m.uv1_scale = Vector3.ONE
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials[key] = m
	return _materials[key]


## Cut-out leaves, grass or flowers.
static func leaf_material(tint: Color, glow: float = 0.0, file: String = "leaves") -> StandardMaterial3D:
	var key := "%s%s%s" % [file, tint, glow]
	if not _leaves.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(TEX % file)
		m.albedo_color = tint
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		m.roughness = 1.0
		m.metallic_specular = 0.1
		if glow > 0.0:
			m.emission_enabled = true
			m.emission_texture = m.albedo_texture
			m.emission = tint
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.emission_energy_multiplier = glow
		_leaves[key] = m
	return _leaves[key]


## Window glass: warm from the Evening until Sunrise, dark blue by day.
static func glass() -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glass.set_meta("merge_shared", true)
		Clock.stage_changed.connect(func(_s: int) -> void: _light_glass())
		_light_glass()
	return _glass


static func _light_glass() -> void:
	_glass.albedo_color = Color(1.0, 0.78, 0.36) if int(Clock.stage) in StreetLamp.ON_STAGES else Color(0.22, 0.3, 0.38)


# --- Ground ---

## Grass with stone or dirt roads. lines: [from, to, width, dirt?] in the mesh's own x/z.
static func ground_material(lines: Array, grass_tint: Color = Color.WHITE, stone_tint: Color = Color.WHITE) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = GROUND
	m.set_shader_parameter("grass_tex", load(TEX % "grass"))
	m.set_shader_parameter("path_tex", load(TEX % "cobble"))
	m.set_shader_parameter("dirt_tex", load(TEX % "dirt"))
	var at: PackedVector4Array = []
	var kind: PackedVector2Array = []
	for l: Array in lines.slice(0, MAX_LINES):
		at.append(Vector4(l[0].x, l[0].y, l[1].x, l[1].y))
		kind.append(Vector2(l[2], 1.0 if l[3] else 0.0))
	m.set_shader_parameter("line_count", at.size())
	at.resize(MAX_LINES)
	kind.resize(MAX_LINES)
	m.set_shader_parameter("lines", at)
	m.set_shader_parameter("kinds", kind)
	m.set_shader_parameter("grass_tint", Vector3(grass_tint.r, grass_tint.g, grass_tint.b))
	m.set_shader_parameter("stone_tint", Vector3(stone_tint.r, stone_tint.g, stone_tint.b))
	return m


# --- Trees and plants ---

## Three kinds of old tree: [trunk, crown] meshes, about 9 m tall at scale 1.
static func trees() -> Array:
	if _trees.is_empty():
		for v in 3:
			_trees.append([_trunk(v), _crown(v)])
	return _trees


## A thick trunk that flares into roots, with a few bent branches.
static func _trunk(variant: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + variant
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lean := Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
	_limb(st, [Vector3(0, -0.4, 0), Vector3(0, 0.4, 0), lean * 0.2 + Vector3(0, 1.4, 0), lean * 0.7 + Vector3(0, 4.0, 0), lean + Vector3(0, 7.5, 0)], [1.5, 1.0, 0.68, 0.55, 0.0], 12, true)
	for i in 4:
		var a := TAU * (i + rng.randf_range(-0.25, 0.25)) / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		var y := rng.randf_range(3.6, 5.4)
		_limb(st, [lean * y / 7.5 + Vector3(0, y, 0), lean + Vector3(0, y + 0.7, 0) + d * 1.4, lean + Vector3(0, y + 1.9, 0) + d * 3.0], [0.34, 0.24, 0.0], 6, false)
	st.index()
	st.generate_normals()
	return st.commit()


static func _limb(st: SurfaceTool, points: Array, radii: Array, sides: int, roots: bool) -> void:
	for s in points.size() - 1:
		var ring := func(k: int, i: int) -> Vector3:
			var dir: Vector3 = (points[mini(k + 1, points.size() - 1)] - points[maxi(k - 1, 0)]).normalized()
			var right := dir.cross(Vector3(0.3, 0.1, 1.0)).normalized()
			var fwd := right.cross(dir)
			var a := TAU * (i % sides) / sides
			var r: float = radii[k] * (1.0 + (0.3 if k < 2 else 0.08) * sin(a * 4.0 + 1.0) if roots else 1.0)
			return points[k] + (right * cos(a) + fwd * sin(a)) * r
		for i in sides:
			var a: Vector3 = ring.call(s, i)
			var b: Vector3 = ring.call(s, i + 1)
			var c: Vector3 = ring.call(s + 1, i)
			var d: Vector3 = ring.call(s + 1, i + 1)
			# Godot draws the side whose corners run clockwise, so a, c, b must turn away from the outside (tree_shots checks it).
			var out: Vector3 = (a + b + c + d) * 0.25 - (points[s] + points[s + 1]) * 0.5
			var flip: bool = (c - a).cross(b - a).dot(out) > 0.0
			for v: Vector3 in ([a, b, c, b, d, c] if flip else [a, c, b, b, c, d]):
				st.add_vertex(v)


## The crown: cards with leaves, lit as one round shape.
static func _crown(variant: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 200 + variant
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle := Vector3(0, 6.6, 0)
	for i in 30:
		var a := TAU * i * 0.618
		var out := rng.randf_range(0.6, 3.4)
		var at := middle + Vector3(cos(a) * out, rng.randf_range(-1.5, 2.2) - out * 0.15, sin(a) * out)
		# Three cards through each other, so a clump has leaves from every side.
		var half := rng.randf_range(1.15, 1.75)
		var spin := rng.randf() * TAU
		card(st, at, half, Vector3(rng.randf_range(-0.3, 0.3), spin, 0), middle)
		card(st, at, half, Vector3(rng.randf_range(-0.3, 0.3), spin + PI * 0.5, 0), middle)
		card(st, at, half, Vector3(-PI * 0.5 + rng.randf_range(-0.3, 0.3), spin, 0), middle)
	return st.commit()


## A square picture at `at`, lit as if it's part of a ball round `middle`.
static func card(st: SurfaceTool, at: Vector3, half: float, turn: Vector3, middle: Vector3) -> void:
	var b := Basis.from_euler(turn) * half
	var corners := [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]
	for k: int in [0, 1, 2, 0, 2, 3]:
		var c: Vector2 = corners[k]
		var p := at + b.x * c.x + b.y * c.y
		st.set_uv(Vector2(c.x * 0.5 + 0.5, 0.5 - c.y * 0.5))
		st.set_normal(((p - middle).normalized() + Vector3(0, 0.6, 0)).normalized())
		st.add_vertex(p)


## Three crossed cards standing on the ground, 1 m tall at scale 1.
static func tuft_mesh() -> Mesh:
	if _tuft_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 3:
			card(st, Vector3(0, 0.5, 0), 0.5, Vector3(0, PI * k / 3.0, 0), Vector3(0, -3, 0))
		_tuft_mesh = st.commit()
	return _tuft_mesh


## Plants trees (with solid trunks) in patches, so what's off screen isn't drawn.
static func plant(parent: Node3D, at: Array, bark: Material, leaves: Array, patch: float = 60.0) -> void:
	var groups: Dictionary = {}
	var body := StaticBody3D.new()
	body.name = "Trunks"
	for i in at.size():
		var t: Transform3D = at[i]
		var key := Vector3i(floori(t.origin.x / patch), floori(t.origin.z / patch), i % 3)
		if not groups.has(key):
			groups[key] = []
		groups[key].append(t)
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.75 * t.basis.get_scale().x
		shape.height = 4.0
		col.shape = shape
		col.position = t.origin + Vector3(0, 2.0, 0)
		body.add_child(col)
	parent.add_child(body)
	for key: Vector3i in groups:
		for part in 2:
			many(parent, trees()[key.z][part], groups[key], bark if part == 0 else leaves[(key.x + key.y * 2 + key.z) % leaves.size()])


static func many(parent: Node3D, mesh: Mesh, at: Array, mat: Material, shadows: bool = true, see: float = 0.0) -> MultiMeshInstance3D:
	if at.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	var mmi := MultiMeshInstance3D.new()
	# The instances sit round their own middle, so distances are measured from there.
	var mid := Vector3.ZERO
	for t: Transform3D in at:
		mid += t.origin / at.size()
	for i in at.size():
		var t: Transform3D = at[i]
		t.origin -= mid
		mm.set_instance_transform(i, t)
	mmi.position = mid
	mmi.multimesh = mm
	mmi.material_override = mat
	if see > 0.0:
		mmi.visibility_range_end = see
		mmi.visibility_range_end_margin = 8.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	if not shadows:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	return mmi


# --- Houses ---

static func slab(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func mesh(parent: Node3D, m: Mesh, at: Vector3, mat: Material, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = at
	mi.rotation = turn
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## Gives a box its smooth material; its collision stays.
static func dress(body: Node, file: String, tile: float, tint: Color = Color.WHITE) -> void:
	for c in body.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).material_override = material(file, tile, tint)


## An arched window, facing its own -z.
static func window(parent: Node3D, at: Vector3, yaw: float, size: float = 1.0, edge: Material = null) -> void:
	var w := Node3D.new()
	parent.add_child(w)
	w.position = at
	w.rotation.y = yaw
	w.scale = Vector3(size, size, 1.0)
	var round_top := CylinderMesh.new()
	round_top.top_radius = 0.45
	round_top.bottom_radius = 0.45
	round_top.height = 0.08
	round_top.radial_segments = 16
	var frame_top := round_top.duplicate() as CylinderMesh
	frame_top.top_radius = 0.58
	frame_top.bottom_radius = 0.58
	frame_top.height = 0.05
	var lead := material("rock", 1.0, Color(0.16, 0.14, 0.16))
	if edge == null:
		edge = material("rock", 1.2, Color(0.6, 0.6, 0.68))
	var flat := Vector3(PI * 0.5, 0, 0)
	mesh(w, slab(Vector3(1.16, 1.0, 0.05)), Vector3(0, -0.05, 0), edge)
	mesh(w, frame_top, Vector3(0, 0.45, 0), edge, flat)
	mesh(w, slab(Vector3(0.9, 0.9, 0.08)), Vector3.ZERO, glass())
	mesh(w, round_top, Vector3(0, 0.45, 0), glass(), flat)
	mesh(w, slab(Vector3(0.06, 1.35, 0.12)), Vector3(0, 0.22, 0), lead)
	mesh(w, slab(Vector3(0.9, 0.06, 0.12)), Vector3(0, 0.35, 0), lead)
	mesh(w, slab(Vector3(1.3, 0.12, 0.2)), Vector3(0, -0.55, 0), edge)


## A steep roof that curves out at the eaves, with a tip that sticks out and up at both ends, and
## the walls under it. Sits on top of a building of `size` (x, z) at height y; the tips face ±z.
static func crooked_roof(parent: Node3D, size: Vector2, y: float, tall: float, roof: Material, wall: Material, wood: Material, seed_: int = 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var half := size.x * 0.5 + 0.75
	var sway := rng.randf_range(-0.25, 0.25)  # the ridge is never quite straight
	var across := 7
	var along := 8
	# Height of the roof at t (0 ridge, 1 eaves) and how far it has come out.
	var high := func(t: float) -> float: return tall * pow(1.0 - t, 1.45) - 0.1
	var point := func(side: float, t: float, k: float) -> Vector3:  # k -1..1 along the ridge
		var reach := size.y * 0.5 + lerpf(1.25, 0.55, t)
		var lift := (1.0 - t) * (k * k * k * k * 0.55 - 0.12 * (1.0 - k * k))
		return Vector3(side * t * half + sway * (1.0 - t) * k, y + high.call(t) + lift, k * reach)
	var slope := Vector2(half, tall).length()
	for side: float in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in across:
			for j in along:
				var t0 := float(i) / across
				var t1 := float(i + 1) / across
				var k0 := -1.0 + 2.0 * j / along
				var k1 := -1.0 + 2.0 * (j + 1) / along
				var c := [[t0, k0], [t0, k1], [t1, k1], [t1, k0]]
				# (Clockwise seen from above is the side Godot draws and lights.)
				var p0: Vector3 = point.call(side, t0, k0)
				var p1: Vector3 = point.call(side, t0, k1)
				var p2: Vector3 = point.call(side, t1, k1)
				var down := (p1 - p0).cross(p2 - p0).y < 0.0
				for n: int in ([0, 1, 2, 0, 2, 3] if down else [0, 2, 1, 0, 3, 2]):
					st.set_uv(Vector2(c[n][1] * (size.y * 0.5 + 0.8) / 2.4, c[n][0] * slope / 2.4))
					st.add_vertex(point.call(side, c[n][0], c[n][1]))
		st.index()
		st.generate_normals()
		mesh(parent, st.commit(), Vector3.ZERO, roof)
		# Boards along the front and back edge.
		for k: float in [-1.0, 1.0]:
			for i in across:
				var a: Vector3 = point.call(side, float(i) / across, k)
				var b: Vector3 = point.call(side, float(i + 1) / across, k)
				var board := mesh(parent, slab(Vector3(0.1, 0.34, a.distance_to(b) + 0.08)), (a + b) * 0.5 + Vector3(0, -0.08, 0), wood)
				board.basis = Basis.looking_at(b - a, Vector3(0, 0, 1)) * Basis(Vector3(0, 0, 1), PI * 0.5)
	# The wall between the roof and the house, front and back.
	for k: float in [-1.0, 1.0]:
		var z := k * (size.y * 0.5 - 0.02)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side: float in [-1.0, 1.0]:
			for i in across:
				var t0 := float(i) / across
				var t1 := float(i + 1) / across
				var top0 := Vector3(side * t0 * half, y + high.call(t0) - 0.05, z)
				var top1 := Vector3(side * t1 * half, y + high.call(t1) - 0.05, z)
				var low0 := Vector3(top0.x, y - 0.2, z)
				var low1 := Vector3(top1.x, y - 0.2, z)
				if absf(top1.x) > size.x * 0.5 + 0.3:
					continue
				var front := (top0 - low0).cross(top1 - low0).z * k < 0.0
				for v: Vector3 in ([low0, top0, top1, low0, top1, low1] if front else [low0, top1, top0, low0, low1, top1]):
					st.set_normal(Vector3(0, 0, k))
					st.add_vertex(v)
		mesh(parent, st.commit(), Vector3.ZERO, wall)
