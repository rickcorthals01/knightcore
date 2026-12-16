class_name BurgerBar
extends ShopKit
## MagicBurger (GDD §30.4): the brightest place in town. Brown brick, green window frames, a wide red
## roof, our own sign, and giant burgers in the windows and on the roof. 14 by 10 metres, the front is
## local +Z, the drive-through hatch is in the left wall. The level puts the counter and the lane in.
##   var b := BurgerBar.build(level, Vector3(0, 0, -30))

const SIZE := Vector2(14, 10)
const BURGER := preload("res://assets/models/burger/burger.glb")
const FLOOR := 0.15
const BRICK_TOP := 1.1
const CEILING := 3.75
const DOOR := 2.4  # how wide the doorway is

const GREEN := Color(0.16, 0.62, 0.24)
const DARK_GREEN := Color(0.08, 0.4, 0.17)
const RED := Color(0.95, 0.16, 0.1)
const YELLOW := Color(1.0, 0.8, 0.16)
const CREAM := Color(1.0, 0.95, 0.82)
const PURPLE := Color(0.4, 0.2, 0.66)


static func build(level: Node3D, at: Vector3, rot_y: float = 0.0) -> Node3D:
	var b := Node3D.new()
	b.name = "MagicBurger"
	b.position = at
	b.rotation.y = rot_y
	level.add_child(b)
	b.add_to_group("buildings")
	b.set_meta("size", SIZE)
	b.set_meta("map_name", "MagicBurger")
	_walls(b)
	_roof(b)
	_sign(b)
	_dining(b)
	_kitchen(b)
	_lights(b)
	return b


## The burger model, `wide` metres across, its middle at `at`.
static func burger(p: Node3D, at: Vector3, wide: float, spin: float = 0.0) -> Node3D:
	var b: Node3D = BURGER.instantiate()
	b.scale = Vector3.ONE * wide / 0.148
	if spin == 0.0:
		b.position = at
		p.add_child(b)
		return b
	var t := Turntable.new()
	t.speed = spin
	t.position = at
	p.add_child(t)
	t.add_child(b)
	return t


# --- The walls ---

static func _walls(b: Node3D) -> void:
	var w := SIZE.x * 0.5
	var d := SIZE.y * 0.5
	var low := BRICK_TOP
	var door := DOOR * 0.5
	var look := {"tall": CEILING, "low": WorldLook.material("brick", 1.7), "low_top": BRICK_TOP, "high": paint(GREEN), "trim": paint(DARK_GREEN), "inside": clean(CREAM), "stripe": clean(RED)}
	_block(b, Vector3(0, FLOOR - 0.2, 0), Vector3(SIZE.x - 0.1, 0.4, SIZE.y - 0.1), WorldLook.material("checker", 1.6), true)
	wall(b, Vector2(-w, d), Vector2(w, d), [[0.55, w - door - 0.55, low, 3.1, true], [w - door, w + door, FLOOR, 2.85, false], [w + door + 0.55, SIZE.x - 0.55, low, 3.1, true]], look)
	wall(b, Vector2(w, d), Vector2(w, -d), [[0.55, 5.6, low, 3.1, true]], look)
	wall(b, Vector2(w, -d), Vector2(-w, -d), [], look)
	# Left: the kitchen, the drive-through hatch (its middle at z 0), a window.
	wall(b, Vector2(-w, -d), Vector2(-w, d), [[d - 1.0, d + 1.0, low, 2.5, false], [d + 2.0, SIZE.y - 0.55, low, 3.1, true]], look)
	_solid(b, Vector3(-w + 0.15, 1.8, 0), Vector3(0.3, 1.4, 2.0))
	_block(b, Vector3(-w - 0.28, low + 0.07, 0), Vector3(0.5, 0.1, 2.2), paint(YELLOW), true)
	# Two glass doors, standing open.
	for s: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(s * (door + 0.06), FLOOR, d - 0.36)
		b.add_child(leaf)
		for part: Array in [[Vector3(0, 0.12, -0.55), Vector3(0.07, 0.24, 1.1)], [Vector3(0, 2.5, -0.55), Vector3(0.07, 0.14, 1.1)], [Vector3(0, 1.3, -0.05), Vector3(0.07, 2.5, 0.12)],
				[Vector3(0, 1.3, -1.05), Vector3(0.07, 2.5, 0.12)], [Vector3(0, 1.1, -0.55), Vector3(0.07, 0.1, 1.0)]]:
			_block(leaf, part[0], part[1], paint(GREEN))
		_block(leaf, Vector3(0, 1.3, -0.55), Vector3(0.02, 2.3, 1.0), pane()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_block(leaf, Vector3(-s * 0.06, 1.2, -0.95), Vector3(0.05, 0.5, 0.05), paint(YELLOW))


# --- The roof and the sign ---

static func _roof(b: Node3D) -> void:
	# Wide eaves that swing up to a flat top.
	hip_roof(b, SIZE, [[1.15, 3.62, 0.0], [0.45, 3.95, 0.0], [-0.45, 4.7, 0.0], [-1.35, 5.75, 0.0]], WorldLook.uv_material("shingles", RED))
	var w := SIZE.x * 0.5
	var d := SIZE.y * 0.5
	_block(b, Vector3(0, CEILING + 0.02, 0), Vector3(SIZE.x - 0.1, 0.1, SIZE.y - 0.1), clean(Color(1.0, 0.98, 0.94)), true)
	_solid(b, Vector3(0, 4.7, 0), Vector3(SIZE.x, 2.0, SIZE.y))
	_block(b, Vector3(0, 5.75, 0), Vector3(SIZE.x - 2.6, 0.12, SIZE.y - 2.6), paint(Color(0.6, 0.5, 0.4)))
	# Under the eaves, and a strip of light all round under their edge.
	var lit := glow(Color(1.0, 0.93, 0.62))
	for s: float in [-1.0, 1.0]:
		_block(b, Vector3(0, 3.56, s * (d + 0.55)), Vector3(SIZE.x + 2.2, 0.06, 1.1), clean(CREAM))
		_block(b, Vector3(s * (w + 0.55), 3.56, 0), Vector3(1.1, 0.06, SIZE.y), clean(CREAM))
		_block(b, Vector3(0, 3.56, s * (d + 1.14)), Vector3(SIZE.x + 2.4, 0.16, 0.08), lit)
		_block(b, Vector3(s * (w + 1.14), 3.56, 0), Vector3(0.08, 0.16, SIZE.y + 2.4), lit)
		# A yellow edge round the flat top.
		_block(b, Vector3(0, 5.8, s * (d - 1.35)), Vector3(SIZE.x - 2.5, 0.28, 0.2), paint(YELLOW))
		_block(b, Vector3(s * (w - 1.35), 5.8, 0), Vector3(0.2, 0.28, SIZE.y - 2.5), paint(YELLOW))


## The sign, and behind it the burger with the wizard's hat.
static func _sign(b: Node3D) -> void:
	var front := Vector3(0, 5.2, SIZE.y * 0.5 - 0.1)
	_block(b, front, Vector3(8.6, 1.7, 0.3), paint(YELLOW))
	_block(b, front + Vector3(0, 0, 0.06), Vector3(8.25, 1.36, 0.3), paint(PURPLE))
	_block(b, front + Vector3(0, 0, -0.5), Vector3(7.0, 0.3, 0.9), paint(DARK_GREEN))
	for s: float in [-1.0, 1.0]:
		star(b, front + Vector3(s * 4.3, 0.75, 0.22), 0.62, glow(Color(1.0, 0.86, 0.25)), Vector3(0, 0, s * -0.25))
	letters(b, "MagicBurger", front + Vector3(0, 0.02, 0.24), 230)
	_block(b, Vector3(0, 6.1, 0), Vector3(2.6, 0.7, 2.6), WorldLook.material("brick", 1.7))
	var t := burger(b, Vector3(0, 7.3, 0), 3.7, 0.25)
	# The hat: a brim and a bent point.
	var purple := paint(PURPLE)
	_round(t, Vector3(0, 1.68, 0), 1.3, 1.4, 0.12, purple, 12)
	_round(t, Vector3(0, 1.9, 0), 0.79, 0.84, 0.34, paint(YELLOW), 12)
	_round(t, Vector3(0, 2.4, 0), 0.5, 0.79, 0.75, purple, 12)
	_round(t, Vector3(0.09, 3.03, 0), 0.27, 0.5, 0.62, purple, 12, Vector3(0, 0, -0.25))
	_round(t, Vector3(0.36, 3.52, 0), 0.0, 0.27, 0.66, purple, 12, Vector3(0, 0, -0.75))
	for s: float in [1.0, -1.0]:
		star(t, Vector3(0, 2.4, s * 0.7), 0.3, glow(Color(1.0, 0.86, 0.25)), Vector3(-0.35 * s, 0.0 if s > 0.0 else PI, 0))


# --- Inside ---

## A shelf under each front window with a giant burger, and red seats along the right wall.
static func _dining(b: Node3D) -> void:
	for s: float in [-1.0, 1.0]:
		_block(b, Vector3(s * 4.05, FLOOR + 0.45, 4.2), Vector3(4.9, 0.9, 0.95), paint(CREAM), true)
		_block(b, Vector3(s * 4.05, FLOOR + 0.93, 4.2), Vector3(5.0, 0.08, 1.05), paint(RED))
		_round(b, Vector3(s * 4.0, FLOOR + 1.02, 4.2), 0.42, 0.48, 0.1, paint(YELLOW), 14)
		burger(b, Vector3(s * 4.0, FLOOR + 1.42, 4.2), 1.05, 0.5 * s)
		for c: float in [-1.75, 1.75]:
			_cup(b, Vector3(s * 4.0 + c, FLOOR + 0.97, 4.25))
			_fries(b, Vector3(s * 4.0 + c * 0.68, FLOOR + 0.97, 4.3))
	var red := paint(RED)
	for z: float in [-0.9, 1.3]:  # tables along the window, with a bench on both sides
		_block(b, Vector3(5.5, FLOOR + 0.72, z + 0.45), Vector3(1.9, 0.08, 0.8), paint(YELLOW), true)
		_block(b, Vector3(5.5, FLOOR + 0.35, z + 0.45), Vector3(0.16, 0.7, 0.16), paint(DARK_GREEN))
	for z: float in [-1.45, 0.65, 2.75]:
		_block(b, Vector3(5.5, FLOOR + 0.22, z), Vector3(1.9, 0.44, 0.75), red, true)
		_block(b, Vector3(5.5, FLOOR + 0.72, z), Vector3(1.9, 0.6, 0.16), red, true)
		_block(b, Vector3(5.5, FLOOR + 1.04, z), Vector3(1.96, 0.07, 0.22), paint(CREAM))
	# A little round table in the other corner.
	_round(b, Vector3(-5.4, FLOOR + 0.74, 2.75), 0.5, 0.5, 0.08, paint(YELLOW), 14)
	_round(b, Vector3(-5.4, FLOOR + 0.36, 2.75), 0.07, 0.2, 0.72, paint(DARK_GREEN))
	_solid(b, Vector3(-5.4, FLOOR + 0.4, 2.75), Vector3(0.8, 0.8, 0.8))
	for s: float in [-1.0, 1.0]:
		stool(b, Vector3(-5.4 + s * 0.95, FLOOR, 2.75))


static func stool(p: Node3D, at: Vector3) -> void:
	_round(p, at + Vector3(0, 0.46, 0), 0.23, 0.23, 0.1, paint(RED), 12)
	_round(p, at + Vector3(0, 0.21, 0), 0.05, 0.14, 0.42, paint(CREAM), 8)
	_solid(p, at + Vector3(0, 0.25, 0), Vector3(0.4, 0.5, 0.4))


static func _cup(p: Node3D, at: Vector3) -> void:
	_round(p, at + Vector3(0, 0.22, 0), 0.17, 0.13, 0.44, paint(PURPLE), 10)
	_round(p, at + Vector3(0, 0.46, 0), 0.18, 0.18, 0.05, paint(Color.WHITE), 10)
	_round(p, at + Vector3(0.04, 0.6, 0), 0.02, 0.02, 0.3, paint(RED), 6, Vector3(0, 0, -0.2))
	star(p, at + Vector3(0, 0.24, 0.16), 0.09, paint(YELLOW))


static func _fries(p: Node3D, at: Vector3) -> void:
	var c := _round(p, at + Vector3(0, 0.16, 0), 0.24, 0.17, 0.32, paint(RED), 4)
	c.rotation.y = PI * 0.25
	c.scale.z = 0.7
	for i in 9:
		var s := (i % 5 - 2) * 0.055
		_block(p, at + Vector3(s, 0.36 + 0.04 * (i * 7 % 4), -0.04 + 0.07 * (i % 2)), Vector3(0.045, 0.28, 0.045), paint(YELLOW)).rotation.z = -s * 1.6


## The counter's sides (the middle is the level's ShopCounter at z -2.5), round to the drive-through
## hatch, and the kitchen behind it.
static func _kitchen(b: Node3D) -> void:
	for part: Array in [[Vector3(3.95, 0, -2.5), Vector3(5.5, 1.1, 0.8)], [Vector3(-2.2, 0, -2.5), Vector3(2.0, 1.1, 0.8)], [Vector3(-3.5, 0, -0.65), Vector3(0.6, 1.1, 4.5)], [Vector3(-5.2, 0, 1.4), Vector3(2.9, 1.1, 0.5)]]:
		var at: Vector3 = part[0] + Vector3(0, FLOOR + 0.55, 0)
		_block(b, at, part[1], paint(RED), true)
		_block(b, at + Vector3(0, 0.56, 0), part[1] * Vector3(1, 0, 1) + Vector3(0.06, 0.06, 0.06), paint(CREAM))
		_block(b, at + Vector3(0, -0.45, 0), part[1] * Vector3(1, 0, 1) + Vector3(0.04, 0.2, 0.04), paint(DARK_GREEN))
	_block(b, Vector3(0, FLOOR + 1.11, -2.5), Vector3(2.4, 0.06, 0.86), paint(CREAM))
	_block(b, Vector3(0, FLOOR + 0.1, -2.5), Vector3(2.4, 0.2, 0.84), paint(DARK_GREEN))
	_till(b, Vector3(0.75, FLOOR + 1.15, -2.55))
	var steel := clean(Color(0.74, 0.77, 0.8))
	var dark := paint(Color(0.13, 0.12, 0.13))
	var back := -4.3
	# Grill with patties, fryer, drinks, and burgers kept warm.
	_block(b, Vector3(-4.6, FLOOR + 0.48, back), Vector3(3.2, 0.96, 0.8), steel, true)
	_block(b, Vector3(-4.6, FLOOR + 0.98, back), Vector3(3.0, 0.05, 0.7), dark)
	for i in 10:
		_round(b, Vector3(-5.8 + (i % 5) * 0.58, FLOOR + 1.03, back - 0.16 + 0.33 * (i / 5)), 0.12, 0.13, 0.06, paint(Color(0.36, 0.19, 0.12)), 8)
	_block(b, Vector3(-4.6, 2.75, back - 0.05), Vector3(3.2, 0.5, 0.8), steel)
	_block(b, Vector3(0, FLOOR + 0.48, back), Vector3(5.6, 0.96, 0.8), steel, true)
	for x: float in [-1.9, -1.1]:
		_block(b, Vector3(x, FLOOR + 0.97, back), Vector3(0.6, 0.04, 0.6), paint(YELLOW))
	for i in 4:
		burger(b, Vector3(0.1 + i * 0.5, FLOOR + 1.05, back), 0.3).rotation.y = i
	_block(b, Vector3(0.85, FLOOR + 1.5, back), Vector3(2.1, 0.08, 0.6), paint(RED))
	_block(b, Vector3(0.85, FLOOR + 1.45, back), Vector3(1.9, 0.04, 0.3), glow(Color(1.0, 0.6, 0.25)))
	for s: float in [-1.0, 1.0]:
		_block(b, Vector3(0.85 + s * 1.0, FLOOR + 1.2, back), Vector3(0.06, 0.6, 0.5), steel)
	_block(b, Vector3(4.7, FLOOR + 1.0, back), Vector3(2.4, 2.0, 0.8), paint(PURPLE), true)
	_block(b, Vector3(4.7, FLOOR + 1.6, back + 0.41), Vector3(2.1, 0.6, 0.04), glow(Color(1.0, 0.9, 0.55)))
	for i in 4:
		_block(b, Vector3(3.95 + i * 0.5, FLOOR + 1.12, back + 0.45), Vector3(0.12, 0.2, 0.12), steel)
		_round(b, Vector3(3.95 + i * 0.5, FLOOR + 1.6, back + 0.43), 0.17, 0.17, 0.03, paint([RED, YELLOW, GREEN, PURPLE][i]), 12, Vector3(PI * 0.5, 0, 0))
	# What they sell, on lit boards over the counter.
	var board := Vector3(0, 3.02, -3.2)
	for i in 3:
		var at := board + Vector3((i - 1) * 2.75, 0, 0)
		_block(b, at, Vector3(2.65, 1.05, 0.12), paint(DARK_GREEN))
		_block(b, at + Vector3(0, 0, 0.04), Vector3(2.5, 0.9, 0.1), glow(Color(1.0, 0.95, 0.78) if i != 1 else Color(0.95, 0.22, 0.15)))
	_menu(b, board + Vector3(-2.75, 0, 0.11), "Magic Burger", "10 silver")
	_menu(b, board + Vector3(2.75, 0, 0.11), "Car Burger", "Drive-through")
	var big := burger(b, board + Vector3(0, -0.11, 0.28), 1.0)
	big.scale.z *= 0.35


static func _menu(b: Node3D, at: Vector3, title: String, line: String) -> void:
	for part: Array in [[title, 0.17, 62], [line, -0.2, 46]]:
		var l := letters(b, part[0], at + Vector3(0, part[1], 0), part[2], Color(0.5, 0.08, 0.06))
		l.outline_size = 0


static func _till(b: Node3D, at: Vector3) -> void:
	_block(b, at + Vector3(0, 0.1, 0), Vector3(0.5, 0.2, 0.45), paint(Color(0.2, 0.2, 0.24)))
	var screen := _block(b, at + Vector3(0, 0.36, 0), Vector3(0.46, 0.34, 0.06), paint(Color(0.2, 0.2, 0.24)))
	screen.rotation.x = 0.25


static func _lights(b: Node3D) -> void:
	for at: Vector3 in [Vector3(-3.6, 0, 1.6), Vector3(0, 0, 1.6), Vector3(3.6, 0, 1.6), Vector3(-3.6, 0, -3.7), Vector3(3.6, 0, -3.7)]:
		_block(b, at + Vector3(0, CEILING - 0.05, 0), Vector3(1.8, 0.06, 0.5), glow(Color(1.0, 0.98, 0.9)))
	for l: Array in [[Vector3(0, 2.7, 1.4), 10.0, 1.9], [Vector3(-2.5, 2.4, -3.2), 7.0, 1.0], [Vector3(3.5, 2.4, -3.2), 7.0, 1.0], [Vector3(-3.5, 3.2, 6.3), 7.0, 0.9], [Vector3(3.5, 3.2, 6.3), 7.0, 0.9], [Vector3(-8.3, 3.2, 0), 5.0, 0.8]]:
		var lamp := OmniLight3D.new()
		lamp.position = l[0]
		lamp.omni_range = l[1]
		lamp.light_energy = l[2]
		lamp.light_color = Color(1.0, 0.94, 0.8)
		b.add_child(lamp)
	# The sign and the burger on the roof are lit from the front.
	for l: Array in [[Vector3(0, 6.0, 8.2), Vector3(0, 5.2, 5), 1.6], [Vector3(0, 6.6, 6.0), Vector3(0, 8.2, 0), 2.4]]:
		var spot := SpotLight3D.new()
		b.add_child(spot)
		spot.position = l[0]
		spot.basis = Basis.looking_at(l[1] - l[0])
		spot.spot_range = 11.0
		spot.spot_angle = 62.0 if l[2] < 2.0 else 38.0
		spot.light_energy = l[2]
		spot.light_color = Color(1.0, 0.93, 0.78)


# --- Outside, by the lane and on the terrace ---

## A round table with four red stools under a red and yellow parasol.
static func terrace_table(level: Node3D, at: Vector3) -> void:
	var n := Node3D.new()
	n.position = at
	level.add_child(n)
	_round(n, Vector3(0, 0.74, 0), 0.62, 0.62, 0.08, paint(GREEN), 16)
	_round(n, Vector3(0, 0.36, 0), 0.06, 0.26, 0.72, paint(CREAM))
	_round(n, Vector3(0, 1.5, 0), 0.035, 0.035, 2.2, paint(CREAM), 8)
	_solid(n, Vector3(0, 0.375, 0), Vector3(1.1, 0.75, 1.1))
	for o: Vector3 in [Vector3(1.05, 0, 0), Vector3(-1.05, 0, 0), Vector3(0, 0, 1.05), Vector3(0, 0, -1.05)]:
		stool(n, o)
	for c in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(c, 10, 2):
			var a := Vector3(cos(TAU * i / 10.0) * 1.65, 2.15, sin(TAU * i / 10.0) * 1.65)
			var e := Vector3(cos(TAU * (i + 1) / 10.0) * 1.65, 2.15, sin(TAU * (i + 1) / 10.0) * 1.65)
			var top := Vector3(0, 2.75, 0)
			var drop := Vector3(0, -0.18, 0)
			for v: Vector3 in [top, a, e, a, a + drop, e, e, a + drop, e + drop]:
				st.set_uv(Vector2(v.x, v.z) * 0.4)
				st.add_vertex(v)
		st.generate_normals()
		st.index()
		WorldLook.mesh(n, st.commit(), Vector3.ZERO, WorldLook.uv_material("plaster", RED if c == 0 else YELLOW))


## The lit menu beside the lane; its front is local +Z.
static func lane_menu(level: Node3D, at: Vector3, rot_y: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = rot_y
	level.add_child(n)
	_block(n, Vector3(0, 0.45, 0), Vector3(1.8, 0.9, 0.4), WorldLook.material("brick", 1.7), true)
	_block(n, Vector3(0, 1.75, 0), Vector3(2.2, 1.7, 0.22), paint(GREEN), true)
	_block(n, Vector3(0, 1.75, 0.09), Vector3(1.95, 1.45, 0.1), glow(Color(1.0, 0.95, 0.78)))
	_block(n, Vector3(0, 2.68, 0), Vector3(2.5, 0.16, 0.6), paint(RED))
	_menu(n, Vector3(0, 1.38, 0.16), "Car Burger", "10 silver")
	burger(n, Vector3(0, 2.12, 0.24), 0.7).scale.z *= 0.4
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2.4, 1.3)
	lamp.omni_range = 4.0
	lamp.light_energy = 0.9
	lamp.light_color = Color(1.0, 0.94, 0.8)
	n.add_child(lamp)
