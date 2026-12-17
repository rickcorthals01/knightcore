class_name OrcKit
extends RefCounted
## Builds rough things (walls, huts, catapults, statues) out of logs, boards, stones and hides, with
## one mesh per material and one solid body, so a whole place costs a handful of draw calls.
##   var k := OrcKit.new(parent, "Forge")
##   k.put(spot, yaw)            # from here on everything is measured from there
##   k.log_(a, b, 0.2, "wood")
##   k.done()

const GREY_WOOD := Color(0.8, 0.74, 0.66)

var parent: Node3D
var name: String
var at := Transform3D.IDENTITY
## How far away it's still drawn (0 = always).
var see := 0.0
var _st: Dictionary = {}
var _body: StaticBody3D
static var _looks: Dictionary = {}


func _init(p: Node3D, n: String) -> void:
	parent = p
	name = n
	_body = StaticBody3D.new()
	_body.name = n + "Solid"


func put(spot: Vector3, yaw: float = 0.0, tilt: Vector3 = Vector3.ZERO) -> void:
	at = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_euler(tilt), spot)


static func look(kind: String) -> Material:
	if _looks.is_empty():
		_looks = {
			"wood": WorldLook.material("dead_wood", 1.9, Color(0.78, 0.66, 0.52), true),
			"dark": WorldLook.material("dead_wood", 1.7, Color(0.42, 0.35, 0.29), true),
			"burnt": WorldLook.material("dead_wood", 1.5, Color(0.17, 0.16, 0.155), true),
			"bone": WorldLook.material("plaster", 1.4, Color(0.8, 0.75, 0.62), true),
			"black": WorldLook.material("rock", 1.6, Color(0.05, 0.05, 0.055), true),
			"stone": WorldLook.material("stone_wall", 3.4, Color(0.66, 0.68, 0.58), true),
			"rubble": WorldLook.material("cliff", 2.6, Color(0.92, 0.92, 0.86), true),
			"iron": WorldLook.material("cliff", 1.1, Color(0.42, 0.37, 0.34), true),
			"rust": WorldLook.material("mud", 1.2, Color(0.95, 0.55, 0.35), true),
			"hide": WorldLook.material("mud", 1.8, Color(1.25, 1.0, 0.78), true),
			"red": WorldLook.material("ash", 1.6, Color(0.85, 0.24, 0.18), true),
			"skin": WorldLook.material("dead_wood", 1.6, Color(0.5, 0.6, 0.36), true),
			"sack": WorldLook.material("dirt", 1.0, Color(0.95, 0.9, 0.75), true),
			"mud": WorldLook.material("mud", 2.4, Color(0.95, 0.88, 0.8), true),
			"straw": WorldLook.material("dead_wood", 0.9, Color(1.1, 0.92, 0.55), true),
			"purple": WorldLook.material("ash", 1.4, Color(0.95, 0.45, 1.3), true),
			"pink": WorldLook.material("ash", 1.4, Color(1.6, 0.6, 0.95), true),
			"blue": WorldLook.material("ash", 1.4, Color(0.6, 0.95, 1.5), true),
			"yellow": WorldLook.material("ash", 1.4, Color(1.7, 1.25, 0.45), true),
			"slab": WorldLook.material("cliff", 2.0, Color(0.2, 0.17, 0.23), true),
		}
		# What they are when you hit them, where the picture doesn't say so (Walls).
		for m: Array in [["iron", "metal"], ["rust", "metal"], ["straw", "leaves"], ["bone", "wood"], ["hide", "cloth"], ["sack", "cloth"],
				["red", "cloth"], ["skin", "cloth"], ["purple", "cloth"], ["pink", "cloth"], ["blue", "cloth"], ["yellow", "cloth"]]:
			(_looks[m[0]] as Material).set_meta("surface", m[1])
	return _looks[kind]


static func glow(color: Color, energy: float) -> StandardMaterial3D:
	var key := "glow%s%s" % [color, energy]
	if not _looks.has(key):
		look("wood")
		var m := StandardMaterial3D.new()
		m.albedo_color = color * 0.6
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = energy
		_looks[key] = m
	return _looks[key]


func _tool(kind: String) -> SurfaceTool:
	if not _st.has(kind):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[kind] = st
	return _st[kind]


## One triangle, seen from the side `out` points to; na, nb, nc: the light's normals.
static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var t := b
		b = c
		c = t
		t = nb
		nb = nc
		nc = t
	st.set_normal(na)
	st.add_vertex(a)
	st.set_normal(nb)
	st.add_vertex(b)
	st.set_normal(nc)
	st.add_vertex(c)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, kind: String) -> void:
	var st := _tool(kind)
	var n := (b - a).cross(c - a).normalized()
	if n == Vector3.ZERO:
		n = (c - a).cross(d - a).normalized()
	if n.dot(out) < 0.0:
		n = -n
	tri(st, a, b, c, out, n, n, n)
	tri(st, a, c, d, out, n, n, n)


## A box; `turn` is yaw, or a Vector3 of angles.
func box(mid: Vector3, size: Vector3, kind: String, turn: Variant = 0.0, hard := false) -> void:
	var b := Basis.from_euler(turn) if turn is Vector3 else Basis(Vector3.UP, float(turn))
	_box(at * Transform3D(b, mid), size, kind)
	if hard:
		solid(mid, size, turn)


func _box(xf: Transform3D, size: Vector3, kind: String) -> void:
	var h := size * 0.5
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = h[(axis + 2) % 3]
			var m := n * h[axis]
			quad(xf * (m - u - v), xf * (m + u - v), xf * (m + u + v), xf * (m - u + v), xf.basis * n, kind)


## A log, pole, spike or horn from a to b, round, with radius r0 at a and r1 at b (or the same).
func log_(a: Vector3, b: Vector3, r0: float, kind: String, r1: float = -1.0, sides: int = 7, hard := false) -> void:
	if r1 < 0.0:
		r1 = r0
	var st := _tool(kind)
	var p := at * a
	var q := at * b
	var dir := (q - p).normalized()
	var x := dir.cross(Vector3(0.31, 0.12, 1.0)).normalized()
	var y := x.cross(dir)
	for i in sides:
		var d0 := x * cos(TAU * i / sides) + y * sin(TAU * i / sides)
		var d1 := x * cos(TAU * (i + 1) / sides) + y * sin(TAU * (i + 1) / sides)
		var mid := d0 + d1
		if r0 > 0.0:
			tri(st, p + d0 * r0, p + d1 * r0, q + d0 * r1, mid, d0, d1, d0)
			tri(st, p, p + d0 * r0, p + d1 * r0, -dir, -dir, -dir, -dir)
		if r1 > 0.0:
			tri(st, p + d1 * r0, q + d1 * r1, q + d0 * r1, mid, d1, d1, d0)
			tri(st, q, q + d0 * r1, q + d1 * r1, dir, dir, dir, dir)
	if hard:
		var shape := CylinderShape3D.new()
		shape.radius = maxf(r0, r1)
		shape.height = a.distance_to(b)
		_shape(shape, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5))


## Several logs in a row: a bent branch, a horn, an arm.
func bent(points: Array, radii: Array, kind: String, sides: int = 7) -> void:
	for i in points.size() - 1:
		log_(points[i], points[i + 1], radii[i], kind, radii[i + 1], sides)
		if i > 0:
			ball(points[i], Vector3.ONE * float(radii[i]) * 0.99, kind, sides, 4)


func ball(mid: Vector3, r: Vector3, kind: String, sides: int = 10, rings: int = 6, turn: Vector3 = Vector3.ZERO) -> void:
	var st := _tool(kind)
	var xf := at * Transform3D(Basis.from_euler(turn) * Basis.from_scale(r), mid)
	var nb := xf.basis.inverse().transposed()
	var p := func(i: int, j: int) -> Vector3:
		var up := PI * j / rings
		return Vector3(sin(up) * cos(TAU * i / sides), cos(up), sin(up) * sin(TAU * i / sides))
	for j in rings:
		for i in sides:
			var c: Array = [p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1)]
			var out: Vector3 = nb * (c[0] + c[1] + c[2] + c[3])
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				if (j == 0 and t[1] == 1) or (j == rings - 1 and t[1] == 2):
					continue
				tri(st, xf * c[t[0]], xf * c[t[1]], xf * c[t[2]], out, (nb * c[t[0]]).normalized(), (nb * c[t[1]]).normalized(), (nb * c[t[2]]).normalized())


## Cloth or hide: a thin sheet you see from both sides.
func sheet(a: Vector3, b: Vector3, c: Vector3, d: Vector3, kind: String) -> void:
	var p := [at * a, at * b, at * c, at * d]
	var n: Vector3 = ((p[1] - p[0]) as Vector3).cross(p[3] - p[0]).normalized()
	if n == Vector3.ZERO:
		n = ((p[2] - p[0]) as Vector3).cross(p[3] - p[0]).normalized()
	quad(p[0] + n * 0.02, p[1] + n * 0.02, p[2] + n * 0.02, p[3] + n * 0.02, n, kind)
	quad(p[0] - n * 0.02, p[1] - n * 0.02, p[2] - n * 0.02, p[3] - n * 0.02, -n, kind)


## A wheel lying along its axle (local x after `turn`).
func wheel(mid: Vector3, r: float, kind: String, turn: Vector3 = Vector3.ZERO) -> void:
	var b := Basis.from_euler(turn)
	var ax := b.x
	var n := 10
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var d0 := b.y * cos(a0) + b.z * sin(a0)
		var d1 := b.y * cos(a1) + b.z * sin(a1)
		log_(mid + d0 * r, mid + d1 * r, r * 0.13, kind, -1.0, 5)
		if i % 2 == 0:
			log_(mid, mid + d0 * r, r * 0.07, kind, -1.0, 4)
	log_(mid - ax * r * 0.22, mid + ax * r * 0.22, r * 0.2, kind)


## A skull looking along +z after `turn`.
func skull(mid: Vector3, size: float, turn: Vector3 = Vector3.ZERO, horns := false) -> void:
	var was := at
	at = at * Transform3D(Basis.from_euler(turn) * Basis.from_scale(Vector3.ONE * size), mid)
	ball(Vector3(0, 0.1, -0.05), Vector3(0.34, 0.34, 0.4), "bone", 9, 6)
	box(Vector3(0, -0.13, 0.17), Vector3(0.46, 0.24, 0.3), "bone")
	box(Vector3(0, -0.34, 0.17), Vector3(0.34, 0.14, 0.26), "bone")
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * 0.13, 0.02, 0.31), Vector3(0.16, 0.16, 0.07), "black")
		if horns:
			bent([Vector3(s * 0.26, 0.2, 0), Vector3(s * 0.62, 0.3, 0.05), Vector3(s * 0.78, 0.62, 0.15)], [0.1, 0.075, 0.0], "bone", 6)
	box(Vector3(0, -0.12, 0.325), Vector3(0.07, 0.1, 0.03), "black")
	at = was


## A stone, chipped flat on its sides.
func stone(mid: Vector3, size: Vector3, turn: float, kind: String = "rubble", hard := false) -> void:
	var mesh: Mesh = ForestLook.boulders()[absi(int(turn * 7.0)) % 3][0]
	var xf := at * Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(size), mid)
	var f := mesh.get_faces()
	var st := _tool(kind)
	for i in range(0, f.size(), 3):
		var a := xf * f[i]
		var b := xf * f[i + 1]
		var c := xf * f[i + 2]
		var out := (a + b + c) / 3.0 - xf.origin
		var n := (b - a).cross(c - a).normalized()
		if n.dot(out) < 0.0:
			n = -n
		tri(st, a, b, c, out, n, n, n)
	if hard:
		solid(mid, size * 0.8, turn)


# --- Solid parts ------------------------------------------------------------------------------------

func solid(mid: Vector3, size: Vector3, turn: Variant = 0.0) -> void:
	var shape := BoxShape3D.new()
	shape.size = size.abs()
	_shape(shape, Transform3D(Basis.from_euler(turn) if turn is Vector3 else Basis(Vector3.UP, float(turn)), mid))


func solid_round(foot: Vector3, r: float, tall: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = tall
	_shape(shape, Transform3D(Basis.IDENTITY, foot + Vector3(0, tall * 0.5, 0)))


func _shape(shape: Shape3D, xf: Transform3D) -> void:
	var col := CollisionShape3D.new()
	col.shape = shape
	col.transform = at * xf
	_body.add_child(col)


## Puts it all in the world. `mats`: other materials by name, for kinds look() doesn't know.
func done(mats: Dictionary = {}) -> void:
	for kind: String in _st:
		var mi := MeshInstance3D.new()
		mi.name = name + kind.capitalize()
		mi.mesh = (_st[kind] as SurfaceTool).commit()
		mi.material_override = mats[kind] if mats.has(kind) else look(kind)
		mi.add_to_group("no_merge")
		if see > 0.0:
			mi.visibility_range_end = see
		parent.add_child(mi)
	if _body.get_child_count() > 0:
		parent.add_child(_body)
	else:
		_body.free()
	_st.clear()
