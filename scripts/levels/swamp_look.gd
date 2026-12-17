class_name SwampLook
extends OrcLook
## How the Mud Swamps look (GDD §33.2): gnarled trees (green in the north, purple in the south), the mist,
## fireflies over deep water and the glowing veins. Sets the mood in DayNight.

const GREENS := [Color(0.46, 0.56, 0.26), Color(0.38, 0.54, 0.3), Color(0.58, 0.6, 0.28)]
const PURPLES := [Color(0.66, 0.26, 0.85), Color(0.85, 0.3, 0.82), Color(0.48, 0.26, 0.82)]

var water_material_: ShaderMaterial
var _mist: StandardMaterial3D
static var _swamp_kit: Dictionary = {}


## Three gnarled trees: [wood, leaves, hanging moss], about 10 m tall and 11 m wide at scale 1.
static func swamp_trees() -> Array:
	if not _swamp_kit.has("trees"):
		var out: Array = []
		for v in 3:
			var rng := RandomNumberGenerator.new()
			rng.seed = 340 + v
			var wood := SurfaceTool.new()
			wood.begin(Mesh.PRIMITIVE_TRIANGLES)
			var leaves := SurfaceTool.new()
			leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
			var moss := SurfaceTool.new()  # (grass, upside down)
			moss.begin(Mesh.PRIMITIVE_TRIANGLES)
			var bend := func(y: float) -> Vector3: return Vector3(sin(y * 0.75 + v) * 0.5, y, cos(y * 0.6 + v * 2.0) * 0.45) - Vector3(sin(v) * 0.5, 0, cos(v * 2.0) * 0.45)
			WorldLook._limb(wood, [bend.call(-0.8), bend.call(0.2), bend.call(1.6), bend.call(3.4), bend.call(5.2), bend.call(7.6)], [1.25, 0.95, 0.62, 0.52, 0.38, 0.08], 10, true)
			for i in 7:  # roots that arch out of the mud
				var a := TAU * (i + rng.randf_range(-0.25, 0.25)) / 7.0
				var d := Vector3(cos(a), 0, sin(a))
				var far := rng.randf_range(1.7, 2.9)
				WorldLook._limb(wood, [d * 0.3 + Vector3(0, 1.3, 0), d * 1.0 + Vector3(0, 0.95, 0), d * far * 0.75 + Vector3(0, 0.45, 0), d * far + Vector3(0, -0.6, 0)], [0.3, 0.25, 0.18, 0.08], 6, false)
			for i in 7:  # crooked branches with leaves at the ends
				var a := TAU * (i * 0.382 + rng.randf() * 0.06)
				var d := Vector3(cos(a), 0, sin(a))
				var side := d.cross(Vector3.UP) * rng.randf_range(-0.9, 0.9)
				var y := 3.6 + i * 0.6
				var root: Vector3 = bend.call(y)
				var far := rng.randf_range(2.6, 3.9) * (1.0 - i * 0.06)
				var elbow := root + d * far * 0.45 + side * 0.5 + Vector3(0, rng.randf_range(-0.2, 0.5), 0)
				var tip := root + d * far + side + Vector3(0, rng.randf_range(0.9, 1.9), 0)
				WorldLook._limb(wood, [root, elbow, tip], [0.28, 0.19, 0.05], 5, false)
				for n in 4:
					var at := tip + Vector3(rng.randf_range(-1.3, 1.3), rng.randf_range(-0.5, 0.8), rng.randf_range(-1.3, 1.3))
					WorldLook.card(leaves, at, rng.randf_range(1.4, 1.9), Vector3(-PI * 0.5 + rng.randf_range(-0.45, 0.45), rng.randf() * TAU, 0), root)
				WorldLook.card(leaves, tip, 1.7, Vector3(0, a, 0), root)
				for n in 2:  # moss hanging down
					var at := elbow.lerp(tip, 0.4 + n * 0.5)
					var w := Vector3(cos(a + n), 0, sin(a + n)) * rng.randf_range(0.6, 0.95)
					var drop := Vector3(0, -rng.randf_range(1.6, 3.0), 0)
					for c: Array in [[at - w, Vector2(0, 1)], [at + w, Vector2(1, 1)], [at + w + drop, Vector2(1, 0)], [at - w, Vector2(0, 1)], [at + w + drop, Vector2(1, 0)], [at - w + drop, Vector2(0, 0)]]:
						moss.set_uv(c[1])
						moss.set_normal(Vector3(d.x, 0.5, d.z).normalized())
						moss.add_vertex(c[0])
			for n in 7:
				WorldLook.card(leaves, bend.call(8.0) + Vector3(rng.randf_range(-1.7, 1.7), rng.randf_range(-0.6, 0.7), rng.randf_range(-1.7, 1.7)), rng.randf_range(1.5, 2.0), Vector3(-PI * 0.5 + rng.randf_range(-0.5, 0.5), rng.randf() * TAU, 0), Vector3(0, 5, 0))
			wood.index()
			wood.generate_normals()
			out.append([wood.commit(), leaves.commit(), moss.commit()])
		_swamp_kit.trees = out
	return _swamp_kit.trees


static func leaf(tint: Color, file: String = "canopy", glow: float = 0.0) -> ShaderMaterial:
	var key := "%s%s%s" % [tint, file, glow]
	if not _swamp_kit.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/shaders/swamp_leaves.gdshader")
		m.set_shader_parameter("leaf_tex", load(WorldLook.TEX % file))
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("glow", glow)
		_swamp_kit[key] = m
	return _swamp_kit[key]


static func bark(purple: bool) -> Material:
	return WorldLook.material("redwood", 2.3, Color(0.6, 0.62, 0.85) if purple else Color(0.85, 0.95, 0.85))


## Plants them in patches. `at`: Transform3Ds.
func plant_swamp(at: Array) -> void:
	var groups: Dictionary = {}
	for i in at.size():
		var t: Transform3D = at[i]
		var dark := SwampLand.purple(SwampLand.to_map(t.origin)) > 0.25 + 0.5 * fposmod(i * 0.618, 1.0)
		var key := [floori(t.origin.x / 62.0), floori(t.origin.z / 62.0), i % 3, dark]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(t)
	for key: Array in groups:
		var tree: Array = swamp_trees()[key[2]]
		var tints: Array = PURPLES if key[3] else GREENS
		WorldLook.many(self, tree[0], groups[key], bark(key[3]), true, 260.0)
		WorldLook.many(self, tree[1], groups[key], leaf(tints[absi(key[0] + key[1] * 2 + key[2]) % 3], "canopy", 0.3 if key[3] else 0.1), true, 320.0)
		WorldLook.many(self, tree[2], groups[key], leaf(Color(0.4, 0.32, 0.5) if key[3] else Color(0.45, 0.5, 0.28), "tuft"), false, 90.0)


## A round ball of leaves, for the giant's branches.
func leaf_ball(at: Vector3, size: float, purple: bool, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 350 + seed_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 11:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.6), rng.randf_range(-1, 1)) * size * 0.6
		WorldLook.card(st, d, size * 0.6, Vector3(-PI * 0.5 + rng.randf_range(-0.6, 0.6), rng.randf() * TAU, 0) if i % 3 else Vector3(0, rng.randf() * TAU, 0), Vector3(0, -size * 0.4, 0))
	var mi := WorldLook.mesh(self, st.commit(), at, leaf((PURPLES if purple else GREENS)[seed_ % 3], "canopy", 0.1))
	mi.add_to_group("no_merge")


## A little bunch of glowing bulbs on stalks.
func bulbs(at: Vector3, size: float, seed_: int) -> void:
	var color: Color = [Color(0.7, 0.3, 1.0), Color(1.0, 0.45, 0.25), Color(0.35, 0.75, 1.0)][seed_ % 3]
	if not _swamp_kit.has("bulbs"):
		var stalks := SurfaceTool.new()
		stalks.begin(Mesh.PRIMITIVE_TRIANGLES)
		var heads := SurfaceTool.new()
		heads.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 6:
			var d := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.16 * i
			var tall := 1.25 - i * 0.13
			var top := d * 1.5 + Vector3(0, tall, 0)
			WorldLook._limb(stalks, [d, d * 1.1 + Vector3(0, tall * 0.6, 0), top], [0.05, 0.035, 0.03], 5, false)
			WorldLook._limb(heads, [top + Vector3(0, -0.16, 0), top + Vector3(0, -0.02, 0), top + Vector3(0, 0.14, 0), top + Vector3(0, 0.24, 0)], [0.04, 0.17, 0.12, 0.0], 7, false)
		for st: SurfaceTool in [stalks, heads]:
			st.index()
			st.generate_normals()
		_swamp_kit.bulbs = [stalks.commit(), heads.commit()]
	for part in 2:
		var mi := WorldLook.mesh(self, _swamp_kit.bulbs[part], at, OrcKit.glow(color, 1.7) if part == 1 else WorldLook.material("moss", 1.0, Color(0.8, 0.6, 0.9)), Vector3(0, seed_, 0))
		mi.scale = Vector3.ONE * size
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 120.0
		mi.add_to_group("no_merge")


## Banks of mist lying low over the water: [map point, how big]
func mist(at: Array) -> void:
	_mist = puff_material().duplicate() as StandardMaterial3D
	_mist.vertex_color_use_as_albedo = false
	_mist.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_mist.billboard_keep_scale = true
	_mist.proximity_fade_enabled = true
	_mist.proximity_fade_distance = 2.5
	_mist.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	_mist.distance_fade_min_distance = 3.0
	_mist.distance_fade_max_distance = 18.0
	_mist.render_priority = 1
	var quad := QuadMesh.new()
	var list: Array = []
	for m: Array in at:
		list.append(Transform3D(Basis.from_scale(Vector3(m[1], m[1] * 0.2, 1.0)), SwampLand.level(m[0], SwampLand.WATER + m[1] * 0.045)))
	scatter(quad, list, _mist, 190.0, false, 70.0)


## Fireflies: they hang over deep water.
func wisps(p: Vector2) -> void:
	var f := GPUParticles3D.new()
	f.name = "Fireflies"
	f.amount = 16
	f.lifetime = 6.0
	f.preprocess = 6.0
	f.visibility_aabb = AABB(Vector3(-9, -2, -9), Vector3(18, 8, 18))
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.visibility_range_end = 110.0
	if not _swamp_kit.has("wisp"):
		var m := ParticleProcessMaterial.new()
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = Vector3(4.5, 1.0, 4.5)
		m.gravity = Vector3.ZERO
		m.direction = Vector3.UP
		m.spread = 180.0
		m.initial_velocity_min = 0.1
		m.initial_velocity_max = 0.4
		m.scale_min = 0.6
		m.scale_max = 1.4
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.2, 0.5, 0.8, 1.0])
		fade.colors = PackedColorArray([Color(1, 0.95, 0.4, 0), Color(1, 0.95, 0.4, 1), Color(0.9, 1, 0.5, 0.4), Color(1, 0.95, 0.4, 1), Color(1, 0.95, 0.4, 0)])
		var ramp := GradientTexture1D.new()
		ramp.gradient = fade
		m.color_ramp = ramp
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * 0.22
		var look := puff_material().duplicate() as StandardMaterial3D
		look.disable_fog = true
		quad.material = look
		_swamp_kit.wisp = [m, quad]
	f.process_material = _swamp_kit.wisp[0]
	f.draw_pass_1 = _swamp_kit.wisp[1]
	f.position = SwampLand.level(p, SwampLand.WATER + 1.5)
	add_child(f)


# --- The mood -------------------------------------------------------------------------------------------

func _ready() -> void:
	pass


func _process(_delta: float) -> void:
	_flicker()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	DayNight.swamp = SwampLand.depth(cam.global_position)
	DayNight.swamp_purple = SwampLand.purple(SwampLand.to_map(cam.global_position))
	if water_material_:
		water_material_.set_shader_parameter("night", DayNight.night)
	if _mist:
		var c := Color(0.62, 0.74, 0.7).lerp(Color(0.1, 0.15, 0.24), DayNight.night)
		c.a = lerpf(0.1, 0.7, DayNight.mist())
		_mist.albedo_color = c


func _exit_tree() -> void:
	DayNight.swamp = 0.0
