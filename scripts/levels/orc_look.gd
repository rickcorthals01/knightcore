class_name OrcLook
extends Node3D
## What the Orc Camps look like (GDD §33.1), after your three pictures: tall leaning rocks in groups,
## round boulders, bare split trees, splintered stumps, reeds in strips and grey fog. OrcCamp says
## where things go; this makes them and sets the mood (DayNight.ash).

static var _kit: Dictionary = {}

var _flames: Array[MeshInstance3D] = []
var _ash: GPUParticles3D


# --- Meshes -------------------------------------------------------------------------------------------

## A round shape with bumps: `radii` from foot to top at `heights` (both at scale 1), leaning over.
static func _lump(seed_: int, heights: Array, radii: Array, sides: int, rough: float, lean: Vector3, sink: float = 0.0) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var bump := FastNoiseLite.new()
	bump.seed = seed_
	bump.frequency = 0.6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := float(heights[-1])
	for j in heights.size():
		for i in sides:
			var a := TAU * (i + 0.5 * (j % 2)) / sides
			var d := Vector3(cos(a), 0, sin(a))
			var r := float(radii[j]) * (1.0 + rough * bump.get_noise_3dv(d * 1.6 + Vector3(0, heights[j] * 0.7, seed_)) * 2.0)
			st.add_vertex(d * r + lean * pow(maxf(heights[j], 0.0) / top, 1.4) + Vector3(0, heights[j] - sink, 0))
	st.add_vertex(lean + Vector3(0, top - sink + float(radii[-1]) * 0.35, 0))
	for j in heights.size() - 1:
		for i in sides:
			var a := j * sides + i
			var b := j * sides + (i + 1) % sides
			var c := a + sides
			var d := b + sides
			for k: int in ([a, c, b, b, c, d] if j % 2 == 0 else [a, d, b, a, c, d]):
				st.add_index(k)
	var last := (heights.size() - 1) * sides
	for i in sides:
		for k: int in [last + i, heights.size() * sides, last + (i + 1) % sides]:
			st.add_index(k)
	st.generate_normals()
	return st.commit()


## Four tall pointed rocks, about 10 m at scale 1.
static func spires() -> Array:
	if not _kit.has("spires"):
		_kit.spires = [
			_lump(11, [-1.5, 0.5, 2.2, 4.0, 5.8, 7.4, 8.8, 9.8], [2.5, 2.3, 2.0, 1.75, 1.4, 1.05, 0.75, 0.42], 9, 0.28, Vector3(0.7, 0, 0.2)),
			_lump(12, [-1.5, 0.4, 2.0, 3.6, 5.2, 6.4, 7.2], [2.9, 2.6, 2.2, 1.7, 1.15, 0.75, 0.4], 9, 0.3, Vector3(-0.5, 0, 0.5)),
			_lump(13, [-1.5, 0.6, 2.6, 5.0, 7.4, 9.6, 11.4, 12.4], [2.2, 2.1, 1.9, 1.6, 1.35, 1.0, 0.65, 0.32], 8, 0.26, Vector3(0.2, 0, -1.1)),
			_lump(14, [-1.2, 0.3, 1.6, 3.0, 4.2, 5.0], [1.9, 1.8, 1.5, 1.15, 0.8, 0.45], 8, 0.3, Vector3(-0.4, 0, -0.3)),
		]
	return _kit.spires


## Three round boulders, about 2 m across at scale 1.
static func rocks() -> Array:
	if not _kit.has("rocks"):
		_kit.rocks = []
		for v in 3:
			_kit.rocks.append(_lump(20 + v, [-0.7, -0.25, 0.2, 0.6, 0.95, 1.12], [0.85, 1.08, 1.12, 0.94, 0.6, 0.28], 10, 0.34, Vector3(0.1 * (v - 1), 0, 0.08)))
	return _kit.rocks


## Dead trees. 0 and 1: thick, split into two or three great arms. 2 and 3: tall and thin with bare branches.
static func dead_trees() -> Array:
	if not _kit.has("trees"):
		var out: Array = []
		for v in 4:
			var rng := RandomNumberGenerator.new()
			rng.seed = 40 + v
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			if v < 2:
				var fork := Vector3(0.15, 3.3 + v * 0.5, 0)
				WorldLook._limb(st, [Vector3(0, -0.7, 0), Vector3(0, 0.1, 0), Vector3(0.05, 1.1, 0), Vector3(0.1, 2.4, 0), fork, fork + Vector3(0, 0.5, 0)], [1.55, 1.1, 0.78, 0.72, 0.8, 0.3], 11, true)
				for arm: Array in ([[PI, 4.6, 3.2, 0.5], [0.1, 4.9, 3.9, 0.52], [1.9, 2.0, 2.6, 0.3]] if v == 0 else [[PI + 0.5, 3.6, 3.6, 0.46], [-0.4, 3.2, 4.4, 0.5], [1.5, 2.8, 2.2, 0.32], [-1.8, 1.6, 2.6, 0.26]]):
					var d := Vector3(cos(arm[0]), 0, sin(arm[0]))
					var r: float = arm[3]
					var tip: Vector3 = fork + d * arm[1] + Vector3(0, arm[2], 0)
					var mid: Vector3 = fork + d * float(arm[1]) * 0.45 + Vector3(0, arm[2] * 0.62, 0)
					WorldLook._limb(st, [fork - Vector3(0, 0.5, 0), fork + d * 0.55 + Vector3(0, 0.35, 0), mid, tip, tip + d * 0.06], [r * 1.1, r, r * 0.72, r * 0.5, 0.0], 8, true)
					for k in 2:
						var from := mid.lerp(tip, 0.25 + 0.45 * k)
						var e := d.rotated(Vector3.UP, rng.randf_range(0.6, 1.2) * (1.0 if k == 0 else -1.0))
						var far := rng.randf_range(0.9, 1.7)
						WorldLook._limb(st, [from, from + e * far * 0.5 + Vector3(0, far * 0.55, 0), from + e * far * 0.8 + Vector3(0, far * 1.3, 0)], [r * 0.36, r * 0.24, 0.0], 5, false)
			else:
				var tall := 9.5 if v == 2 else 7.0
				var lean := Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6))
				WorldLook._limb(st, [Vector3(0, -0.6, 0), Vector3(0, 0.2, 0), lean * 0.2 + Vector3(0, tall * 0.3, 0), lean * 0.6 + Vector3(0.1, tall * 0.65, 0), lean + Vector3(0, tall, 0), lean + Vector3(0.05, tall + 0.3, 0)], [0.75, 0.46, 0.33, 0.27, 0.15, 0.0], 8, true)
				for i in 6:
					var a := TAU * i * 0.382 + rng.randf() * 0.5
					var d := Vector3(cos(a), 0, sin(a))
					var y := tall * (0.34 + i * 0.1)
					var from := lean * (y / tall) + Vector3(0, y, 0)
					var far := rng.randf_range(1.5, 2.9) * (1.0 - i * 0.08)
					var elbow := from + d * far * 0.6 + Vector3(0, far * 0.3, 0)
					var tip := from + d * far + Vector3(0, far * rng.randf_range(0.8, 1.2), 0)
					WorldLook._limb(st, [from, elbow, tip], [0.15, 0.1, 0.0], 5, false)
					WorldLook._limb(st, [elbow, elbow + d.rotated(Vector3.UP, 0.9) * far * 0.4 + Vector3(0, far * 0.35, 0)], [0.07, 0.0], 4, false)
			st.index()
			st.generate_normals()
			out.append(st.commit())
		_kit.trees = out
	return _kit.trees


## Where a crow can sit in each of the thick trees (at scale 1).
const PERCHES := [[Vector3(-4.2, 6.5, 0.0), Vector3(4.9, 7.35, 0.4)], [Vector3(-2.9, 7.2, -1.6), Vector3(2.9, 8.1, -1.1)]]


## Hollow stumps: standing splinters of an old trunk, 1 to 4 m tall at scale 1.
static func stumps() -> Array:
	if not _kit.has("stumps"):
		var out: Array = []
		for v in 3:
			var rng := RandomNumberGenerator.new()
			rng.seed = 60 + v
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var n := 11
			var r: float = [0.62, 0.8, 0.5][v]
			var tops: Array = []
			for i in n:
				tops.append(([2.0, 3.4, 1.1][v] as float) * rng.randf_range(0.35, 1.0))
			for i in n:
				var a0 := TAU * i / n
				var a1 := TAU * (i + 1) / n
				var d0 := Vector3(cos(a0), 0, sin(a0))
				var d1 := Vector3(cos(a1), 0, sin(a1))
				var peak := (d0 + d1).normalized()
				var h0: float = minf(tops[i], tops[(i + n - 1) % n]) * 0.86
				var h1: float = minf(tops[i], tops[(i + 1) % n]) * 0.86
				var rough := rng.randf_range(0.94, 1.08)
				for side: float in [1.0, 0.0]:  # the outside, and the hollow inside
					var w := r * rough * (1.0 if side > 0.0 else 0.78)
					var f0 := d0 * w * 1.35 + Vector3(0, -0.5, 0)
					var f1 := d1 * w * 1.35 + Vector3(0, -0.5, 0)
					var m0 := d0 * w + Vector3(0, minf(0.5, h0), 0)
					var m1 := d1 * w + Vector3(0, minf(0.5, h1), 0)
					var t0 := d0 * w * 0.95 + Vector3(0, h0, 0)
					var t1 := d1 * w * 0.95 + Vector3(0, h1, 0)
					var tip := peak * w * 0.96 + Vector3(0, tops[i], 0)
					var s := 1.0 if side > 0.0 else -1.0
					for t: Array in [[f0, f1, m0], [f1, m1, m0], [m0, m1, t0], [m1, t1, t0], [t0, t1, tip]]:
						OrcKit.tri(st, t[0], t[1], t[2], peak * s, d0 * s if t[0] != f1 and t[0] != m1 else d1 * s, peak * s, peak * s)
					if side > 0.0:  # the torn edge
						for t: Array in [[t0, tip], [tip, t1]]:
							var inner0: Vector3 = (t[0] as Vector3) * Vector3(0.78, 1, 0.78) - Vector3(0, 0.05, 0)
							var inner1: Vector3 = (t[1] as Vector3) * Vector3(0.78, 1, 0.78) - Vector3(0, 0.05, 0)
							OrcKit.tri(st, t[0], t[1], inner0, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP)
							OrcKit.tri(st, t[1], inner1, inner0, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP)
			out.append(st.commit())
		_kit.stumps = out
	return _kit.stumps


## Two logs tied across each other, sharpened: 2.4 m tall.
static func cross_stakes() -> Mesh:
	if not _kit.has("cross"):
		var k := SurfaceTool.new()
		k.begin(Mesh.PRIMITIVE_TRIANGLES)
		for s: float in [-1.0, 1.0]:
			WorldLook._limb(k, [Vector3(-1.1 * s, -0.3, 0.12 * s), Vector3(0.75 * s, 1.75, 0.12 * s), Vector3(1.15 * s, 2.3, 0.12 * s)], [0.15, 0.14, 0.0], 6, false)
		WorldLook._limb(k, [Vector3(-0.2, 1.0, -0.3), Vector3(0, 1.0, 0), Vector3(0.2, 1.05, 0.3)], [0.16, 0.2, 0.16], 6, false)
		k.index()
		k.generate_normals()
		_kit.cross = k.commit()
	return _kit.cross


# --- Putting them down --------------------------------------------------------------------------------

static func rock_material() -> Material:
	return WorldLook.material("cliff", 5.2, Color(0.82, 0.82, 0.8), true)


static func wood_material() -> Material:
	return WorldLook.material("dead_wood", 2.2, Color(0.62, 0.54, 0.46), true)


## Scatters a mesh in patches, so what's off screen isn't drawn.
func scatter(mesh: Mesh, at: Array, mat: Material, see: float, shadows := true, cell := 40.0) -> void:
	var cells: Dictionary = {}
	for t: Transform3D in at:
		var key := Vector2i(floori(t.origin.x / cell), floori(t.origin.z / cell))
		if not cells.has(key):
			cells[key] = []
		cells[key].append(t)
	for key: Vector2i in cells:
		WorldLook.many(self, mesh, cells[key], mat, shadows, see)


## Solid rocks: the same shape as you see, roughly.
func rock_bodies(mesh: Mesh, at: Array) -> void:
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var body: StaticBody3D
	for i in at.size():
		if i % 20 == 0:
			body = StaticBody3D.new()
			body.name = "Rocks"
			add_child(body)
		var t: Transform3D = at[i]
		var scaled: PackedVector3Array = []
		for n in range(0, points.size(), 2):
			scaled.append(t.basis * points[n])
		var shape := ConvexPolygonShape3D.new()
		shape.points = scaled
		var col := CollisionShape3D.new()
		col.shape = shape
		col.position = t.origin
		body.add_child(col)


func round_bodies(at: Array, radius: float, tall: float) -> void:
	if at.is_empty():
		return
	var body := StaticBody3D.new()
	body.name = "Trunks"
	for t: Transform3D in at:
		var shape := CylinderShape3D.new()
		var size := t.basis.get_scale().x
		shape.radius = radius * size
		shape.height = tall * size
		var col := CollisionShape3D.new()
		col.shape = shape
		col.position = t.origin + Vector3(0, tall * size * 0.45, 0)
		body.add_child(col)
	add_child(body)


## A round sheet of dirty water.
func water(at: Vector3, radius: float, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 22:
		for k: float in [-1.0, float(i), i + 1.0]:
			var a := TAU * k / 22.0
			st.set_uv(Vector2(0, 0.0 if k < 0.0 else 1.0))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3.ZERO if k < 0.0 else Vector3(cos(a), 0, sin(a)) * radius)
	var mi := WorldLook.mesh(self, st.commit(), at, mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 170.0


static func water_material(tint: Color, muddy: float, flow: float = 0.0) -> ShaderMaterial:
	var key := "water%s%s%s" % [tint, muddy, flow]
	if not _kit.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/shaders/mud_water.gdshader")
		m.set_shader_parameter("mud_tex", load(WorldLook.TEX % "mud"))
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("muddy", muddy)
		m.set_shader_parameter("flow", flow)
		_kit[key] = m
	return _kit[key]


## A fire with logs under it and a light.
func fire(at: Vector3, size: float = 1.0, color := Color(1.0, 0.45, 0.1), logs := true) -> void:
	if logs:
		var k := OrcKit.new(self, "Fire")
		k.see = 120.0
		k.put(at, at.x)
		for i in 5:
			var a := TAU * i / 5.0
			k.log_(Vector3(cos(a) * 0.75, 0.05, sin(a) * 0.75) * size, Vector3(-cos(a) * 0.1, 0.3, -sin(a) * 0.1) * size, 0.09 * size, "burnt", -1.0, 6)
			k.stone(Vector3(cos(a + 0.6), 0.05, sin(a + 0.6)) * size * 0.95, Vector3.ONE * 0.4 * size, a)
		k.done()
	for f: Array in [[Vector3(0, 0, 0), 0.34, 1.5, 1.0], [Vector3(0.24, 0, 0.1), 0.24, 1.0, 1.25], [Vector3(-0.22, 0, 0.16), 0.24, 1.15, 1.15], [Vector3(-0.02, 0, -0.26), 0.22, 0.85, 1.6]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var h: float = f[2] * size
		var r: float = f[1] * size
		WorldLook._limb(st, [Vector3.ZERO, Vector3(0.03, h * 0.25, 0), Vector3(-0.06 * size, h * 0.6, 0.03), Vector3(0.09 * size, h, -0.03)], [r * 0.6, r, r * 0.55, 0.0], 7, false)
		var m := Fireball.fire_material()
		m.albedo_color = Color(color.r, minf(color.g * float(f[3]), 1.0), minf(color.b * float(f[3]), 1.0))
		m.emission = m.albedo_color
		var flame := WorldLook.mesh(self, st.commit(), at + (f[0] as Vector3) * size, m)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.visibility_range_end = 220.0
		flame.add_to_group("no_merge")
		_flames.append(flame)
	lamp(at + Vector3(0, 1.4 * size + 0.4, 0), color.lerp(Color.WHITE, 0.12), 3.0, 11.0 + 5.0 * size)


func lamp(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.distance_fade_enabled = true
	light.distance_fade_begin = 70.0
	light.distance_fade_length = 25.0
	light.position = at
	add_child(light)
	return light


## A column of dark smoke.
func smoke(at: Vector3, size: float = 1.0) -> void:
	var p := GPUParticles3D.new()
	p.name = "Smoke"
	p.amount = 26
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(Vector3(-12, -2, -12), Vector3(24, 34, 24))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 200.0
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.5 * size
	m.direction = Vector3(0.25, 1, 0.05)
	m.spread = 9.0
	m.gravity = Vector3(0.12, 0.05, 0.0)
	m.initial_velocity_min = 1.3 * size
	m.initial_velocity_max = 2.2 * size
	m.angle_max = 360.0
	m.angular_velocity_min = -12.0
	m.angular_velocity_max = 12.0
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.22))
	grow.add_point(Vector2(1, 1.0))
	var grow_tex := CurveTexture.new()
	grow_tex.curve = grow
	m.scale_curve = grow_tex
	m.scale_min = 0.8
	m.scale_max = 1.3
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.12, 0.6, 1.0])
	fade.colors = PackedColorArray([Color(0.07, 0.065, 0.06, 0.0), Color(0.07, 0.065, 0.06, 0.55), Color(0.16, 0.16, 0.16, 0.3), Color(0.25, 0.25, 0.25, 0.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	m.color_ramp = ramp
	p.process_material = m
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 4.6 * size
	quad.material = puff_material()
	p.draw_pass_1 = quad
	p.position = at
	add_child(p)


static func puff_material() -> StandardMaterial3D:
	if not _kit.has("puff"):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		var dot := GradientTexture2D.new()
		dot.gradient = Gradient.new()
		dot.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		dot.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
		dot.fill = GradientTexture2D.FILL_RADIAL
		dot.fill_from = Vector2(0.5, 0.5)
		dot.fill_to = Vector2(0.5, 0.0)
		m.albedo_texture = dot
		_kit.puff = m
	return _kit.puff


# --- The mood -------------------------------------------------------------------------------------------

func _ready() -> void:
	# Ash drifting past.
	_ash = GPUParticles3D.new()
	_ash.name = "Ash"
	_ash.amount = 90
	_ash.lifetime = 8.0
	_ash.preprocess = 8.0
	_ash.local_coords = false
	_ash.visibility_aabb = AABB(Vector3(-30, -12, -30), Vector3(60, 24, 60))
	_ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(18, 6, 18)
	p.gravity = Vector3(0.05, -0.1, 0.0)
	p.direction = Vector3(1, -0.2, 0.2)
	p.spread = 40.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.7
	p.scale_min = 0.5
	p.scale_max = 1.4
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(0.5, 0.49, 0.47, 0), Color(0.5, 0.49, 0.47, 0.8), Color(0.5, 0.49, 0.47, 0.8), Color(0.5, 0.49, 0.47, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	p.color_ramp = ramp
	_ash.process_material = p
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.045
	quad.material = puff_material()
	_ash.draw_pass_1 = quad
	_ash.emitting = false
	add_child(_ash)


func _flicker() -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in _flames.size():
		_flames[i].scale = Vector3(1.0, 1.0 + 0.2 * sin(t * (6.0 + (i % 7) * 1.1) + i), 1.0)
		_flames[i].rotation.y = sin(t * 2.3 + i * 2.0) * 0.6


func _process(_delta: float) -> void:
	_flicker()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := cam.global_position
	# It clears up a little where the Party Orcs live.
	DayNight.ash = OrcLand.depth(at) * lerpf(0.72, 1.0, smoothstep(18.0, 55.0, OrcLand.to_map(at).distance_to(OrcLand.PARTY)))
	_ash.emitting = OrcLand.contains(at)
	if _ash.emitting:
		_ash.global_position = at + Vector3(0, 1.5, 0)


func _exit_tree() -> void:
	DayNight.ash = 0.0
