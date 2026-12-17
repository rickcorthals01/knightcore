class_name PotionShop
extends ShopKit
## Inside Strange Potions (GDD §32), and the thugs' squat down the street. The City makes the buildings
## (City._shady); this fills them. The front is local +Z. Both are 14 by 10 metres.

const FLOOR := 0.15
const BOTTLES := [Color(0.35, 0.95, 0.3), Color(0.9, 0.2, 0.2), Color(0.6, 0.25, 0.9), Color(0.25, 0.6, 0.95), Color(0.95, 0.5, 0.75), Color(0.95, 0.75, 0.2)]
const GREEN := Color(0.5, 1.0, 0.35)
const PURPLE := Color(0.7, 0.35, 1.0)
const DARK := Color(0.2, 0.15, 0.22)
const OLD := Color(0.42, 0.3, 0.2)

## Where people and things stand (x, z in the building).
const NANCY_AT := Vector2(0.0, -3.1)
const WALDO_AT := Vector2(-2.6, -0.9)
const COUNTER_AT := Vector3(0, FLOOR, -2.0)
## The squat: where the box is, and the seven thugs.
const BOX_AT := Vector3(0, FLOOR, -3.0)
const THUGS_AT := [Vector2(0.0, -1.2), Vector2(-2.6, -2.6), Vector2(2.6, -2.6), Vector2(-5.2, -0.4), Vector2(5.2, -0.4), Vector2(-4.6, 2.4), Vector2(4.6, 2.4)]


static func dress(b: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var spots := {}
	for c: Color in BOTTLES:
		spots[c] = []
	# Shelves: behind the counter, and along both sides.
	_rack(b, spots, Vector3(0, FLOOR, -4.45), 0.0, 8.6, rng)
	for s: float in [-1.0, 1.0]:
		_rack(b, spots, Vector3(s * 6.45, FLOOR, 1.2), -s * PI * 0.5, 5.2, rng)
	for c: Color in spots:
		_bottles(b, c, spots[c])
	# The cauldron in the corner.
	var at := Vector3(5.0, FLOOR, -2.9)
	_round(b, at + Vector3(0, 0.55, 0), 0.75, 0.55, 0.8, clean(Color(0.12, 0.12, 0.14)), 14)
	_round(b, at + Vector3(0, 0.93, 0), 0.82, 0.82, 0.1, clean(Color(0.18, 0.18, 0.2)), 14)
	_round(b, at + Vector3(0, 0.97, 0), 0.68, 0.68, 0.06, glow(PURPLE), 14)
	_round(b, at + Vector3(0.3, 1.25, 0.1), 0.03, 0.03, 1.1, clean(OLD), 6, Vector3(0.2, 0, -0.35))
	_solid(b, at + Vector3(0, 0.6, 0), Vector3(1.5, 1.2, 1.5))
	b.add_child(_bubbles(at + Vector3(0, 1.0, 0), PURPLE))
	_lamp(b, at + Vector3(0, 1.9, 0.4), 4.5, 1.6, PURPLE)
	# A table with the things that went wrong.
	_block(b, Vector3(-5.0, FLOOR + 0.8, -2.9), Vector3(1.7, 0.1, 1.2), clean(OLD), true)
	for x: float in [-0.7, 0.7]:
		_block(b, Vector3(-5.0 + x, FLOOR + 0.4, -2.9), Vector3(0.12, 0.8, 1.0), clean(OLD.darkened(0.3)))
	_round(b, Vector3(-5.35, FLOOR + 1.02, -2.9), 0.05, 0.2, 0.36, glow(GREEN), 10)
	_round(b, Vector3(-4.8, FLOOR + 0.95, -2.7), 0.12, 0.12, 0.2, clean(BOTTLES[1]), 8)
	_block(b, Vector3(-4.6, FLOOR + 0.87, -3.1), Vector3(0.45, 0.05, 0.6), clean(Color(0.85, 0.8, 0.65))).rotation.y = 0.4
	# A scorch mark, and a rug that nearly covers it.
	_round(b, Vector3(1.6, FLOOR + 0.012, 1.8), 1.0, 1.1, 0.02, clean(Color(0.09, 0.08, 0.08)), 11)
	_block(b, Vector3(0.0, FLOOR + 0.02, 2.0), Vector3(2.4, 0.03, 3.0), clean(Color(0.36, 0.16, 0.36)))
	letters(b, "Completely normal potions", Vector3(0, 3.6, -4.6), 80, GREEN)
	letters(b, "No refunds", Vector3(-6.6, 3.5, 1.2), 60, Color(1.0, 0.6, 0.5), PI * 0.5)
	letters(b, "If it screams\nit's fresh", Vector3(6.6, 3.5, 1.2), 50, Color(0.9, 0.8, 1.0), -PI * 0.5)
	_lamp(b, Vector3(0, 2.6, -3.4), 5.0, 1.0, GREEN)
	_lamp(b, Vector3(0, 2.9, 6.6), 5.0, 1.2, GREEN)


## Four boards full of bottles; spots collects where each colour's bottles go.
static func _rack(b: Node3D, spots: Dictionary, at: Vector3, rot_y: float, long: float, rng: RandomNumberGenerator) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = rot_y
	b.add_child(n)
	_block(n, Vector3(0, 1.4, -0.2), Vector3(long, 2.8, 0.06), clean(DARK))
	for s: float in [-1.0, 1.0]:
		_block(n, Vector3(s * long * 0.5, 1.4, 0), Vector3(0.1, 2.8, 0.45), clean(OLD))
	for row in 4:
		var y := 0.35 + row * 0.65
		_block(n, Vector3(0, y, 0), Vector3(long, 0.06, 0.42), clean(OLD))
		var x := -long * 0.5 + 0.2
		while x < long * 0.5 - 0.15:
			var size := rng.randf_range(0.75, 1.35)
			if rng.randf() < 0.88:
				var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size * rng.randf_range(0.85, 1.15), size)), Vector3(x, y + 0.03, rng.randf_range(-0.05, 0.08)))
				spots[BOTTLES[rng.randi() % BOTTLES.size()]].append(n.transform * t)
			x += 0.24 * size + 0.03
	_solid(n, Vector3(0, 1.4, 0), Vector3(long, 2.8, 0.45))


## All the bottles of one colour.
static func _bottles(b: Node3D, color: Color, at: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _bottle(color)
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.visibility_range_end = 45.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(mi)


## A round belly, a neck and a cork.
static func _bottle(color: Color) -> ArrayMesh:
	var out := ArrayMesh.new()
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cork := SurfaceTool.new()
	cork.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Array in [[0.095, 0.08, 0.16, 0.08, glass], [0.035, 0.09, 0.07, 0.195, glass], [0.03, 0.03, 0.08, 0.27, glass], [0.034, 0.028, 0.04, 0.325, cork]]:
		var c := CylinderMesh.new()
		c.top_radius = p[0]
		c.bottom_radius = p[1]
		c.height = p[2]
		c.radial_segments = 8
		c.rings = 1
		(p[4] as SurfaceTool).append_from(c, 0, Transform3D(Basis(), Vector3(0, p[3], 0)))
	glass.commit(out)
	cork.commit(out)
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 0.35
	m.roughness = 0.3
	out.surface_set_material(0, m)
	out.surface_set_material(1, clean(Color(0.6, 0.45, 0.28)))
	return out


static func _bubbles(at: Vector3, color: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = at
	p.amount = 18
	p.lifetime = 1.8
	var ball := SphereMesh.new()
	ball.radius = 0.06
	ball.height = 0.12
	ball.radial_segments = 8
	ball.rings = 4
	ball.material = glow(color.lightened(0.2))
	p.mesh = ball
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.45
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.6
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.3
	p.visibility_range_end = 40.0
	return p


## A puff of smoke (someone changes shape). It goes by itself.
static func puff(parent: Node3D, at: Vector3, color: Color) -> void:
	var p := _bubbles(Vector3.ZERO, color)
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 40
	p.lifetime = 1.2
	p.emission_sphere_radius = 0.6
	p.spread = 90.0
	p.initial_velocity_max = 2.2
	p.scale_amount_min = 2.0
	p.scale_amount_max = 5.0
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


## The squat: other people's things.
static func squat(b: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for m: Array in [[-5.6, -3.4, 0.1], [5.6, -3.4, -0.15], [-5.7, 3.6, 1.4]]:  # mattresses
		_block(b, Vector3(m[0], FLOOR + 0.1, m[1]), Vector3(1.1, 0.2, 2.0), clean(Color(0.62, 0.58, 0.48))).rotation.y = m[2]
		_block(b, Vector3(m[0], FLOOR + 0.24, m[1]), Vector3(1.0, 0.1, 1.2), clean(Color.from_hsv(rng.randf(), 0.35, 0.4))).rotation.y = m[2]
	for c: Array in [[-2.4, -4.3, 0.8, 0.0], [-1.5, -4.4, 0.6, 0.0], [2.2, -4.3, 0.9, 0.0], [2.3, -4.3, 0.5, 0.9]]:  # crates
		_block(b, Vector3(c[0], FLOOR + c[2] * 0.5 + c[3], c[1]), Vector3.ONE * c[2], clean(OLD.lightened(rng.randf() * 0.15)), true)
	for i in 16:  # empties
		var flat := i % 3 == 0
		_round(b, Vector3(rng.randf_range(-6, 6), FLOOR + (0.05 if flat else 0.13), rng.randf_range(-4, 4)), 0.03, 0.05, 0.26, clean(Color(0.25, 0.4, 0.2)), 7, Vector3(PI * 0.5 if flat else 0.0, rng.randf() * TAU, 0))
	letters(b, "Private squat\nKeep out", Vector3(0, 3.35, 5.3), 70, Color(0.95, 0.9, 0.8))
	letters(b, "Our squat", Vector3(-3.0, 3.0, -4.6), 90, Color(0.9, 0.3, 0.25)).rotation.z = 0.08
	_lamp(b, Vector3(0, 2.8, 6.2), 5.0, 0.9, Color(1.0, 0.75, 0.45))
