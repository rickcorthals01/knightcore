class_name CreepyScenery
extends Node3D
## The look of the Creepy Path (GDD §30, the first place in the smooth style): mossy ground with a
## cobbled path, huge old trees, a few graves and glowing flowers. Coven builds it. It also sets the
## mood: the further in you are, the thicker the blue fog (DayNight.gloom).

## The ground rises beside the path: how far that goes, and how high.
const BANK_OUT := 34.0
const BANK_H := 1.5

var lines: Array = []
var _rng := RandomNumberGenerator.new()
var _fill: DirectionalLight3D


## The path's bends (x, z). It stays inside the old straight path's clearing.
static func path_lines() -> PackedVector4Array:
	var p: Array[Vector2] = [Vector2(0, -2), Vector2(-1.1, 28), Vector2(1.1, 58), Vector2(-0.8, 88), Vector2(0, 114)]
	var out: PackedVector4Array = []
	for i in p.size() - 1:
		out.append(Vector4(p[i].x, p[i].y, p[i + 1].x, p[i + 1].y))
	return out


## How high the ground is (local x, z). Flat on the path and round the cottage.
static func height(x: float, z: float) -> float:
	var off := absf(x)
	var along := smoothstep(6.0, 16.0, z) * (1.0 - smoothstep(88.0, 104.0, z))
	var bank := smoothstep(4.0, 9.0, off) * (1.0 - smoothstep(BANK_OUT * 0.6, BANK_OUT, off))
	var bumps := 0.55 + 0.3 * sin(z * 0.23 + x * 0.11) + 0.25 * sin(x * 0.37 - z * 0.13)
	return BANK_H * along * bank * bumps


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := global_transform.affine_inverse() * cam.global_position
	var deep := 0.0
	if p.y > -5.0:
		deep = smoothstep(-12.0, 14.0, p.z) * (1.0 - smoothstep(Coven.AREA_X, Coven.AREA_X + 20.0, absf(p.x)))
	DayNight.gloom = deep
	DayNight.gloom_moon = global_basis.z
	# The moon is straight ahead, so a soft light from behind you keeps faces and bark readable.
	_fill.light_energy = 0.5 * deep * DayNight.night
	_fill.visible = _fill.light_energy > 0.01


func _exit_tree() -> void:
	DayNight.gloom = 0.0


func build(back_paths: Array, trees: Array[Transform3D]) -> void:
	_rng.seed = 30
	_fill = DirectionalLight3D.new()
	_fill.name = "Fill"
	_fill.light_color = Color(0.66, 0.72, 0.8)
	_fill.light_energy = 0.0
	_fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_fill.visible = false
	add_child(_fill)
	_fill.basis = Basis.looking_at(Vector3(0.45, -0.6, 1.0).normalized(), Vector3.UP)
	for l: Vector4 in path_lines():
		lines.append([Vector2(l.x, l.y), Vector2(l.z, l.w), Coven.PATH_W, false])
	for seg: Array in back_paths:
		lines.append([seg[0], seg[1], Coven.PATH_W, false])
	_ground()
	_forest(trees)
	_graves()
	_flowers()


func _ground() -> void:
	var flat := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(Coven.AREA_X * 2.0, Coven.AREA_Z)
	plane.center_offset = Vector3(0, 0.01, Coven.AREA_Z * 0.5)
	flat.mesh = plane
	var mat := WorldLook.ground_material(lines)
	flat.material_override = mat
	add_child(flat)
	# The banks beside the path: bumpy, and you can walk on them.
	for side: float in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nx := 16
		var nz := 50
		for j in nz + 1:
			for i in nx + 1:
				var x := side * (4.0 + (BANK_OUT - 4.0) * i / nx)
				var z := 6.0 + 98.0 * j / nz
				st.add_vertex(Vector3(x, height(x, z) + 0.005, z))
		for j in nz:
			for i in nx:
				var a := j * (nx + 1) + i
				var quad := [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1] if side > 0 else [a, a + nx + 1, a + 1, a + 1, a + nx + 1, a + nx + 2]
				for k: int in quad:
					st.add_index(k)
		st.generate_normals()
		var bank := MeshInstance3D.new()
		bank.mesh = st.commit()
		bank.material_override = mat
		add_child(bank)
		bank.create_trimesh_collision()

	# Grassy mounds where the forest meets the road, with a gap for the path.
	for side: float in [-1.0, 1.0]:
		var w := Coven.AREA_X - Coven.PATH_W * 1.5
		var mound := MeshInstance3D.new()
		var hump := CapsuleMesh.new()
		hump.radius = 4.5
		hump.height = w + 4.0
		mound.mesh = hump
		mound.rotation.z = PI * 0.5
		mound.scale = Vector3(0.65, 1.0, 0.8)
		mound.position = Vector3(side * (Coven.PATH_W * 1.5 + w * 0.5 + 1.0), -0.2, 1.6)
		mound.material_override = WorldLook.material("grass", 4.0, Color(1.8, 2.0, 1.7))
		add_child(mound)


# --- Trees ---

func _forest(trees: Array[Transform3D]) -> void:
	# An avenue of the biggest ones along the path.
	var all := trees.duplicate()
	for side: float in [-1.0, 1.0]:
		var z := 9.0 if side > 0 else 13.0
		while z < 82.0:
			var big := _rng.randf_range(1.15, 1.6)
			all.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * big), Vector3(side * _rng.randf_range(6.6, 8.0), 0, z)))
			z += _rng.randf_range(8.0, 10.5)
		# And a thick row behind the mounds, so you can't see in from the road.
		var x := 11.0
		while x < Coven.AREA_X - 2.0:
			all.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.9, 1.3)), Vector3(side * x, 0, _rng.randf_range(3.5, 7.0))))
			x += _rng.randf_range(4.0, 6.5)
	for i in all.size():
		var t: Transform3D = all[i]
		all[i].origin.y = height(t.origin.x, t.origin.z)
	WorldLook.plant(self, all, WorldLook.material("bark", 2.6, Color(1.5, 1.6, 1.4)), [WorldLook.leaf_material(Color(1.1, 1.5, 1.15), 0.02)])


# --- Graves and flowers ---

## A few old graves in front of the cottage: rounded slabs on a foot, all a bit crooked.
func _graves() -> void:
	var stone := WorldLook.material("rock", 1.6, Color(0.75, 0.78, 0.85))
	for g: Array in [[-5.2, 91.0, 1.0], [-8.6, 94.0, 1.35], [-6.0, 99.5, 0.85], [-11.5, 100.0, 1.1], [5.4, 93.0, 1.3], [8.8, 91.5, 0.9], [7.0, 99.0, 1.0], [11.4, 97.5, 1.2]]:
		var body := StaticBody3D.new()
		body.name = "Grave"
		add_child(body)
		body.position = Vector3(g[0], height(g[0], g[1]), g[1])
		body.rotation = Vector3(_rng.randf_range(-0.09, 0.09), _rng.randf_range(-0.25, 0.25), _rng.randf_range(-0.08, 0.08))
		var h: float = g[2]
		var top := CylinderMesh.new()
		top.top_radius = 0.42
		top.bottom_radius = 0.42
		top.height = 0.22
		top.radial_segments = 12
		for part: Array in [[WorldLook.slab(Vector3(1.1, 0.25, 0.5)), Vector3(0, 0.1, 0)], [WorldLook.slab(Vector3(0.84, h, 0.22)), Vector3(0, h * 0.5, 0)], [top, Vector3(0, h, 0)],
				[WorldLook.slab(Vector3(0.1, 0.5, 0.06)), Vector3(0, h * 0.8, -0.11)], [WorldLook.slab(Vector3(0.34, 0.1, 0.06)), Vector3(0, h * 0.8 + 0.1, -0.11)]]:
			var mi := MeshInstance3D.new()
			mi.mesh = part[0]
			mi.position = part[1]
			if part[0] == top:
				mi.rotation.x = PI * 0.5
			mi.material_override = stone
			body.add_child(mi)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.9, h + 0.4, 0.4)
		col.shape = shape
		col.position.y = shape.size.y * 0.5
		body.add_child(col)


## Little clumps beside the path that glow yellow-green.
func _flowers() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		WorldLook.card(st, Vector3(0, 0.2, 0), 0.32, Vector3(0, PI * k / 3.0, 0), Vector3(0, -1, 0))
	var at: Array = []
	for i in 42:
		var z := _rng.randf_range(5.0, 108.0)
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		var x := side * _rng.randf_range(2.8, 5.5)
		for k in _rng.randi_range(1, 3):
			var p := Vector3(x + _rng.randf_range(-0.6, 0.6), 0, z + _rng.randf_range(-0.6, 0.6))
			p.y = height(p.x, p.z)
			at.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.25, 0.5)), p))
	WorldLook.many(self, st.commit(), at, WorldLook.leaf_material(Color(0.95, 1.15, 0.65), 0.05), false)

