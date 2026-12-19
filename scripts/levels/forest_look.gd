class_name ForestLook
extends Node3D
## The Black Forest along the road to the City (GDD §30), after your two forest pictures: tall
## reddish trunks under layers of leaves, moss, ferns, trodden paths, ponds with stepping stones,
## old stumps, light falling through the trees and fireflies. RoadRegion builds it and says where
## things are; this says what they look like and sets the mood (DayNight.forest).

const POND := preload("res://assets/shaders/pond.gdshader")

static var _kit: Dictionary = {}
static var _shaft_material: ShaderMaterial
static var _pond_material: ShaderMaterial

var _flies: GPUParticles3D


# --- Meshes ---------------------------------------------------------------------------------------

## Three tall trees: [trunk, leaves], about 18 m at scale 1.
static func trees() -> Array:
	if not _kit.has("trees"):
		var out: Array = []
		for v in 3:
			var rng := RandomNumberGenerator.new()
			rng.seed = 300 + v
			var lean := Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8))
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			WorldLook._limb(st, [Vector3(0, -0.6, 0), Vector3(0, 0.35, 0), lean * 0.08 + Vector3(0, 1.6, 0), lean * 0.5 + Vector3(0, 8.0, 0), lean + Vector3(0, 17.0, 0)],
				[1.75, 1.25, 0.85, 0.66, 0.0], 12, true)
			for i in 6:
				var a := TAU * (i * 0.618 + rng.randf() * 0.1)
				var d := Vector3(cos(a), 0, sin(a))
				var y := 6.2 + i * 1.5
				var root := lean * (y / 17.0) + Vector3(0, y, 0)
				WorldLook._limb(st, [root, root + d * 1.8 + Vector3(0, 0.5, 0), root + d * 3.8 + Vector3(0, 0.4, 0)], [0.26, 0.17, 0.0], 5, false)
			st.index()
			st.generate_normals()
			out.append([st.commit(), _layers(rng, lean)])
		_kit.trees = out
	return _kit.trees


## Flat layers of leaves that droop outwards: a ceiling from below, a shelf from the side.
static func _layers(rng: RandomNumberGenerator, lean: Vector3) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer: Array in [[7.0, 3.9, 6], [9.6, 3.9, 6], [12.2, 3.1, 5], [14.8, 2.0, 4], [17.0, 0.4, 2]]:  # height, how far out, clumps
		var y: float = layer[0]
		var middle := lean * (y / 17.0) + Vector3(0, y - 2.5, 0)
		var start := rng.randf() * TAU
		for i: int in layer[2]:
			var a := start + TAU * i / float(layer[2]) + rng.randf_range(-0.25, 0.25)
			var out := float(layer[1]) * rng.randf_range(0.55, 1.05)
			var at := lean * (y / 17.0) + Vector3(cos(a) * out, y + rng.randf_range(-0.5, 0.5) - out * 0.12, sin(a) * out)
			var half := rng.randf_range(1.9, 2.7)
			var yaw := PI * 0.5 - a  # turned so it can tip away from the trunk
			WorldLook.card(st, at, half, Vector3(-PI * 0.5 + rng.randf_range(0.2, 0.45), yaw, 0), middle)
			WorldLook.card(st, at + Vector3(0, 0.5, 0), half * 0.8, Vector3(-PI * 0.5 - rng.randf_range(0.0, 0.3), yaw + 0.8, 0), middle)
			WorldLook.card(st, at + Vector3(0, 0.1, 0), half * 0.7, Vector3(rng.randf_range(-0.2, 0.2), yaw, 0), middle)
	return st.commit()


## A fern: fronds that rise and bend over, about 1 m tall at scale 1.
static func fern() -> Mesh:
	if not _kit.has("fern"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rng := RandomNumberGenerator.new()
		rng.seed = 320
		for i in 9:
			var a := TAU * (i + rng.randf_range(-0.2, 0.2)) / 9.0
			var d := Vector3(cos(a), 0, sin(a))
			var w := d.cross(Vector3.UP) * 0.2
			var tall := rng.randf_range(0.7, 1.05)
			var far := rng.randf_range(0.95, 1.35)
			var point := func(t: float) -> Vector3: return d * far * t + Vector3(0, tall * sin(t * 2.3) * 1.05, 0)
			for k in 4:
				var t0 := k / 4.0
				var t1 := (k + 1) / 4.0
				var p0: Vector3 = point.call(t0)
				var p1: Vector3 = point.call(t1)
				for c: Array in [[p0, -1.0, t0], [p1, -1.0, t1], [p1, 1.0, t1], [p0, -1.0, t0], [p1, 1.0, t1], [p0, 1.0, t0]]:
					st.set_uv(Vector2(0.5 + 0.5 * c[1], 1.0 - c[2]))
					st.set_normal((Vector3.UP + d * 0.4).normalized())
					st.add_vertex(c[0] + w * c[1])
		_kit.fern = st.commit()
	return _kit.fern


## A low bush, about 1.3 m tall at scale 1.
static func bush() -> Mesh:
	if not _kit.has("bush"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rng := RandomNumberGenerator.new()
		rng.seed = 321
		for i in 7:
			var a := TAU * i * 0.618
			var at := Vector3(cos(a) * 0.55, 0.45 + 0.35 * rng.randf(), sin(a) * 0.55) if i > 0 else Vector3(0, 0.85, 0)
			for k in 3:
				WorldLook.card(st, at, 0.62, Vector3(rng.randf_range(-0.4, 0.4), PI * k / 3.0 + a, 0), Vector3(0, -0.3, 0))
		_kit.bush = st.commit()
	return _kit.bush


## Three boulders with flat sides, about 1 m across at scale 1: [mesh, corner points].
static func boulders() -> Array:
	if not _kit.has("boulders"):
		var out: Array = []
		for v in 3:
			var rng := RandomNumberGenerator.new()
			rng.seed = 330 + v
			var corners: PackedVector3Array = []
			for i in 15:
				var y := 1.0 - 2.0 * (i + 0.5) / 15.0
				var a := i * 2.39996 + rng.randf() * 0.5
				var r := sqrt(1.0 - y * y)
				corners.append(Vector3(cos(a) * r, y * 0.72, sin(a) * r) * rng.randf_range(0.42, 0.56))
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for p: Vector3 in _hull(corners):
				st.add_vertex(p)
			st.generate_normals()
			out.append([st.commit(), corners])
		_kit.boulders = out
	return _kit.boulders


## The triangles round a handful of points (every three points with all the others behind them).
static func _hull(p: PackedVector3Array) -> PackedVector3Array:
	var out: PackedVector3Array = []
	for a in p.size():
		for b in range(a + 1, p.size()):
			for c in range(b + 1, p.size()):
				var n := (p[b] - p[a]).cross(p[c] - p[a])
				var front := 0
				var back := 0
				for k in p.size():
					if k != a and k != b and k != c:
						if n.dot(p[k] - p[a]) > 0.0:
							front += 1
						else:
							back += 1
				if front == 0:  # n points out; Godot draws the clockwise side
					out.append_array(PackedVector3Array([p[a], p[c], p[b]]))
				elif back == 0:
					out.append_array(PackedVector3Array([p[a], p[b], p[c]]))
	return out


# --- Things to put down ---------------------------------------------------------------------------

func _solid(at: Transform3D, shape: Shape3D) -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	body.transform = at
	add_child(body)


func boulder(at: Vector3, size: Vector3, turn: float, kind: int) -> void:
	var b: Array = boulders()[absi(kind) % 3]
	var mi := WorldLook.mesh(self, b[0], at, WorldLook.material("boulder", 1.6), Vector3(0, turn, 0))
	mi.scale = size
	mi.visibility_range_end = 320.0
	var points: PackedVector3Array = []
	for p: Vector3 in b[1]:
		points.append(p * size)
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	_solid(Transform3D(Basis(Vector3.UP, turn), at), shape)


## An old sawn stump, hollowed a little, with its rings showing.
func stump(at: Vector3, size: float, turn: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	WorldLook._limb(st, [Vector3(0, -0.4, 0), Vector3(0, 0.25, 0), Vector3(0, 0.8, 0), Vector3(0, 1.35, 0)], [1.65, 1.2, 0.98, 0.95], 11, true)
	st.index()
	st.generate_normals()
	var holder := Node3D.new()
	holder.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at)
	add_child(holder)
	WorldLook.mesh(holder, st.commit(), Vector3.ZERO, WorldLook.material("redwood", 1.7, Color(1.25, 1.15, 0.95)))
	# The rim: light wood all the way round, dropping to the rings inside.
	var rim := SurfaceTool.new()
	rim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 11:
		var a0 := TAU * i / 11.0
		var a1 := TAU * (i + 1) / 11.0
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var lift0 := 1.35 + 0.1 * sin(a0 * 3.0) + (0.32 if i == 4 else 0.0)
		var lift1 := 1.35 + 0.1 * sin(a1 * 3.0) + (0.32 if i == 3 else 0.0)
		var o0 := d0 * 1.02 + Vector3(0, lift0, 0)
		var o1 := d1 * 1.02 + Vector3(0, lift1, 0)
		var i0 := d0 * 0.8 + Vector3(0, lift0 - 0.03, 0)
		var i1 := d1 * 0.8 + Vector3(0, lift1 - 0.03, 0)
		var low0 := d0 * 0.78 + Vector3(0, 1.12, 0)
		var low1 := d1 * 0.78 + Vector3(0, 1.12, 0)
		for quad: Array in [[o0, o1, i1, i0], [i0, i1, low1, low0], [d0 * 0.98 + Vector3(0, 1.2, 0), d1 * 0.98 + Vector3(0, 1.2, 0), o1, o0]]:
			for k: int in [0, 1, 2, 0, 2, 3]:
				rim.add_vertex(quad[k])
		for p: Vector3 in [Vector3(0, 1.12, 0), low0, low1]:
			top.set_uv(Vector2(0.5 + p.x / 1.75, 0.5 + p.z / 1.75))
			top.set_normal(Vector3.UP)
			top.add_vertex(p)
	rim.generate_normals()
	var wood := WorldLook.material("redwood", 1.2, Color(1.9, 1.75, 1.4)).duplicate() as StandardMaterial3D
	wood.cull_mode = BaseMaterial3D.CULL_DISABLED
	WorldLook.mesh(holder, rim.commit(), Vector3.ZERO, wood).add_to_group("no_merge")
	WorldLook.mesh(holder, top.commit(), Vector3.ZERO, WorldLook.uv_material("rings", Color(1, 1, 1))).add_to_group("no_merge")
	var shape := CylinderShape3D.new()
	shape.radius = 1.05 * size
	shape.height = 1.4 * size
	_solid(Transform3D(Basis.IDENTITY, at + Vector3(0, 0.6 * size, 0)), shape)


## A fallen tree from a (its torn roots) to b. Built standing up and then laid down, so its bark runs along it.
func fallen(a: Vector3, b: Vector3, radius: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var long := a.distance_to(b)
	WorldLook._limb(st, [Vector3(0, -0.1, 0), Vector3(0, 0.5, 0), Vector3(0, long * 0.5, 0), Vector3(0, long, 0), Vector3(0, long + 0.05, 0)], [radius * 1.35, radius * 1.1, radius, radius * 0.85, 0.0], 10, true)
	for i in 6:
		var t := TAU * i / 6.0 + 0.4
		var out := Vector3(cos(t), 0, sin(t))
		WorldLook._limb(st, [out * radius * 0.6 + Vector3(0, 0.2, 0), out * radius * 1.7 - Vector3(0, radius * 0.7, 0), out * radius * 2.6 - Vector3(0, radius, 0)],
			[radius * 0.3, radius * 0.16, 0.0], 5, false)
	WorldLook._limb(st, [Vector3(0, long * 0.62, 0), Vector3(radius * 1.7, long * 0.62 + radius * 1.6, 0)], [radius * 0.35, radius * 0.2], 6, false)
	st.index()
	st.generate_normals()
	var up := Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	var mi := WorldLook.mesh(self, st.commit(), a, WorldLook.material("redwood", 1.7, Color(1.1, 1.0, 0.85)))
	mi.basis = up
	mi.add_to_group("no_merge")  # (its texture lies on the tree, not on the world)
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = long
	_solid(Transform3D(up, (a + b) * 0.5), shape)


## The water of a pond (its bed is part of the land).
func pond(at: Vector3, radius: float, water: Material = null) -> void:
	if _pond_material == null:
		_pond_material = ShaderMaterial.new()
		_pond_material.shader = POND
		_pond_material.set_shader_parameter("pond_tex", load(WorldLook.TEX % "pond"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 28:
		for k: float in [-1.0, float(i), i + 1.0]:
			var a := TAU * k / 28.0
			st.set_uv(Vector2(0, 0.0 if k < 0.0 else 1.0))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3.ZERO if k < 0.0 else Vector3(cos(a), 0, sin(a)) * radius)
	var mi := WorldLook.mesh(self, st.commit(), at, water if water else _pond_material)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A slanting beam of light through the leaves.
func shaft(at: Vector3, width: float, tall: float = 13.0, light: Material = null) -> MeshInstance3D:
	if _shaft_material == null:
		_shaft_material = ShaderMaterial.new()
		_shaft_material.shader = preload("res://assets/shaders/light_beam.gdshader")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slant := Vector3(-tall * 0.3, 0, tall * 0.12)
	for k in 3:
		var w := Vector3.RIGHT.rotated(Vector3.UP, PI * k / 3.0) * width
		st.set_normal(w.cross(slant + Vector3(0, tall, 0)).normalized())
		for i in 5:  # (in pieces, because it gets narrower towards the top; the shader fades the edges)
			var lo := i / 5.0
			var hi := (i + 1) / 5.0
			for c: Vector2 in [Vector2(-1, hi), Vector2(1, hi), Vector2(1, lo), Vector2(-1, hi), Vector2(1, lo), Vector2(-1, lo)]:
				st.set_uv(c)
				st.add_vertex((slant + Vector3(0, tall, 0)) * c.y + w * c.x * (1.0 - 0.4 * c.y))
	var mi := WorldLook.mesh(self, st.commit(), at, light if light else _shaft_material)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 130.0
	return mi


## Ferns, bushes and grass: each list holds Transform3Ds.
func undergrowth(ferns: Array, bushes: Array, grass: Array) -> void:
	for kind: Array in [[ferns, fern(), WorldLook.leaf_material(Color(0.85, 1.0, 0.8), 0.0, "fern"), 70.0],
			[bushes, bush(), WorldLook.leaf_material(Color(1.3, 1.5, 1.2), 0.0, "canopy"), 95.0],
			[grass, WorldLook.tuft_mesh(), WorldLook.leaf_material(Color(0.6, 0.8, 0.45), 0.0, "tuft"), 45.0]]:
		var cells: Dictionary = {}
		for t: Transform3D in kind[0]:
			var key := Vector2i(floori(t.origin.x / 30.0), floori(t.origin.z / 30.0))
			if not cells.has(key):
				cells[key] = []
			cells[key].append(t)
		for key: Vector2i in cells:
			var mmi := WorldLook.many(self, kind[1], cells[key], kind[2], false, kind[3])
			if kind[0] == bushes and mmi:
				mmi.add_to_group("bushes")  # you can hit them (Bushes)


## Plants the tall trees (solid trunks) in patches.
func plant(at: Array) -> void:
	if at.is_empty():
		return
	var bark := WorldLook.material("redwood", 2.1, Color(1.1, 1.05, 1.0))
	var tints := [Color(1.7, 1.8, 1.6), Color(1.45, 1.7, 1.45), Color(1.8, 1.8, 1.35)]
	var groups: Dictionary = {}
	var body := StaticBody3D.new()
	body.name = "Trunks"
	for i in at.size():
		var t: Transform3D = at[i]
		var key := Vector3i(floori(t.origin.x / 60.0), floori(t.origin.z / 60.0), i % 3)
		if not groups.has(key):
			groups[key] = []
		groups[key].append(t)
		var shape := CylinderShape3D.new()
		shape.radius = 0.95 * t.basis.get_scale().x
		shape.height = 6.0
		var col := CollisionShape3D.new()
		col.shape = shape
		col.position = t.origin + Vector3(0, 2.6, 0)
		body.add_child(col)
	add_child(body)
	for key: Vector3i in groups:
		WorldLook.many(self, trees()[key.z][0], groups[key], bark, true, 330.0)
		WorldLook.many(self, trees()[key.z][1], groups[key], WorldLook.leaf_material(tints[absi(key.x + key.y * 2 + key.z) % 3], 0.0, "canopy"), true, 420.0)


# --- The mood ---------------------------------------------------------------------------------------

func _ready() -> void:
	_flies = GPUParticles3D.new()
	_flies.name = "Fireflies"
	_flies.amount = 70
	_flies.lifetime = 7.0
	_flies.preprocess = 7.0
	_flies.local_coords = false
	_flies.visibility_aabb = AABB(Vector3(-30, -10, -30), Vector3(60, 20, 60))
	_flies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(20, 2.5, 20)
	p.gravity = Vector3.ZERO
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.45
	p.turbulence_enabled = true
	p.turbulence_noise_strength = 0.4
	p.turbulence_noise_scale = 4.0
	p.scale_min = 0.5
	p.scale_max = 1.3
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.5, 0.75, 1.0])
	fade.colors = PackedColorArray([Color(1, 0.9, 0.45, 0), Color(1, 0.9, 0.45, 1), Color(0.95, 1, 0.6, 0.35), Color(1, 0.9, 0.45, 1), Color(1, 0.9, 0.45, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	p.color_ramp = ramp
	_flies.process_material = p
	var quad := QuadMesh.new()
	quad.size = Vector2(0.08, 0.08)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.disable_fog = true
	var dot := GradientTexture2D.new()
	dot.gradient = Gradient.new()
	dot.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	dot.width = 32
	dot.height = 32
	m.albedo_texture = dot
	quad.material = m
	_flies.draw_pass_1 = quad
	_flies.emitting = false
	add_child(_flies)


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := cam.global_position
	var l := RoadPath.local_of(at)
	var here := RoadRegion.mix(l.x).x * smoothstep(70.0, 210.0, l.x) * (1.0 - smoothstep(RoadPath.HALF_WIDTH, RoadPath.HALF_WIDTH + 25.0, absf(l.y)))
	here = maxf(here, maxf(HuntersLodge.depth(at), maxf(DeepForest.depth(at), GoblinLand.depth(at))))
	if at.y < RoadPath.centre(l.x).y - 12.0:
		here = 0.0  # under the ground (the cottage's basement)
	DayNight.forest = here * (1.0 - DayNight.gloom)
	_flies.emitting = here > 0.3
	if _flies.emitting:
		_flies.global_position = at + Vector3(0, 0.6, 0)
	if _shaft_material:
		var beam := Color(0.62, 0.8, 0.58).lerp(Color(0.2, 0.28, 0.55), DayNight.night)
		_shaft_material.set_shader_parameter("tint", Vector3(beam.r, beam.g, beam.b))


func _exit_tree() -> void:
	if is_processing():
		DayNight.forest = 0.0
