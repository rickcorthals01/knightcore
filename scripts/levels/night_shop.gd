class_name NightShop
extends ShopKit
## MysticalEast, the 24/7 night shop (GDD §30.4): a bright light in the dark outside, and inside narrow
## aisles, full shelves and cold green light. 10 by 8 metres, the front is local +Z. The level puts the
## counter in.
##   var b := NightShop.build(level, Vector3(-30, 0, 0), PI * 0.5)
## Each shop has one drink machine with one bin next to it, never two: "purple" (left of the door,
## Smalltowne's) or "blue" (right of the door), so the shops differ a little.

const SIZE := Vector2(10, 8)
const FLOOR := 0.15
const CEILING := 3.3
const DOOR := 2.0

const NIGHT := Color(0.16, 0.13, 0.26)
const PURPLE := Color(0.36, 0.16, 0.62)
const TEAL := Color(0.16, 0.85, 0.78)
const PINK := Color(1.0, 0.32, 0.66)
const STEEL := Color(0.6, 0.64, 0.66)
const PALE := Color(0.86, 1.0, 0.94)


## The drink machines: [side of the door, label on the cans, colour, its light].
const MACHINES := {
	"purple": [-1.0, 4, PURPLE, Color(0.7, 0.6, 1.0)],
	"blue": [1.0, 13, Color(0.1, 0.45, 0.5), Color(0.5, 1.0, 0.95)],
}


## A tube light that can't make up its mind.
class Flicker extends Node3D:
	var lamp: OmniLight3D
	var tube: Node3D
	var _left := 2.0
	var _power := 0.0
	func _ready() -> void:
		_power = lamp.light_energy
	func _process(delta: float) -> void:
		_left -= delta
		if _left > 0.0:
			return
		var off := tube.visible
		tube.visible = not off
		lamp.light_energy = _power * (0.25 if off else 1.0)
		# Mostly on, with a quick stutter now and then.
		_left = randf_range(0.04, 0.12) if off else (randf_range(0.05, 0.25) if randf() < 0.6 else randf_range(3.0, 9.0))


static func build(level: Node3D, at: Vector3, rot_y: float = 0.0, machine: String = "purple") -> Node3D:
	var b := Node3D.new()
	b.name = "MysticalEast"
	b.position = at
	b.rotation.y = rot_y
	level.add_child(b)
	b.add_to_group("buildings")
	b.set_meta("size", SIZE)
	b.set_meta("map_name", "MysticalEast")
	_shell(b)
	_front(b, MACHINES[machine])
	_inside(b)
	return b


# --- Outside ---

static func _shell(b: Node3D) -> void:
	var w := SIZE.x * 0.5
	var d := SIZE.y * 0.5
	var door := DOOR * 0.5
	var look := {"tall": CEILING, "low": WorldLook.material("tiles", 1.3, Color(0.5, 0.46, 0.66)), "low_top": 0.6, "high": WorldLook.material("tiles", 1.3, Color(0.5, 0.46, 0.66)),
		"trim": clean(Color(0.8, 0.84, 0.88)), "inside": clean(Color(0.66, 0.72, 0.64))}
	_block(b, Vector3(0, FLOOR - 0.2, 0), Vector3(SIZE.x - 0.1, 0.4, SIZE.y - 0.1), WorldLook.material("tiles", 4.4, Color(0.72, 0.82, 0.76)), true)
	wall(b, Vector2(-w, d), Vector2(w, d), [[0.35, w - door - 0.35, 0.6, 2.9, true], [w - door, w + door, FLOOR, 2.75, false], [w + door + 0.35, SIZE.x - 0.35, 0.6, 2.9, true]], look)
	wall(b, Vector2(w, d), Vector2(w, -d), [], look)
	wall(b, Vector2(w, -d), Vector2(-w, -d), [], look)
	wall(b, Vector2(-w, -d), Vector2(-w, d), [], look)
	_block(b, Vector3(0, CEILING + 0.05, 0), Vector3(SIZE.x - 0.1, 0.1, SIZE.y - 0.1), clean(Color(0.46, 0.52, 0.47)), true)
	_solid(b, Vector3(0, 4.2, 0), Vector3(SIZE.x, 1.7, SIZE.y))
	# A roof with turned-up corners.
	hip_roof(b, SIZE, [[1.25, 4.12, 0.75], [0.55, 4.3, 0.3], [-1.0, 4.95, 0.05], [-2.6, 5.9, 0.0], [-3.95, 6.9, 0.0]], WorldLook.uv_material("shingles", Color(0.36, 0.28, 0.58)))
	_block(b, Vector3(0, 6.92, 0), Vector3(2.5, 0.2, 0.28), paint(TEAL))
	for s: float in [-1.0, 1.0]:
		_block(b, Vector3(s * 1.3, 7.05, 0), Vector3(0.18, 0.5, 0.3), paint(TEAL), false).rotation.z = -s * 0.5
	# The glowing band under it: white, purple, a thin teal line.
	for s: float in [-1.0, 1.0]:
		for strip: Array in [[3.68, 0.86, 0.5, glow(Color(0.9, 0.93, 1.0))], [3.72, 0.56, 0.54, glow(Color(0.43, 0.17, 0.86))], [3.36, 0.08, 0.54, glow(Color(0.2, 0.95, 0.85))]]:
			_block(b, Vector3(0, strip[0], s * (d + strip[2] * 0.5)), Vector3(SIZE.x + strip[2] * 2.0, strip[1], strip[2]), strip[3])
			_block(b, Vector3(s * (w + strip[2] * 0.5), strip[0], 0), Vector3(strip[2], strip[1], SIZE.y), strip[3])
	_block(b, Vector3(0, 4.13, 0), Vector3(SIZE.x + 2.1, 0.05, SIZE.y + 2.1), clean(NIGHT))
	letters(b, "MysticalEast", Vector3(0, 3.72, d + 0.56), 165, Color.WHITE)
	for s: float in [-1.0, 1.0]:
		poster(b, Vector3(s * (w + 0.02), 1.75, 1.2), 0 if s < 0.0 else 1, s * PI * 0.5, 1.2)
		poster(b, Vector3(s * (w + 0.02), 1.75, -1.2), 2 if s < 0.0 else 3, s * PI * 0.5, 1.2)


static func _front(b: Node3D, machine: Array) -> void:
	var d := SIZE.y * 0.5
	for s: float in [-1.0, 1.0]:
		# Glass doors that slid open, behind the windows.
		_block(b, Vector3(s * 1.5, 1.45, d - 0.36), Vector3(0.95, 2.5, 0.03), pane()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for x: float in [1.02, 1.97]:
			_block(b, Vector3(s * x, 1.45, d - 0.36), Vector3(0.06, 2.6, 0.06), clean(STEEL))
	var side: float = machine[0]
	_drink_machine(b, Vector3(side * 4.15, 0, d + 0.45), machine[1], machine[2])
	_bin(b, Vector3(side * 3.2, 0, d + 0.4))
	poster(b, Vector3(-3.25, 1.3, d - 0.1), 0, 0.0, 0.8)
	neon(b, "24/7", Vector3(2.75, 2.35, d + 0.02), 120, PINK)
	_pole_sign(b, Vector3(4.5, 0, d + 2.6))
	for l: Array in [[Vector3(0, 2.9, d + 1.7), 8.0, 1.5, Color(0.72, 0.8, 1.0)], [Vector3(side * 4.2, 1.6, d + 1.6), 4.5, 1.0, machine[3]], [Vector3(2.7, 2.4, d + 0.7), 3.5, 0.9, PINK]]:
		_lamp(b, l[0], l[1], l[2], l[3])


## A drink machine: lit, full of cans. Just for looks.
static func _drink_machine(b: Node3D, at: Vector3, label: int, color: Color) -> void:
	var m := Node3D.new()
	m.position = at
	b.add_child(m)
	_block(m, Vector3(0, 1.0, 0), Vector3(1.15, 2.0, 0.75), clean(color), true)
	_block(m, Vector3(0, 1.32, 0.36), Vector3(0.98, 1.1, 0.06), glow(Color(0.86, 0.97, 1.0)))
	var st := _goods()
	for row in 3:
		_block(m, Vector3(0, 0.86 + row * 0.35, 0.43), Vector3(0.96, 0.03, 0.1), clean(STEEL))
		for i in 6:
			_can(st, Transform3D(Basis(), Vector3(-0.39 + i * 0.156, 0.875 + row * 0.35, 0.44)), 0.052, 0.2, [BEER, ENERGY, label, 20, 10, 23][(i + row * 2) % 6])
	_put_goods(m, st, true)
	_block(m, Vector3(0, 0.28, 0.38), Vector3(0.7, 0.2, 0.03), clean(Color(0.05, 0.05, 0.07)))
	_block(m, Vector3(0.38, 0.6, 0.38), Vector3(0.16, 0.22, 0.03), glow(TEAL))
	_block(m, Vector3(-0.12, 0.6, 0.38), Vector3(0.66, 0.2, 0.03), clean(color.lightened(0.25)))


## A round bin; its two holes look at you.
static func _bin(b: Node3D, at: Vector3) -> void:
	_round(b, at + Vector3(0, 0.4, 0), 0.27, 0.22, 0.8, clean(Color(0.26, 0.28, 0.4)), 12)
	var dome := SphereMesh.new()
	dome.radius = 0.28
	dome.height = 0.28
	dome.is_hemisphere = true
	dome.radial_segments = 12
	dome.rings = 4
	WorldLook.mesh(b, dome, at + Vector3(0, 0.8, 0), clean(Color(0.66, 0.68, 0.76)))
	for s: float in [-1.0, 1.0]:
		_round(b, at + Vector3(s * 0.1, 0.92, 0.2), 0.065, 0.065, 0.08, clean(Color(0.04, 0.04, 0.06)), 10, Vector3(1.0, s * 0.35, 0))
	_solid(b, at + Vector3(0, 0.5, 0), Vector3(0.5, 1.0, 0.5))


## The tall sign by the street: an eye, and 24/7 under it. It reads from both sides.
static func _pole_sign(b: Node3D, at: Vector3) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = -0.9
	b.add_child(n)
	_round(n, Vector3(0, 2.1, 0), 0.08, 0.1, 4.2, clean(STEEL), 10)
	_solid(n, Vector3(0, 1.5, 0), Vector3(0.2, 3.0, 0.2))
	_block(n, Vector3(0, 4.5, 0), Vector3(1.75, 1.75, 0.3), glow(Color(0.93, 0.95, 1.0)))
	_block(n, Vector3(0, 4.5, 0), Vector3(1.55, 1.55, 0.34), glow(Color(0.36, 0.14, 0.76)))
	_block(n, Vector3(0, 3.3, 0), Vector3(1.5, 0.5, 0.24), glow(Color(0.93, 0.95, 1.0)))
	# A big eye: an almond, the iris and the pupil.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var edge := func(k: int, side: float) -> Vector3:
			var t := k / 12.0
			return Vector3(lerpf(-0.66, 0.66, t), side * 0.4 * sin(PI * t), 0)
		for v: Vector3 in [edge.call(i, 1.0), edge.call(i + 1, 1.0), edge.call(i, -1.0), edge.call(i + 1, 1.0), edge.call(i + 1, -1.0), edge.call(i, -1.0)]:
			st.add_vertex(v)
	st.generate_normals()
	var almond := st.commit()
	var flat := Vector3(PI * 0.5, 0, 0)
	for s: float in [0.0, PI]:
		var face := Node3D.new()
		face.rotation.y = s
		n.add_child(face)
		WorldLook.mesh(face, almond, Vector3(0, 4.46, 0.185), glow(Color(1.0, 0.97, 0.86)))
		_round(face, Vector3(0, 4.46, 0.19), 0.34, 0.34, 0.02, glow(Color(0.1, 0.8, 0.72)), 18, flat)
		_round(face, Vector3(0, 4.46, 0.2), 0.16, 0.16, 0.03, glow(Color(0.05, 0.02, 0.12)), 16, flat)
		_round(face, Vector3(0.1, 4.57, 0.21), 0.06, 0.06, 0.03, glow(Color.WHITE), 10, flat)
		for k in 3:  # lashes
			_block(face, Vector3((k - 1) * 0.36, 5.0 - absf(k - 1.0) * 0.1, 0.18), Vector3(0.07, 0.2, 0.02), glow(Color(1.0, 0.97, 0.86))).rotation.z = -(k - 1) * 0.5
		var l := letters(face, "24/7", Vector3(0, 3.3, 0.14), 90, Color(0.75, 0.1, 0.4))
		l.outline_size = 0
	_lamp(n, Vector3(0, 3.6, 1.2), 6.0, 0.9, Color(0.75, 0.6, 1.0))


# --- Inside ---

static func _inside(b: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 247
	var st := _goods()
	# Tall shelves along both side walls, two double ones in the middle.
	for s: float in [-1.0, 1.0]:
		_shelves(b, st, Vector3(s * 4.43, FLOOR, 0.75), -s * PI * 0.5, 4.9, 2.35, rng)
		for side: float in [-1.0, 1.0]:
			_shelves(b, st, Vector3(s * 1.55 + side * 0.27, FLOOR, 0.85), side * PI * 0.5, 3.3, 1.75, rng)
		_shelves(b, st, Vector3(s * 1.55, FLOOR, 2.78), 0.0, 1.06, 1.75, rng)
		# Boxes that never got unpacked.
		for box: Array in [[0.2 + s * 0.6, 0.6, 0.3], [0.95 + s * 0.6, 0.45, 0.22]]:
			_block(b, Vector3(s * 1.55, FLOOR + 1.77 + box[2] * 0.5, box[0]), Vector3(0.5, box[2], box[1]), clean(Color(0.6, 0.44, 0.27)))
			_block(b, Vector3(s * 1.55, FLOOR + 1.77 + box[2] * 0.5, box[0]), Vector3(0.1, box[2] + 0.01, box[1] + 0.01), clean(Color(0.8, 0.66, 0.44)))
	# The counter's sides, up to the walls.
	var top := clean(Color(0.82, 0.88, 0.84))
	for s: float in [-1.0, 1.0]:
		_block(b, Vector3(s * 2.95, FLOOR + 0.55, -2.3), Vector3(3.5, 1.1, 0.8), clean(PURPLE), true)
		_block(b, Vector3(s * 2.95, FLOOR + 1.12, -2.3), Vector3(3.5, 0.06, 0.88), top)
		_block(b, Vector3(s * 2.95, FLOOR + 0.85, -1.89), Vector3(3.5, 0.06, 0.03), glow(TEAL))
	_block(b, Vector3(0, FLOOR + 1.12, -2.3), Vector3(2.4, 0.06, 0.88), top)
	_block(b, Vector3(0, FLOOR + 0.85, -1.89), Vector3(2.4, 0.06, 0.03), glow(TEAL))
	_block(b, Vector3(0.7, FLOOR + 1.25, -2.35), Vector3(0.45, 0.2, 0.4), clean(Color(0.16, 0.16, 0.2)))
	_block(b, Vector3(0.7, FLOOR + 1.47, -2.35), Vector3(0.42, 0.28, 0.05), clean(Color(0.16, 0.16, 0.2)), false).rotation.x = 0.25
	for x: float in [-2.0, -2.5, 2.1]:
		for i in 5:
			_pack(st, Transform3D(Basis(), Vector3(x + (i % 3) * 0.12, FLOOR + 1.15, -2.2 - 0.14 * (i / 3))), Vector3(0.1, 0.16, 0.06), [5, 14, 21][roundi(absf(x)) % 3])
	# Behind it: what's really for sale. Smokes in the middle, cold beer left, energy drinks right.
	_block(b, Vector3(0, 2.0, -3.58), Vector3(2.5, 1.7, 0.06), clean(Color(0.3, 0.35, 0.34)))
	for row in 5:
		_block(b, Vector3(0, 1.28 + row * 0.31, -3.45), Vector3(2.5, 0.03, 0.22), top)
		for i in 16:
			if (i * 7 + row * 5) % 23 != 0:
				_pack(st, Transform3D(Basis(), Vector3(-1.13 + i * 0.15, 1.3 + row * 0.31, -3.42)), Vector3(0.12, 0.2, 0.08), SMOKES)
	for s: float in [-1.0, 1.0]:
		var x := s * 3.0
		_block(b, Vector3(x, FLOOR + 1.2, -3.62), Vector3(3.1, 2.4, 0.1), glow(Color(0.78, 0.95, 0.92)))
		for y: float in [0.06, 2.42]:
			_block(b, Vector3(x, FLOOR + y, -3.4), Vector3(3.2, 0.14, 0.55), clean(NIGHT))
		for i in 4:
			_block(b, Vector3(x - 1.56 + i * 1.04, FLOOR + 1.2, -3.15), Vector3(0.08, 2.4, 0.08), clean(NIGHT))
		_solid(b, Vector3(x, FLOOR + 1.2, -3.4), Vector3(3.2, 2.4, 0.6))
		for row in 5:
			_block(b, Vector3(x, FLOOR + 0.14 + row * 0.45, -3.36), Vector3(3.1, 0.03, 0.4), clean(STEEL))
			for i in 19:
				_can(st, Transform3D(Basis(), Vector3(x - 1.44 + i * 0.16, FLOOR + 0.16 + row * 0.45, -3.3)), 0.062, 0.27, BEER if s < 0.0 else ENERGY)
	_put_goods(b, st)
	for i in 3:
		poster(b, Vector3((i - 1) * 2.9, 2.94, -3.66), [1, 0, 2][i], 0.0, 0.6)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			poster(b, Vector3(s * 4.68, 2.88, -0.9 + i * 1.6), (i + (1 if s > 0.0 else 0)) % 4, -s * PI * 0.5, 0.62)
	# Ceiling panels and tube lights; the right one is dying.
	for i in 5:
		_block(b, Vector3(0, CEILING - 0.005, -3.0 + i * 1.5), Vector3(9.4, 0.02, 0.03), clean(Color(0.36, 0.42, 0.4)))
	for x: float in [-3.1, 0.0, 3.1]:
		_block(b, Vector3(x, CEILING - 0.03, 0.9), Vector3(0.34, 0.06, 3.0), clean(STEEL))
		var holder: Node3D = b
		if x > 0.0:
			holder = Flicker.new()
		var tube := _block(holder, Vector3(x, CEILING - 0.08, 0.9), Vector3(0.16, 0.06, 2.9), glow(PALE))
		var lamp := _lamp(holder, Vector3(x, 2.5, 0.9), 5.5, 0.7, Color(0.7, 1.0, 0.72))
		if holder is Flicker:
			(holder as Flicker).tube = tube
			(holder as Flicker).lamp = lamp
			b.add_child(holder)
	_lamp(b, Vector3(0, 2.4, -2.6), 5.0, 0.55, Color(0.72, 1.0, 0.85))
