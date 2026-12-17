class_name GasStation
extends ShopKit
## The gas station (GDD §30.4): a low wooden shop with a shingle roof and a red door, two pumps on an
## island under a tall double lamp with beams of light, under green trees.
##   var shop := GasStation.shop(gas, Vector3(-15, 0, 0), PI * 0.5)  # front is local +Z; add the counter
##   GasStation.island(gas, 2.5)                                     # pumps along z, cars on both sides
##   GasStation.leaves(gas, Vector3(-4, 0.045, 0), Vector2(36, 30))

const SIZE := Vector2(13, 7)
const FLOOR := 0.15
const TALL := 3.0
const PORCH := 1.4

const CREAM := Color(0.86, 0.78, 0.62)
const DARK := Color(0.24, 0.17, 0.13)
const RED := Color(0.64, 0.08, 0.06)
const BLUE := Color(0.03, 0.22, 0.5)
const CONCRETE := Color(0.72, 0.68, 0.64)
const AMBER := Color(1.0, 0.72, 0.32)
const ORANGE := Color(0.95, 0.45, 0.08)

const LEAVES := preload("res://assets/shaders/fallen_leaves.gdshader")
const PUMP := preload("res://assets/textures/shop/pump.png")

## The holes in the front wall, metres from its left end: [from, to, low, high, glass?].
const FRONT := [[3.8, 6.2, 0.95, 2.35, true], [8.3, 9.9, FLOOR, 2.45, false], [10.5, 12.5, 0.95, 2.35, true]]
const LEFT := [[4.2, 5.8, 1.1, 2.2, true]]


## Things that only show from the Evening until Sunrise: beams, lights, moths.
class NightLight extends Node3D:
	## The moths: [mesh, the middle of its circle, how far out, how fast, where it starts].
	var moths: Array = []
	var _timer := 0.0
	var _time := 0.0
	func _ready() -> void:
		refresh()
	func _process(delta: float) -> void:
		_timer -= delta
		if _timer <= 0.0:
			_timer = 1.0
			refresh()
		if not visible:
			return
		_time += delta
		for m: Array in moths:
			var t: float = _time * m[3] + m[4]
			(m[0] as Node3D).position = m[1] + Vector3(cos(t) * m[2], sin(t * 2.3) * 0.35 + sin(t * 0.7) * 0.3, sin(t * 1.3) * m[2])
	func refresh() -> void:
		visible = int(Clock.stage) in StreetLamp.ON_STAGES


# --- The shop ---

static func shop(parent: Node3D, at: Vector3, rot_y: float, title: String = "Last Stop") -> Node3D:
	var b := Node3D.new()
	b.name = "GasShop"
	b.position = at
	b.rotation.y = rot_y
	parent.add_child(b)
	b.add_to_group("buildings")
	b.set_meta("size", SIZE)
	b.set_meta("porch", 1.3)
	b.set_meta("map_name", "Gas station")
	_walls(b)
	_roof(b)
	_sign(b, title)
	_porch(b)
	_inside(b)
	return b


static func _walls(b: Node3D) -> void:
	var w := SIZE.x * 0.5
	var d := SIZE.y * 0.5
	var look := {"tall": TALL, "low": WorldLook.material("stone_wall", 1.6, Color(0.7, 0.64, 0.6)), "low_top": 0.4, "high": paint(CREAM),
		"trim": WorldLook.material("planks", 1.4, DARK), "inside": clean(Color(0.8, 0.68, 0.48))}
	_block(b, Vector3(0, FLOOR - 0.2, 0), Vector3(SIZE.x - 0.1, 0.4, SIZE.y - 0.1), WorldLook.material("planks", 2.0, Color(0.8, 0.62, 0.44)), true)
	for side: Array in [[Vector2(-w, d), Vector2(w, d), FRONT], [Vector2(w, d), Vector2(w, -d), []], [Vector2(w, -d), Vector2(-w, -d), []], [Vector2(-w, -d), Vector2(-w, d), LEFT]]:
		wall(b, side[0], side[1], side[2], look)
		_battens(b, side[0], side[1], side[2])
	_block(b, Vector3(0, TALL + 0.03, 0), Vector3(SIZE.x - 0.3, 0.1, SIZE.y - 0.3), WorldLook.material("planks", 2.4, Color(0.62, 0.48, 0.34)), true)
	_solid(b, Vector3(0, 4.0, 0), Vector3(SIZE.x, 1.9, 3.6))


## Upright strips on the boards, as on an old wooden wall; they stop at the doors and windows.
static func _battens(b: Node3D, a: Vector2, c: Vector2, holes: Array) -> void:
	var n := Node3D.new()
	var along := (c - a).normalized()
	n.position = Vector3(a.x, 0, a.y)
	n.rotation.y = -atan2(along.y, along.x)
	b.add_child(n)
	var long := a.distance_to(c)
	var mat := paint(Color(0.72, 0.63, 0.49))
	var count := roundi(long / 0.46)
	for i in count + 1:
		var x := clampf(long * i / count, 0.05, long - 0.05)
		var parts: Array = [[0.4, TALL]]
		for h: Array in holes:
			if x > h[0] - 0.16 and x < h[1] + 0.16:
				parts = [[0.4, h[2] - 0.07], [h[3] + 0.1, TALL]]
		for p: Array in parts:
			if p[1] - p[0] > 0.05:
				_block(n, Vector3(x, (p[0] + p[1]) * 0.5, -0.035), Vector3(0.07, p[1] - p[0], 0.05), mat)


## Two slopes with a ridge that sags a little, wider at the front, over the porch.
static func _roof(b: Node3D) -> void:
	var shingles := WorldLook.uv_material("shingles", Color(0.56, 0.46, 0.36))
	var wood := WorldLook.material("planks", 1.4, Color(0.5, 0.4, 0.3))
	var half := SIZE.x * 0.5 + 0.55
	var ridge := 5.15
	for side: Array in [[1.0, [[3.5 + PORCH, 2.72], [3.5, 3.06], [1.8, 4.0], [0.0, ridge]]], [-1.0, [[4.15, 2.78], [3.5, 3.06], [1.8, 4.0], [0.0, ridge]]]]:
		var s: float = side[0]
		var line: Array = side[1]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var v := 0.0
		for k in line.size() - 1:
			var next := v + Vector2(line[k + 1][0] - line[k][0], line[k + 1][1] - line[k][1]).length() / 1.9
			for i in 10:
				var corner := func(j: int, up: int) -> Array:
					var t := -1.0 + 2.0 * (i + j) / 10.0
					var sag := (1.0 - t * t) * 0.16 * (float(k + up) / 3.0)
					var p := Vector3(s * t * half, line[k + up][1] - sag, s * line[k + up][0])
					return [p, Vector2(t * half / 1.9, -(next if up else v))]
				for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]:
					var q: Array = corner.call(c.x, c.y)
					st.set_uv(q[1])
					st.add_vertex(q[0])
			v = next
		st.generate_normals()
		st.index()
		WorldLook.mesh(b, st.commit(), Vector3.ZERO, shingles)
		# The board along the edge, and the ones up the gable.
		_block(b, Vector3(0, line[0][1] - 0.06, s * line[0][0]), Vector3(half * 2.0, 0.2, 0.07), wood)
		for e: float in [-1.0, 1.0]:
			for k in line.size() - 1:
				var p0 := Vector3(e * half, line[k][1] - 0.07, s * line[k][0])
				var p1 := Vector3(e * half, line[k + 1][1] - 0.07, s * line[k + 1][0])
				var board := _block(b, (p0 + p1) * 0.5, Vector3(0.08, 0.2, p0.distance_to(p1) + 0.06), wood)
				board.rotation.x = atan2(-(p1.y - p0.y), p1.z - p0.z)
	# The gable ends.
	for e: float in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var x := e * (SIZE.x * 0.5 - 0.06)
		var edge: Array = [Vector3(x, 2.95, 3.45), Vector3(x, 3.95, 1.78), Vector3(x, 5.05, 0), Vector3(x, 3.95, -1.78), Vector3(x, 2.95, -3.45)]
		for i in range(1, 4):
			for p: Vector3 in ([edge[0], edge[i], edge[i + 1]] if e < 0.0 else [edge[0], edge[i + 1], edge[i]]):
				st.set_normal(Vector3(e, 0, 0))
				st.add_vertex(p)
		st.index()
		WorldLook.mesh(b, st.commit(), Vector3.ZERO, paint(CREAM.darkened(0.12)))
	# A crooked chimney pipe.
	_round(b, Vector3(-4.6, 4.9, -1.2), 0.13, 0.13, 1.5, clean(Color(0.3, 0.28, 0.28)), 8, Vector3(0, 0, 0.06))
	_round(b, Vector3(-4.65, 5.72, -1.2), 0.04, 0.24, 0.18, clean(Color(0.26, 0.24, 0.24)), 8)


## The lit blue board on the roof, and small plates along the edge.
static func _sign(b: Node3D, title: String) -> void:
	var z := SIZE.y * 0.5 + 0.75
	_block(b, Vector3(1.9, 3.55, z), Vector3(4.6, 1.16, 0.3), clean(Color(0.02, 0.1, 0.24)))
	_block(b, Vector3(1.9, 3.55, z + 0.03), Vector3(4.4, 0.98, 0.3), glow(Color(0.05, 0.31, 0.66)))
	for s: float in [-1.0, 1.0]:
		_block(b, Vector3(1.9 + s * 1.6, 3.2, z - 0.45), Vector3(0.1, 0.1, 0.9), clean(DARK))
	var l := letters(b, title, Vector3(1.9, 3.55, z + 0.2), 170, Color(1.0, 0.97, 0.84))
	l.outline_size = 10
	l.outline_modulate = Color(0.02, 0.1, 0.3)
	var edge := SIZE.y * 0.5 + PORCH
	for p: Array in [[-1.5, "Gas"], [0.35, "Crisps"], [2.6, "Beer"], [5.0, "Smokes"]]:
		_block(b, Vector3(p[0], 2.43, edge - 0.02), Vector3(0.98, 0.3, 0.04), clean(Color(0.93, 0.88, 0.76)))
		letters(b, p[1], Vector3(p[0], 2.43, edge + 0.01), 44, Color(0.5, 0.1, 0.06)).outline_size = 0


## What stands in front: the open red door, pumpkins, a bench, the ice box, a bit of fence.
static func _porch(b: Node3D) -> void:
	var d := SIZE.y * 0.5
	var wood := WorldLook.material("planks", 1.2, Color(0.55, 0.4, 0.28))
	_block(b, Vector3(0, FLOOR - 0.2, d + 0.6), Vector3(SIZE.x, 0.4, 1.3), paint(CONCRETE), true)
	# The door, swung all the way open.
	var door := Node3D.new()
	door.position = Vector3(1.0, FLOOR + 1.12, d + 0.07)
	b.add_child(door)
	_block(door, Vector3.ZERO, Vector3(1.5, 2.2, 0.08), clean(RED))
	for y: float in [-0.62, 0.42]:
		_block(door, Vector3(0, y, 0.045), Vector3(1.1, 0.72 if y > 0.0 else 0.6, 0.02), clean(RED.darkened(0.25)))
	_round(door, Vector3(-0.62, -0.1, 0.09), 0.05, 0.05, 0.06, clean(Color(0.85, 0.66, 0.25)), 8, Vector3(PI * 0.5, 0, 0))
	_block(door, Vector3(0, 0.46, 0.065), Vector3(0.6, 0.34, 0.02), clean(Color(0.93, 0.88, 0.76)))
	var open := letters(door, "Open", Vector3(0, 0.46, 0.085), 44, Color(0.5, 0.1, 0.06))
	open.outline_size = 0
	_pumpkin(b, Vector3(1.25, FLOOR, d + 0.72), 0.34, 0.15, true)
	_pumpkin(b, Vector3(0.62, FLOOR, d + 0.55), 0.22, -0.4, false)
	_pumpkin(b, Vector3(3.75, FLOOR, d + 0.5), 0.26, 0.3, false)
	# The bench.
	var seat := Vector3(-3.95, FLOOR, d + 0.4)
	for i in 3:
		_block(b, seat + Vector3(0, 0.45, -0.14 + i * 0.16), Vector3(1.5, 0.05, 0.13), wood)
	for i in 2:
		_block(b, seat + Vector3(0, 0.68 + i * 0.2, -0.26), Vector3(1.5, 0.14, 0.05), wood)
	for s: float in [-1.0, 1.0]:
		_block(b, seat + Vector3(s * 0.66, 0.22, 0.02), Vector3(0.06, 0.44, 0.42), clean(DARK))
		_block(b, seat + Vector3(s * 0.66, 0.66, -0.23), Vector3(0.06, 0.5, 0.05), clean(DARK))
	_solid(b, seat + Vector3(0, 0.4, 0), Vector3(1.5, 0.8, 0.5))
	# The ice box.
	var ice := Vector3(-5.6, FLOOR, d + 0.42)
	_block(b, ice + Vector3(0, 0.65, 0), Vector3(1.35, 1.3, 0.72), clean(Color(0.8, 0.86, 0.9)), true)
	_block(b, ice + Vector3(0, 1.05, 0.05), Vector3(1.4, 0.1, 0.72), clean(Color(0.5, 0.58, 0.66)))
	letters(b, "Ice", ice + Vector3(0, 0.62, 0.375), 110, Color(0.1, 0.4, 0.78)).outline_size = 0
	# The fence beside the shop.
	for i in 8:
		var tall := 1.35 + 0.12 * sin(i * 2.4)
		_block(b, Vector3(-6.85 - i * 0.34, tall * 0.5, 1.6), Vector3(0.3, tall, 0.05), wood).rotation.z = 0.03 * sin(i * 5.1)
	_block(b, Vector3(-8.0, 0.95, 1.55), Vector3(2.8, 0.1, 0.06), wood)
	_solid(b, Vector3(-8.0, 0.7, 1.6), Vector3(2.8, 1.4, 0.15))


## A pumpkin with ribs; `face`: carved, with a light in it.
static func _pumpkin(p: Node3D, at: Vector3, r: float, rot_y: float, face: bool) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = rot_y
	p.add_child(n)
	var ball := SphereMesh.new()
	ball.radius = r * 0.52
	ball.height = r * 1.5
	ball.radial_segments = 8
	ball.rings = 5
	for i in 8:
		var a := TAU * i / 8.0
		WorldLook.mesh(n, ball, Vector3(sin(a) * r * 0.55, r * 0.72, cos(a) * r * 0.55), clean(ORANGE if i % 2 else ORANGE.darkened(0.14)))
	_round(n, Vector3(0, r * 1.55, 0), r * 0.07, r * 0.13, r * 0.4, clean(Color(0.3, 0.38, 0.14)), 6, Vector3(0.2, 0, 0.25))
	_solid(n, Vector3(0, r * 0.7, 0), Vector3(r * 1.7, r * 1.4, r * 1.7))
	if not face:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri: Array in [[-0.55, 0.85, -0.12, 0.85, -0.34, 1.2], [0.12, 0.85, 0.55, 0.85, 0.34, 1.2], [-0.09, 0.66, 0.09, 0.66, 0.0, 0.82],
			[-0.62, 0.58, -0.3, 0.3, -0.36, 0.5], [-0.36, 0.5, -0.3, 0.3, 0.0, 0.46], [-0.3, 0.3, 0.3, 0.3, 0.0, 0.46], [0.0, 0.46, 0.3, 0.3, 0.36, 0.5], [0.36, 0.5, 0.3, 0.3, 0.62, 0.58]]:
		for k: int in ([4, 2, 0] if _turns_left(tri) else [0, 2, 4]):
			var x: float = tri[k]
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(x * r, tri[k + 1] * r, r * (1.12 - x * x * 0.5)))
	WorldLook.mesh(n, st.commit(), Vector3.ZERO, glow(Color(1.0, 0.82, 0.25))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var night := NightLight.new()
	n.add_child(night)
	_lamp(night, Vector3(0, r * 0.9, r * 1.9), 3.2, 1.3, Color(1.0, 0.55, 0.16))


static func _turns_left(t: Array) -> bool:
	return (t[2] - t[0]) * (t[5] - t[1]) - (t[4] - t[0]) * (t[3] - t[1]) > 0.0


static func _inside(b: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 66
	var st := _goods()
	var wood := WorldLook.material("planks", 1.3, Color(0.7, 0.52, 0.36))
	var back := WorldLook.material("planks", 1.3, Color(0.42, 0.3, 0.21))
	_shelves(b, st, Vector3(-5.93, FLOOR, 0.3), PI * 0.5, 2.6, 1.0, rng, wood, back)
	_shelves(b, st, Vector3(5.93, FLOOR, 0.75), -PI * 0.5, 3.6, 2.2, rng, wood, back)
	for side: float in [-1.0, 1.0]:
		_shelves(b, st, Vector3(-2.3 + side * 0.27, FLOOR, 1.0), side * PI * 0.5, 2.4, 1.35, rng, wood, back)
	# The counter's sides, up to the walls.
	var top := WorldLook.material("planks", 1.3, Color(0.85, 0.66, 0.46))
	for s: float in [-1.0, 1.0]:
		_block(b, Vector3(s * 3.7, FLOOR + 0.55, -1.8), Vector3(5.0, 1.1, 0.8), clean(RED.darkened(0.2)), true)
		_block(b, Vector3(s * 3.7, FLOOR + 1.12, -1.8), Vector3(5.0, 0.06, 0.88), top)
	_block(b, Vector3(0, FLOOR + 1.12, -1.8), Vector3(2.4, 0.06, 0.88), top)
	_block(b, Vector3(-0.8, FLOOR + 1.27, -1.85), Vector3(0.5, 0.24, 0.4), clean(Color(0.45, 0.3, 0.16)))
	_block(b, Vector3(-0.8, FLOOR + 1.48, -1.95), Vector3(0.42, 0.22, 0.16), clean(Color(0.8, 0.62, 0.26)))
	for i in 4:
		_pack(st, Transform3D(Basis(), Vector3(1.6 + i * 0.16, FLOOR + 1.15, -1.75)), Vector3(0.14, 0.2, 0.08), 14)
	# Behind it: smokes, with cold beer on the left and crisps on the right.
	_block(b, Vector3(0, 1.95, -3.18), Vector3(2.2, 1.4, 0.06), back)
	for row in 4:
		_block(b, Vector3(0, 1.3 + row * 0.33, -3.06), Vector3(2.2, 0.03, 0.2), wood)
		for i in 13:
			if (i * 5 + row * 7) % 19 != 0:
				_pack(st, Transform3D(Basis(), Vector3(-0.96 + i * 0.16, 1.32 + row * 0.33, -3.04)), Vector3(0.12, 0.2, 0.08), SMOKES)
	_block(b, Vector3(-3.4, FLOOR + 1.2, -3.2), Vector3(2.6, 2.3, 0.06), glow(Color(1.0, 0.95, 0.82)))
	for y: float in [0.06, 2.38]:
		_block(b, Vector3(-3.4, FLOOR + y, -3.02), Vector3(2.7, 0.14, 0.44), clean(DARK))
	for i in 4:
		_block(b, Vector3(-4.71 + i * 0.873, FLOOR + 1.2, -2.83), Vector3(0.07, 2.3, 0.07), clean(DARK))
	_solid(b, Vector3(-3.4, FLOOR + 1.2, -3.0), Vector3(2.7, 2.4, 0.4))
	for row in 5:
		_block(b, Vector3(-3.4, FLOOR + 0.14 + row * 0.44, -3.0), Vector3(2.6, 0.03, 0.34), wood)
		for i in 15:
			_can(st, Transform3D(Basis(), Vector3(-4.54 + i * 0.163, FLOOR + 0.16 + row * 0.44, -2.95)), 0.062, 0.26, BEER)
		_block(b, Vector3(3.4, FLOOR + 0.14 + row * 0.44, -3.0), Vector3(2.6, 0.03, 0.34), wood)
		for i in 11:
			_pack(st, Transform3D(Basis(Vector3.UP, 0.12 * sin(i * 3.1 + row)), Vector3(2.26 + i * 0.228, FLOOR + 0.16 + row * 0.44, -2.97)), Vector3(0.2, 0.3, 0.1), [14, 8, 19][(row + i / 4) % 3])
	_block(b, Vector3(3.4, FLOOR + 1.2, -3.2), Vector3(2.7, 2.4, 0.06), back)
	_put_goods(b, st)
	for p: Array in [[-1.9, 1], [5.2, 0], [5.75, 2]]:  # in the windows
		poster(b, Vector3(p[0], 1.7, SIZE.y * 0.5 - 0.1), p[1], 0.0, 0.62)
	poster(b, Vector3(-6.17, 2.1, -0.4), 0, PI * 0.5, 0.8)
	for x: float in [-3.4, 2.6]:
		_round(b, Vector3(x, 2.83, 0.4), 0.02, 0.02, 0.3, clean(DARK), 6)
		_round(b, Vector3(x, 2.62, 0.4), 0.06, 0.3, 0.16, clean(Color(0.2, 0.4, 0.3)), 12)
		_round(b, Vector3(x, 2.54, 0.4), 0.1, 0.1, 0.06, glow(Color(1.0, 0.9, 0.62)), 10)
		_lamp(b, Vector3(x, 2.2, 0.4), 6.0, 1.1, Color(1.0, 0.8, 0.5))
	# Light that falls out through the door and the windows.
	var night := NightLight.new()
	b.add_child(night)
	_lamp(night, Vector3(0.8, 1.7, SIZE.y * 0.5 + 1.0), 6.0, 0.9, AMBER)
	_lamp(night, Vector3(1.9, 3.5, SIZE.y * 0.5 + 2.0), 5.0, 0.35, Color(0.35, 0.6, 1.0))


# --- The pumps and the lamp ---

## The concrete island with a pump at ±`apart` along z and the lamp in the middle.
static func island(gas: Node3D, apart: float) -> void:
	var long := apart * 2.0 + 3.0
	_block(gas, Vector3(0, 0.1, 0), Vector3(1.5, 0.2, long), paint(CONCRETE), true)
	for s: float in [-1.0, 1.0]:
		_round(gas, Vector3(0, 0.099, s * long * 0.5), 0.75, 0.75, 0.2, paint(CONCRETE), 16)
		_pump(gas, Vector3(0, 0.2, s * apart))
	lamp(gas, Vector3(0, 0.2, 0))
	# Somebody's empties.
	var st := _goods()
	for c: Array in [[Vector3(1.15, 0.1, 0.9), 0.5, BEER], [Vector3(1.4, 0.1, 1.15), 2.1, ENERGY], [Vector3(-1.3, 0.1, -3.4), 1.1, BEER]]:
		_can(st, Transform3D(Basis(Vector3.UP, c[1]) * Basis(Vector3.RIGHT, PI * 0.5), c[0]), 0.07, 0.2, c[2])
	_put_goods(gas, st)
	var tufts: Array = []
	for i in 9:
		var a := TAU * i / 9.0 + 0.3
		tufts.append(Transform3D(Basis(Vector3.UP, a * 3.0).scaled(Vector3.ONE * (0.28 + 0.1 * sin(i * 2.0))), Vector3(0.82 * signf(cos(a)), 0.03, sin(a) * long * 0.52)))
	WorldLook.many(gas, WorldLook.tuft_mesh(), tufts, WorldLook.leaf_material(Color(0.85, 0.95, 0.7), 0.0, "tuft"), false, 45.0)


## A pump you can use: a white frame with a blue front on both sides. (Everything you can use gets the
## pixel look by itself.)
static func _pump(gas: Node3D, at: Vector3) -> void:
	var pump := FuelPump.new()
	pump.name = "Pump%d" % gas.get_child_count()
	pump.position = at
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.66, 2.1, 1.15)
	col.shape = shape
	col.position.y = 1.05
	pump.add_child(col)
	var white := clean(Color(0.88, 0.85, 0.8))
	for s: float in [-1.0, 1.0]:
		_block(pump, Vector3(0, 1.0, s * 0.5), Vector3(0.6, 2.0, 0.14), white)
	_block(pump, Vector3(0, 0.07, 0), Vector3(0.66, 0.14, 1.15), clean(Color(0.35, 0.33, 0.34)))
	_block(pump, Vector3(0, 0.76, 0), Vector3(0.5, 1.4, 0.9), clean(BLUE))
	_block(pump, Vector3(0, 2.05, 0), Vector3(0.74, 0.16, 1.3), white)
	_block(pump, Vector3(0, 2.05, 0), Vector3(0.76, 0.06, 1.32), clean(Color(0.92, 0.36, 0.08)))
	var key := "pump_face"
	if not WorldLook._materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = PUMP
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.roughness = 0.6
		m.emission_enabled = true
		m.emission_texture = PUMP
		m.emission_energy_multiplier = 0.35
		WorldLook._materials[key] = m
	var face := QuadMesh.new()
	face.size = Vector2(0.86, 1.376)
	for s: float in [-1.0, 1.0]:
		WorldLook.mesh(pump, face, Vector3(s * 0.256, 0.77, 0), WorldLook._materials[key], Vector3(0, s * PI * 0.5, 0))
		# The hose: from the top, in a loop, to the nozzle at the side.
		var rubber := clean(Color(0.07, 0.07, 0.08))
		var line: Array = [Vector3(s * 0.2, 1.9, 0.6), Vector3(s * 0.34, 1.3, 0.7), Vector3(s * 0.36, 0.6, 0.72), Vector3(s * 0.3, 0.42, 0.66), Vector3(s * 0.24, 0.62, 0.62), Vector3(s * 0.2, 1.1, 0.62)]
		for i in line.size() - 1:
			var way: Vector3 = line[i + 1] - line[i]
			var bit := _round(pump, (line[i] + line[i + 1]) * 0.5, 0.028, 0.028, way.length() + 0.03, rubber, 6)
			bit.basis = Basis(Quaternion(Vector3.UP, way.normalized()))
		_block(pump, Vector3(s * 0.2, 1.2, 0.62), Vector3(0.09, 0.26, 0.1), clean(Color(0.92, 0.36, 0.08)))
	gas.add_child(pump)


## The tall post with two lamps along z; at night their light shows, with moths in it.
static func lamp(gas: Node3D, at: Vector3) -> void:
	var n := Node3D.new()
	n.name = "DoubleLamp"
	n.position = at
	gas.add_child(n)
	var wood := WorldLook.material("planks", 1.6, Color(0.62, 0.54, 0.46))
	_block(n, Vector3(0, 3.6, 0), Vector3(0.3, 7.2, 0.3), wood)
	_solid(n, Vector3(0, 2.0, 0), Vector3(0.32, 4.0, 0.32))
	_block(n, Vector3(0, 6.72, 0), Vector3(0.2, 0.24, 3.6), wood)
	var night := NightLight.new()
	for s: float in [-1.0, 1.0]:
		var head := Vector3(0, 6.7, s * 2.35)
		_block(n, head, Vector3(0.72, 0.32, 1.35), WorldLook.material("planks", 1.6, Color(0.5, 0.42, 0.36)))
		_block(n, head - Vector3(0, 0.17, 0), Vector3(0.6, 0.04, 1.2), clean(Color(0.86, 0.72, 0.46)))
		_block(night, head - Vector3(0, 0.18, 0), Vector3(0.6, 0.04, 1.2), glow(Color(1.0, 0.76, 0.34)))
		_beam(night, head - Vector3(0, 0.2, 0), Vector2(0.3, 0.6), Vector2(1.5, 1.95), 5.2)
		var l := SpotLight3D.new()
		l.position = head - Vector3(0, 0.1, 0)
		l.rotation.x = -PI * 0.5
		l.spot_range = 13.0
		l.spot_angle = 62.0
		l.spot_attenuation = 0.7
		l.light_energy = 7.0
		l.light_color = AMBER
		l.distance_fade_enabled = true
		l.distance_fade_begin = 90.0
		l.distance_fade_length = 30.0
		night.add_child(l)
		for i in 7:
			var moth := _block(night, head, Vector3(0.035, 0.035, 0.035), glow(Color(1.0, 0.9, 0.6)))
			moth.visibility_range_end = 45.0
			moth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			night.moths.append([moth, head - Vector3(0, 0.9 + i * 0.28, 0), 0.25 + 0.09 * i, (0.7 + 0.13 * i) * (1.0 if i % 2 else -1.0), i * 1.7 + s])
	n.add_child(night)


## A beam of light: four sheets that get wider and fade out downwards.
static func _beam(p: Node3D, at: Vector3, top: Vector2, low: Vector2, tall: float) -> void:
	if not WorldLook._materials.has("lamp_beam"):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		m.disable_fog = true
		WorldLook._materials["lamp_beam"] = m
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 8
	for i in 4:
		for k in steps:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var a: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][(i + c.x) % 4]
				var t := float(k + c.y) / steps
				var half := top.lerp(low, t)
				st.set_color(Color(1.0, 0.58, 0.24, 0.34 * pow(1.0 - t, 1.6)))
				st.add_vertex(Vector3(a.x * half.x, -t * tall, a.y * half.y))
	WorldLook.mesh(p, st.commit(), at, WorldLook._materials["lamp_beam"]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Leaves ---

## A few green leaves blown over the yard, thinning out at the edge.
static func leaves(gas: Node3D, at: Vector3, size: Vector2) -> void:
	var m := ShaderMaterial.new()
	m.shader = LEAVES
	m.set_shader_parameter("leaf_tex", load(WorldLook.TEX % "fallen_leaves"))
	m.set_shader_parameter("keep_tex", load(WorldLook.TEX % "fallen_leaves"))
	m.set_shader_parameter("patch_tex", load(WorldLook.TEX % "grass"))
	var plane := PlaneMesh.new()
	plane.size = size
	var mi := WorldLook.mesh(gas, plane, at, m)
	mi.name = "FallenLeaves"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 140.0


## The trees the leaves came from: [x, z, size] round the yard.
static func trees(gas: Node3D, spots: Array) -> void:
	var at: Array = []
	for s: Array in spots:
		at.append(Transform3D(Basis(Vector3.UP, s[0] * 1.7).scaled(Vector3.ONE * s[2]), Vector3(s[0], 0, s[1])))
	WorldLook.plant(gas, at, WorldLook.material("bark", 2.6, Color(1.5, 1.2, 1.0)), [WorldLook.leaf_material(Color(1.1, 1.35, 0.85)), WorldLook.leaf_material(Color(1.25, 1.35, 0.75))], 200.0)
