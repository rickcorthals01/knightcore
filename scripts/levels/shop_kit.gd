class_name ShopKit
extends RefCounted
## What the special shops share (BurgerBar, NightShop): plain and glowing materials, boxes, glass
## walls with a frame, curved roofs, stars and letters.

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
