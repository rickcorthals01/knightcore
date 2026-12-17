class_name ShopKit
extends RefCounted
## What the special shops share (BurgerBar, NightShop, GasStation): plain and glowing materials, boxes,
## glass walls with a frame, curved roofs, stars, letters, posters, and shelves full of products.

const GOODS := preload("res://assets/textures/shop/goods.png")
const POSTERS := preload("res://assets/textures/shop/posters.png")
## The labels of what's really for sale (tools/make_shop_pictures.gd).
const SMOKES := 0
const BEER := 1
const ENERGY := 2


## Turns slowly (the burgers on show). A node with a script, so MeshMerge leaves what's on it alone.
class Turntable extends Node3D:
	var speed := 0.5
	func _process(delta: float) -> void:
		rotation.y += speed * delta


# --- Materials and shapes ---

static func paint(c: Color) -> StandardMaterial3D:
	return WorldLook.material("plaster", 3.0, c)


## The same without any stains: the clean walls and steel inside.
static func clean(c: Color) -> StandardMaterial3D:
	var key := "clean%s" % c
	if not WorldLook._materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 1.0
		m.metallic_specular = 0.1
		WorldLook._materials[key] = m
	return WorldLook._materials[key]


## Lit by itself: lamps and screens.
static func glow(c: Color) -> StandardMaterial3D:
	var key := "glow%s" % c
	if not WorldLook._materials.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		WorldLook._materials[key] = m
	return WorldLook._materials[key]


static func pane() -> StandardMaterial3D:
	if not WorldLook._materials.has("pane"):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.7, 0.9, 1.0, 0.1)
		m.roughness = 0.1
		WorldLook._materials["pane"] = m
	return WorldLook._materials["pane"]


static func _block(p: Node3D, at: Vector3, size: Vector3, mat: Material, solid: bool = false) -> MeshInstance3D:
	var m := WorldLook.mesh(p, WorldLook.slab(size), at, mat)
	if solid:
		_solid(p, at, size)
		p.get_child(-1).set_meta("mat", mat)  # what your footsteps sound like (Footing)
	return m


static func _solid(p: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	p.add_child(body)


static func _round(p: Node3D, at: Vector3, r_top: float, r_low: float, tall: float, mat: Material, sides: int = 10, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_low
	c.height = tall
	c.radial_segments = sides
	c.rings = 1
	return WorldLook.mesh(p, c, at, mat, turn)


## A flat five-pointed star facing +Z.
static func star(p: Node3D, at: Vector3, r: float, mat: Material, turn: Vector3 = Vector3.ZERO) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := func(i: int, z: float) -> Vector3:
		var a := TAU * i / 10.0
		return Vector3(sin(a), cos(a), 0) * r * (1.0 if i % 2 == 0 else 0.46) + Vector3(0, 0, z)
	for i in 10:
		for v: Vector3 in [Vector3(0, 0, r * 0.22), tip.call(i, 0.0), tip.call(i + 1, 0.0), Vector3(0, 0, -r * 0.22), tip.call(i + 1, 0.0), tip.call(i, 0.0)]:
			st.add_vertex(v)
	st.generate_normals()
	st.index()
	WorldLook.mesh(p, st.commit(), at, mat, turn)



# --- Walls and roofs ---

## One wall from a to c (seen from outside, left to right), with holes: [from, to, low, high, glass?],
## metres along the wall and heights. look: tall, low (the material up to low_top), high, trim, inside, stripe.
static func wall(b: Node3D, a: Vector2, c: Vector2, holes: Array, look: Dictionary) -> void:
	var w := Node3D.new()
	var along := (c - a).normalized()
	w.position = Vector3(a.x, 0, a.y)
	w.rotation.y = -atan2(along.y, along.x)
	b.add_child(w)
	var long := a.distance_to(c)
	var x := 0.0
	for h: Array in holes:
		_piece(w, x, h[0], 0.0, look.tall, long, look)
		_piece(w, h[0], h[1], 0.0, h[2], long, look)
		_piece(w, h[0], h[1], h[3], look.tall, long, look)
		x = h[1]
		var mid: float = (h[0] + h[1]) * 0.5
		var wide: float = h[1] - h[0]
		var tall: float = h[3] - h[2]
		var trim: Material = look.trim
		for s: float in [-1.0, 1.0]:
			_block(w, Vector3(mid + s * wide * 0.5, h[2] + tall * 0.5, -0.12), Vector3(0.2, tall + 0.2, 0.42), trim)
		_block(w, Vector3(mid, h[3], -0.12), Vector3(wide + 0.2, 0.2, 0.42), trim)
		if h[2] > 0.3:
			_block(w, Vector3(mid, h[2], -0.08), Vector3(wide + 0.3, 0.14, 0.56), trim)
		if h[4]:
			var glass := _block(w, Vector3(mid, h[2] + tall * 0.5, -0.15), Vector3(wide, tall, 0.04), pane(), true)
			glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bars := roundi(wide / 2.4)
			for i in range(1, bars):
				_block(w, Vector3(h[0] + wide * i / bars, h[2] + tall * 0.5, -0.15), Vector3(0.09, tall, 0.12), trim)
	_piece(w, x, long, 0.0, look.tall, long, look)


## A solid part of a wall.
static func _piece(w: Node3D, x0: float, x1: float, y0: float, y1: float, long: float, look: Dictionary) -> void:
	if x1 - x0 < 0.01 or y1 - y0 < 0.01:
		return
	var mid := (x0 + x1) * 0.5
	_solid(w, Vector3(mid, (y0 + y1) * 0.5, -0.15), Vector3(x1 - x0, y1 - y0, 0.3))
	var split: float = look.low_top
	if y0 < split:
		var top := minf(y1, split)
		_block(w, Vector3(mid, (y0 + top) * 0.5, -0.125), Vector3(x1 - x0, top - y0, 0.25), look.low)
	if y1 > split:
		var low := maxf(y0, split)
		_block(w, Vector3(mid, (low + y1) * 0.5, -0.15), Vector3(x1 - x0, y1 - low, 0.2), look.high)
	# (The lining stops short of the corners, or it shows outside.)
	var in0 := maxf(x0, 0.26)
	var in1 := minf(x1, long - 0.26)
	_block(w, Vector3((in0 + in1) * 0.5, (y0 + y1) * 0.5, -0.275), Vector3(in1 - in0, y1 - y0, 0.05), look.inside)
	if look.has("stripe") and y0 <= split and y1 > 1.5:
		_block(w, Vector3((in0 + in1) * 0.5, 1.4, -0.3), Vector3(in1 - in0, 0.14, 0.03), look.stripe)


## A roof with four sides. rings: [how far past the walls, height, how much the corners turn up].
static func hip_roof(b: Node3D, size: Vector2, rings: Array, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts := 10
	var point := func(side: int, k: int, t: float) -> Vector3:  # t -1..1 along the side
		var half := Vector2(maxf(size.x * 0.5 + rings[k][0], 0.0), maxf(size.y * 0.5 + rings[k][0], 0.0))
		var along := half.x if side % 2 == 0 else half.y
		var out := half.y if side % 2 == 0 else half.x
		return Vector3(t * along, rings[k][1] + rings[k][2] * absf(t * t * t), out).rotated(Vector3.UP, side * PI * 0.5)
	for side in 4:
		var dir := Vector3(1, 0, 0).rotated(Vector3.UP, side * PI * 0.5)
		var v := 0.0
		for k in rings.size() - 1:
			var next := v + Vector2(rings[k + 1][0] - rings[k][0], rings[k + 1][1] - rings[k][1]).length() / 1.9
			for i in parts:
				var t0 := -1.0 + 2.0 * i / parts
				var t1 := -1.0 + 2.0 * (i + 1) / parts
				var p: Array = [point.call(side, k, t0), point.call(side, k, t1), point.call(side, k + 1, t1), point.call(side, k + 1, t0)]
				for n: int in [0, 2, 1, 0, 3, 2]:  # (clockwise from outside)
					st.set_smooth_group(side)
					st.set_uv(Vector2((p[n] as Vector3).dot(dir) / 1.9, -(v if n < 2 else next)))
					st.add_vertex(p[n])
			v = next
	st.generate_normals()
	st.index()
	WorldLook.mesh(b, st.commit(), Vector3.ZERO, mat)


static func letters(p: Node3D, text: String, at: Vector3, size: int, color: Color = Color(1.0, 0.88, 0.3), rot_y: float = 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = size / 5
	l.outline_modulate = Color(0.2, 0.06, 0.3)
	l.modulate = color
	l.position = at
	l.rotation.y = rot_y
	l.double_sided = false
	p.add_child(l)
	return l


# --- Light and pictures ---

static func _lamp(p: Node3D, at: Vector3, far: float, power: float, color: Color) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.omni_range = far
	l.light_energy = power
	l.light_color = color
	p.add_child(l)
	return l


## Glowing letters with a soft edge in the same colour.
static func neon(p: Node3D, text: String, at: Vector3, size: int, color: Color, rot_y: float = 0.0) -> void:
	var l := letters(p, text, at, size, color.lightened(0.55), rot_y)
	l.outline_size = size / 4
	l.outline_modulate = Color(color, 0.75)


static func poster(p: Node3D, at: Vector3, which: int, rot_y: float, tall: float) -> void:
	var m := QuadMesh.new()
	m.size = Vector2(tall * 0.75, tall)
	var key := "poster%d" % which
	if not WorldLook._materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = POSTERS
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		mat.uv1_scale = Vector3(0.25, 1, 1)
		mat.uv1_offset = Vector3(0.25 * which, 0, 0)
		mat.roughness = 1.0
		mat.set_meta("merge_shared", true)
		WorldLook._materials[key] = mat
	WorldLook.mesh(p, m, at, WorldLook._materials[key], Vector3(0, rot_y, 0))


# --- Products ---

static func _goods() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _put_goods(p: Node3D, st: SurfaceTool, lit: bool = false) -> void:
	var key := "goods%s" % lit
	if not WorldLook._materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = GOODS
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.roughness = 1.0
		m.set_meta("merge_shared", true)
		if lit:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		WorldLook._materials[key] = m
	st.index()
	var mi := WorldLook.mesh(p, st.commit(), Vector3.ZERO, WorldLook._materials[key])
	mi.visibility_range_end = 60.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## One side of a product. p: top left, top right, bottom right, bottom left, seen from outside.
static func _side(st: SurfaceTool, t: Transform3D, p: Array, label: int, part: Rect2 = Rect2(0, 0, 1, 1)) -> void:
	var n := (t.basis * ((p[2] - p[0]) as Vector3).cross(p[1] - p[0])).normalized()
	var at := Vector2(label % 8, label / 8)
	var uv: Array = [part.position, Vector2(part.end.x, part.position.y), part.end, Vector2(part.position.x, part.end.y)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_uv((at + (uv[i] as Vector2) * 0.96 + Vector2.ONE * 0.02) / Vector2(8, 4))
		st.add_vertex(t * (p[i] as Vector3))


## A box standing on t, its label to +Z.
static func _pack(st: SurfaceTool, t: Transform3D, s: Vector3, label: int) -> void:
	var x := s.x * 0.5
	var z := s.z * 0.5
	var y := s.y
	_side(st, t, [Vector3(-x, y, z), Vector3(x, y, z), Vector3(x, 0, z), Vector3(-x, 0, z)], label)
	_side(st, t, [Vector3(x, y, z), Vector3(x, y, -z), Vector3(x, 0, -z), Vector3(x, 0, z)], label, Rect2(0.0, 0, 0.12, 1))
	_side(st, t, [Vector3(-x, y, -z), Vector3(-x, y, z), Vector3(-x, 0, z), Vector3(-x, 0, -z)], label, Rect2(0.0, 0, 0.12, 1))
	_side(st, t, [Vector3(-x, y, -z), Vector3(x, y, -z), Vector3(x, y, z), Vector3(-x, y, z)], label, Rect2(0.1, 0.02, 0.8, 0.1))


static func _can(st: SurfaceTool, t: Transform3D, r: float, tall: float, label: int) -> void:
	for i in 6:
		var a0 := PI * (1.0 - i / 3.0) + PI * 0.5 - PI
		var a1 := a0 - PI / 3.0
		a0 += PI * 0.5
		a1 += PI * 0.5
		var p0 := Vector3(cos(a0) * r, 0, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, 0, sin(a1) * r)
		var up := Vector3(0, tall, 0)
		_side(st, t, [p0 + up, p1 + up, p1, p0], label, Rect2(float(i % 3) / 3.0, 0, 1.0 / 3.0, 1))
		_side(st, t, [up, p1 + up, p0 + up, up], label, Rect2(0.4, 0.02, 0.1, 0.05))


## A row of products `long` metres wide on a shelf `room` metres high, standing on t.
static func _row(st: SurfaceTool, t: Transform3D, long: float, room: float, rng: RandomNumberGenerator) -> void:
	var x := -long * 0.5 + 0.04
	while x < long * 0.5 - 0.12:
		var label := rng.randi_range(0, 31)
		var kind := rng.randi_range(0, 3)
		var wide := [0.1, 0.13, 0.17, 0.21][rng.randi_range(0, 3)] as float if kind > 0 else 0.13
		var tall := minf(wide * rng.randf_range(1.0, 1.7), room - 0.06)
		for i in rng.randi_range(2, 5):  # a few of the same next to each other
			if x + wide > long * 0.5 - 0.02:
				break
			if rng.randf() < 0.05:  # sold
				x += wide + 0.02
				continue
			var at := t * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)), Vector3(x + wide * 0.5, 0, rng.randf_range(-0.03, 0.03)))
			if kind == 0:
				_can(st, at, 0.06, minf(0.18, room - 0.04), label)
				if room > 0.42:
					_can(st, at.translated_local(Vector3(0, 0.185, 0)), 0.06, 0.18, label)
			else:
				_pack(st, at, Vector3(wide, tall, 0.2), label)
				if tall * 2.0 < room - 0.06 and rng.randf() < 0.85:
					_pack(st, at.translated_local(Vector3(0, tall + 0.005, 0)), Vector3(wide, tall, 0.2), label)
			x += wide + 0.015
		x += 0.02


## Shelves with one open side (+Z of the turn): boards, price strips and products.
static func _shelves(b: Node3D, st: SurfaceTool, at: Vector3, rot_y: float, long: float, tall: float, rng: RandomNumberGenerator, metal: Material = null, back: Material = null) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = rot_y
	b.add_child(n)
	metal = metal if metal else clean(Color(0.5, 0.56, 0.54))
	back = back if back else clean(Color(0.3, 0.35, 0.34))
	_block(n, Vector3(0, tall * 0.5, -0.24), Vector3(long, tall, 0.04), back)
	for s: float in [-1.0, 1.0]:
		_block(n, Vector3(s * long * 0.5, tall * 0.5, 0.0), Vector3(0.04, tall, 0.5), metal)
	var floors := roundi((tall - 0.12) / 0.42)
	var room := (tall - 0.12) / floors
	for i in floors:
		var y := 0.12 + room * i
		_block(n, Vector3(0, y - 0.02, 0.01), Vector3(long, 0.04, 0.48), metal)
		_block(n, Vector3(0, y - 0.025, 0.26), Vector3(long, 0.06, 0.02), clean(Color(0.93, 0.95, 0.85)))
		_row(st, n.transform * Transform3D(Basis(), Vector3(0, y, 0.1)), long - 0.06, room - 0.04, rng)
	_solid(n, Vector3(0, tall * 0.5, 0), Vector3(long, tall, 0.52))
