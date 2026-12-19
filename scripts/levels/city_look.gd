class_name CityLook
extends Node3D
## The City's version of the smooth style (GDD §30.3), after your three City pictures: stone below and
## leaning timber above, pointed slate roofs gone green, round towers, mossy cobbles, warm windows and
## a castle over it all, under a purple-blue night. City decides where everything is and what you bump
## into; this only says what it looks like.
##
## Houses are made of "kits": {texture name: SurfaceTool}. A few dozen terrace houses are made once and
## then copied into big patches, so a whole street is a handful of draw calls.

const ROAD := preload("res://assets/shaders/city_road.gdshader")
const GROUND := preload("res://assets/shaders/city_ground.gdshader")

## Metres one picture covers.
const TILES := {"stone_wall": 2.4, "roof": 2.6, "planks": 1.3, "plaster": 3.2, "cobble": 3.2, "rock": 1.9, "moss": 5.0, "hedge": 1.6, "dirt": 3.6, "grass": 4.5}

## What each plain colour of the grey-box becomes: [texture, tint].
const CLOTHES := {
	City.COBBLE: ["cobble", Color(0.78, 0.82, 0.74)],
	City.ASPHALT: ["cobble", Color(0.62, 0.64, 0.66)],
	City.PAVEMENT: ["rock", Color(1.0, 1.0, 0.95)],
	City.STONE: ["stone_wall", Color(1.0, 0.97, 0.82)],
	City.DARK_STONE: ["stone_wall", Color(0.84, 0.83, 0.7)],
	City.STATUE: ["rock", Color(1.0, 1.0, 0.95)],
	City.BELFRY: ["stone_wall", Color(1.0, 0.9, 0.74)],
	City.DIRT: ["dirt", Color(0.5, 0.56, 0.56)],
	City.GRASS: ["grass", Color(1, 1, 1)],
	City.ROOF: ["roof", Color(0.78, 1.0, 0.76)],
	City.SLATE: ["roof", Color(0.85, 0.9, 1.0)],
	City.FLOOR: ["planks", Color(0.6, 0.48, 0.38)],
}
const WOOD := Color(0.4, 0.29, 0.21)
const SLATES := [Color(0.72, 1.0, 0.7), Color(0.82, 1.0, 0.82), Color(0.85, 0.9, 1.0), Color(0.98, 0.9, 0.8)]
const STONES := [Color(1.0, 0.97, 0.8), Color(0.84, 0.88, 0.7), Color(0.9, 0.84, 0.78), Color(1.0, 0.9, 0.7)]
const PLASTERS := [Color(0.84, 0.8, 0.68), Color(0.72, 0.72, 0.68), Color(0.8, 0.7, 0.52), Color(0.66, 0.7, 0.74), Color(0.74, 0.6, 0.5)]

## The terrace houses: widths, and how many looks of each width and height.
const WIDTHS := [7.0, 8.3, 9.6]
const LOOKS := 4
const DEEP := 11.0
const PATCH := 60.0
const DETAIL_FAR := 150.0

## The City's mood fades in over this many metres before its edge.
const MOOD := 70.0

static var _materials: Dictionary = {}
static var _boxes: Dictionary = {}
static var _houses: Dictionary = {}
static var _road_mat: ShaderMaterial
static var _ground_mat: ShaderMaterial
static var _water_mat: ShaderMaterial

var _patches: Dictionary = {}
var _paths: SurfaceTool


# --- Materials --------------------------------------------------------------------------------------

## [texture, tint] for a grey-box colour.
static func clothes(c: Color) -> Array:
	if CLOTHES.has(c):
		return CLOTHES[c]
	if c.h > 0.03 and c.h < 0.13 and c.s > 0.38 and c.v < 0.7:
		return ["planks", TownLook._lift(c, 1.3).lerp(Color(0.5, 0.43, 0.36), 0.45)]
	if c.h > 0.62 and c.h < 0.85 and c.s > 0.3:  # the wizards
		return ["stone_wall", TownLook._lift(c, 1.5).lerp(Color(0.9, 0.85, 0.8), 0.35)]
	if c.h > 0.2 and c.h < 0.45 and c.s > 0.3 and c.v < 0.45:
		return ["hedge", TownLook._lift(c, 1.9)]
	if (c.h < 0.03 or c.h > 0.94) and c.s > 0.45 and c.v < 0.45:
		return ["roof", Color(1.0, 0.75, 0.7)]
	if c.s < 0.22 and c.v < 0.72:
		return ["stone_wall", TownLook._lift(c, 1.6)]
	return ["plaster", TownLook._lift(c, 0.92)]


## For things without picture coordinates of their own (doors, counters).
static func material(c: Color) -> StandardMaterial3D:
	var k := clothes(c)
	return WorldLook.material(k[0], TILES[k[0]], k[1])


## For this file's own meshes, whose coordinates are in pictures.
static func uv(file: String, tint: Color) -> StandardMaterial3D:
	var key := "%s%s" % [file, tint]
	if not _materials.has(key):
		var m := WorldLook.material(file, 1.0, tint).duplicate() as StandardMaterial3D
		m.uv1_triplanar = false
		m.uv1_scale = Vector3.ONE
		_materials[key] = m
	return _materials[key]


## For kits: the tint is in the corners' colours.
static func kit_material(file: String) -> Material:
	if file == "glass":
		return WorldLook.glass()
	if file == "leaves":
		return WorldLook.leaf_material(Color(0.5, 0.75, 0.5))
	var key := "kit" + file
	if not _materials.has(key):
		var m: StandardMaterial3D
		if file == "dark":
			m = StandardMaterial3D.new()
			m.albedo_color = Color(0.1, 0.12, 0.17)
			m.roughness = 0.3
		else:
			m = uv(file, Color.WHITE).duplicate()
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			if file == "roof":
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials[key] = m
	return _materials[key]


static func road_material() -> ShaderMaterial:
	if _road_mat == null:
		_road_mat = ShaderMaterial.new()
		_road_mat.shader = ROAD
		for t: Array in [["stone_tex", "cobble"], ["dirt_tex", "dirt"], ["moss_tex", "moss"], ["grass_tex", "grass"]]:
			_road_mat.set_shader_parameter(t[0], load(WorldLook.TEX % t[1]))
	return _road_mat


static func ground_material() -> ShaderMaterial:
	if _ground_mat == null:
		_ground_mat = ShaderMaterial.new()
		_ground_mat.shader = GROUND
		for t: Array in [["grass_tex", "grass"], ["moss_tex", "moss"], ["quay_tex", "stone_wall"]]:
			_ground_mat.set_shader_parameter(t[0], load(WorldLook.TEX % t[1]))
	return _ground_mat


static func water_material() -> ShaderMaterial:
	if _water_mat == null:
		_water_mat = ShaderMaterial.new()
		_water_mat.shader = ForestLook.POND
		_water_mat.set_shader_parameter("pond_tex", load(WorldLook.TEX % "pond"))
	return _water_mat


# --- Shapes -----------------------------------------------------------------------------------------

static func _st(kit: Dictionary, file: String) -> SurfaceTool:
	if not kit.has(file):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		kit[file] = st
	return kit[file]


## Four corners in a ring, seen from the side `out` points to.
static func _quad(st: SurfaceTool, p: Array, uvs: Array, out: Vector3) -> void:
	var front: bool = ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).dot(out) < 0.0
	st.set_normal(out)
	for k: int in ([0, 1, 2, 0, 2, 3] if front else [0, 2, 1, 0, 3, 2]):
		st.set_uv(uvs[k])
		st.add_vertex(p[k])


## How many pictures fit on `long` metres: a whole number on long walls, so pieces of wall join up.
static func _fit(long: float, tile: float) -> float:
	return float(roundi(long / tile)) if long > tile * 1.5 else long / tile


## A box whose pictures lie straight on it, however it's turned. Boards run along its longest side.
static func add_box(kit: Dictionary, file: String, at: Transform3D, size: Vector3, tint: Color) -> void:
	var st := _st(kit, file)
	st.set_color(tint)
	var tile: float = TILES.get(file, 1.0)
	var h := size * 0.5
	var boards := file == "planks"
	for f: Array in [[Vector3(0, 0, 1), 0, 1], [Vector3(0, 0, -1), 0, 1], [Vector3(1, 0, 0), 2, 1], [Vector3(-1, 0, 0), 2, 1], [Vector3(0, 1, 0), 0, 2], [Vector3(0, -1, 0), 0, 2]]:
		var n: Vector3 = f[0]
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		a[f[1]] = h[f[1]]
		b[f[2]] = h[f[2]]
		var u := _fit(size[f[1]], tile)
		var v := size[f[2]] / tile
		var uvs := [Vector2(0, 0), Vector2(u, 0), Vector2(u, v), Vector2(0, v)]
		if boards and size[f[1]] > size[f[2]]:
			uvs = [Vector2(0, 0), Vector2(0, u), Vector2(v, u), Vector2(v, 0)]
		var c := n * h
		_quad(st, [at * (c - a + b), at * (c + a + b), at * (c + a - b), at * (c - a - b)], uvs, (at.basis * n).normalized())


static func _put(kit: Dictionary, file: String, at: Vector3, size: Vector3, tint: Color) -> void:
	add_box(kit, file, Transform3D(Basis.IDENTITY, at), size, tint)


## A beam from a to b.
static func _beam(kit: Dictionary, file: String, a: Vector3, b: Vector3, thick: float, tall: float, tint: Color) -> void:
	var d := (b - a).normalized()
	var side := Vector3(0, 0, 1) if absf(d.z) < 0.7 else Vector3(1, 0, 0)
	var up := d.cross(side).normalized()
	add_box(kit, file, Transform3D(Basis(side.slide(d).normalized(), up, side.slide(d).normalized().cross(up)), (a + b) * 0.5), Vector3(thick, tall, a.distance_to(b)), tint)


## Something round: rings of [radius, height] from the bottom up.
static func lathe(kit: Dictionary, file: String, at: Vector3, rings: Array, sides: int, tint: Color, rough: float = 0.0) -> void:
	var st := _st(kit, file)
	st.set_color(tint)
	var tile: float = TILES.get(file, 1.0)
	var widest := 0.0
	for r: Array in rings:
		widest = maxf(widest, r[0])
	var around := maxf(1.0, roundf(TAU * widest / tile))
	var v := 0.0
	for k in rings.size() - 1:
		var r0: float = rings[k][0]
		var r1: float = rings[k + 1][0]
		var y0: float = rings[k][1]
		var y1: float = rings[k + 1][1]
		var long := Vector2(r1 - r0, y1 - y0).length()
		var v1 := v + long / tile
		var slope := Vector2(y1 - y0, r0 - r1).normalized()  # the way it faces: out and up
		for i in sides:
			var a0 := TAU * i / sides
			var a1 := TAU * (i + 1) / sides
			var w0 := 1.0 + rough * sin(a0 * 3.0 + k) + rough * sin(a0 * 5.0)
			var w1 := 1.0 + rough * sin(a1 * 3.0 + k) + rough * sin(a1 * 5.0)
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var n0 := (d0 * slope.x + Vector3.UP * slope.y).normalized()
			var n1 := (d1 * slope.x + Vector3.UP * slope.y).normalized()
			var p := [d0 * r0 * w0 + Vector3(0, y0, 0), d0 * r1 * w0 + Vector3(0, y1, 0), d1 * r1 * w1 + Vector3(0, y1, 0), d1 * r0 * w1 + Vector3(0, y0, 0)]
			var uvs := [Vector2(a0, -v), Vector2(a0, -v1), Vector2(a1, -v1), Vector2(a1, -v)]
			var ns := [n0, n0, n1, n1]
			for c: int in [0, 1, 2, 0, 2, 3]:
				st.set_uv(Vector2(uvs[c].x / TAU * around, uvs[c].y))
				st.set_normal(ns[c])
				st.add_vertex(at + p[c])
		v = v1


## A pointed hat of a roof that flares out at the bottom.
static func spire(kit: Dictionary, at: Vector3, r: float, tall: float, sides: int, tint: Color) -> void:
	lathe(kit, "roof", at, [[r * 0.8, 0.02], [r * 1.14, 0.0], [r * 0.74, tall * 0.2], [r * 0.4, tall * 0.5], [r * 0.16, tall * 0.8], [0.0, tall]], sides, tint)
	_beam(kit, "dark", at + Vector3(0, tall - 0.1, 0), at + Vector3(0, tall + maxf(0.6, tall * 0.12), 0), 0.07, 0.07, Color.WHITE)


static func commit(kit: Dictionary) -> Dictionary:
	var out := {}
	for file: String in kit:
		var st: SurfaceTool = kit[file]
		st.index()
		out[file] = st.commit()
	return out


## A box or a tube for City's own building blocks: [mesh, material].
static func block(size: Vector3, color: Color) -> Array:
	var k := clothes(color)
	var key := [size.snapped(Vector3.ONE * 0.001), k[0]]
	if not _boxes.has(key):
		var kit := {}
		add_box(kit, k[0], Transform3D.IDENTITY, size, Color.WHITE)
		_boxes[key] = (kit[k[0]] as SurfaceTool).commit()
	return [_boxes[key], uv(k[0], k[1])]


static func tube(r_top: float, r_bottom: float, height: float, sides: int, color: Color) -> Array:
	var k := clothes(color)
	var kit := {}
	var h := height * 0.5
	var rings := [[r_bottom, -h], [r_top, h]]
	if r_top > 0.05:
		rings.append([0.0, h + 0.001])
	lathe(kit, k[0], Vector3.ZERO, rings, sides, Color.WHITE)
	return [(kit[k[0]] as SurfaceTool).commit(), uv(k[0], k[1])]


# --- Parts of a house -------------------------------------------------------------------------------

## A roof with its ridge along z over walls `w` wide from z0 to z1, its walls' gables, and boards along
## its edges. `at` turns or moves the whole roof.
static func roof(kit: Dictionary, at: Transform3D, w: float, z0: float, z1: float, y: float, rise: float, eave: float, over: float, tint: Color, wall: String, wall_tint: Color, sway: float = 0.0) -> void:
	y -= 0.25  # (it curves up a little by the walls)
	var half := w * 0.5 + eave
	var across := 5
	var along := 4
	var high := func(t: float) -> float: return rise * pow(1.0 - t, 1.3)
	var point := func(side: float, t: float, k: float) -> Vector3:  # k 0..1 along the ridge
		var reach := lerpf(over, over * 0.45, t)
		var e := 2.0 * k - 1.0
		return Vector3(side * t * half + sway * (1.0 - t) * e, y + high.call(t) + (1.0 - t) * (e * e * 0.4 - 0.15), lerpf(z0 - reach, z1 + reach, k))
	var st := _st(kit, "roof")
	st.set_color(tint)
	var tile: float = TILES["roof"]
	var slope := Vector2(half, rise).length() / tile
	var long := (z1 - z0) / tile
	for side: float in [-1.0, 1.0]:
		for i in across:
			for j in along:
				var c := []
				var uvs := []
				for q: Vector2 in [Vector2(i, j), Vector2(i, j + 1), Vector2(i + 1, j + 1), Vector2(i + 1, j)]:
					c.append(at * (point.call(side, q.x / across, q.y / along) as Vector3))
					uvs.append(Vector2(q.y / along * long, q.x / across * slope))
				var n: Vector3 = ((c[1] - c[0]) as Vector3).cross(c[2] - c[0]).normalized()
				_quad(st, c, uvs, n if n.dot(at.basis.y) > 0.0 else -n)
	var boards := _st(kit, "planks")
	for side: float in [-1.0, 1.0]:
		for k: float in [0.0, 1.0]:
			var zn := at.basis * Vector3(0, 0, 2.0 * k - 1.0)
			boards.set_color(WOOD)
			for i in across:
				var a: Vector3 = point.call(side, float(i) / across, k)
				var b: Vector3 = point.call(side, float(i + 1) / across, k)
				var drop := Vector3(0, -0.36, 0)
				var put := Vector3(0, 0.06, (2.0 * k - 1.0) * 0.03)
				_quad(boards, [at * (a + put), at * (b + put), at * (b + put + drop), at * (a + put + drop)], [Vector2(0, 0), Vector2(0, 1), Vector2(0.28, 1), Vector2(0.28, 0)], zn)
	# The walls under it, front and back.
	var ws := _st(kit, wall)
	ws.set_color(wall_tint)
	var wt: float = TILES[wall]
	for k: float in [0.0, 1.0]:
		var z := z0 if k < 0.5 else z1
		var zn := at.basis * Vector3(0, 0, 2.0 * k - 1.0)
		for i in 8:
			var x0 := -w * 0.5 + w * i / 8.0
			var x1 := x0 + w / 8.0
			var y0: float = high.call(absf(x0) / half) - 0.06
			var y1: float = high.call(absf(x1) / half) - 0.06
			_quad(ws, [at * Vector3(x0, y - 0.3, z), at * Vector3(x0, y + y0, z), at * Vector3(x1, y + y1, z), at * Vector3(x1, y - 0.3, z)],
				[Vector2(x0, 0.3) / wt, Vector2(x0, -y0) / wt, Vector2(x1, -y1) / wt, Vector2(x1, 0.3) / wt], zn)


## A window on a wall; `at` has its z pointing out of the wall. The glass goes in `shell` (you see the
## lights from far away), the rest in `detail`.
static func window(shell: Dictionary, detail: Dictionary, at: Transform3D, w: float, h: float, arched: bool, lit: bool, edge: String, edge_tint: Color) -> void:
	var glass := _st(shell, "glass" if lit else "dark")
	glass.set_color(Color.WHITE)
	var out := at.basis.z.normalized()
	var x := w * 0.5
	var y := h * 0.5
	_quad(glass, [at * Vector3(-x, y, 0.1), at * Vector3(x, y, 0.1), at * Vector3(x, -y, 0.1), at * Vector3(-x, -y, 0.1)], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], out)
	if arched:
		for ring: Array in [[glass, x, 0.1], [_st(detail, edge), x + 0.16, 0.07]]:
			var st: SurfaceTool = ring[0]
			st.set_color(Color.WHITE if st == glass else edge_tint)
			st.set_normal(out)
			for i in 6:
				var a := PI * i / 6.0
				var b := PI * (i + 1) / 6.0
				for p: Vector2 in [Vector2.ZERO, Vector2(cos(b), sin(b)), Vector2(cos(a), sin(a))]:
					st.set_uv(p * 0.3)
					st.add_vertex(at * Vector3(p.x * ring[1], y + p.y * ring[1], ring[2]))
	var top := 0.0 if arched else 0.15
	add_box(detail, edge, at * Transform3D(Basis.IDENTITY, Vector3(0, (top - 0.15) * 0.5, 0.02)), Vector3(w + 0.32, h + 0.15 + top, 0.1), edge_tint)
	add_box(detail, edge, at * Transform3D(Basis.IDENTITY, Vector3(0, -y - 0.14, 0.1)), Vector3(w + 0.45, 0.14, 0.28), edge_tint)
	var lead := Color(0.22, 0.18, 0.15)
	add_box(detail, "planks", at * Transform3D(Basis.IDENTITY, Vector3(0, x * 0.5 if arched else 0.0, 0.11)), Vector3(0.06, h + (x if arched else 0.0), 0.04), lead)
	for k: float in [-0.17, 0.17]:
		add_box(detail, "planks", at * Transform3D(Basis.IDENTITY, Vector3(0, k * h, 0.11)), Vector3(w, 0.05, 0.04), lead)


## A wooden door with a stone or timber frame, a step, and a little lantern beside it.
static func door(shell: Dictionary, detail: Dictionary, at: Transform3D, w: float, edge: String, edge_tint: Color, open: bool = false) -> void:
	var put := func(kit: Dictionary, file: String, p: Vector3, size: Vector3, tint: Color) -> void:
		add_box(kit, file, at * Transform3D(Basis.IDENTITY, p), size, tint)
	if not open:
		put.call(shell, "planks", Vector3(0, 1.2, 0.04), Vector3(w, 2.4, 0.12), Color(0.36, 0.25, 0.18))
		put.call(detail, "dark", Vector3(w * 0.34, 1.15, 0.14), Vector3(0.07, 0.2, 0.08), Color.WHITE)
		put.call(detail, "rock", Vector3(0, 0.08, 0.45), Vector3(w + 0.8, 0.2, 0.8), Color(1, 1, 1))
	for s: float in [-1.0, 1.0]:
		put.call(shell, edge, Vector3(s * (w * 0.5 + 0.14), 1.35, 0.06), Vector3(0.28, 2.7, 0.24), edge_tint)
	put.call(shell, edge, Vector3(0, 2.6 if not open else 2.88, 0.07), Vector3(w + 0.7, 0.3, 0.3), edge_tint)
	if not open:
		put.call(shell, "glass", Vector3(w * 0.5 + 0.62, 2.15, 0.28), Vector3(0.2, 0.32, 0.2), Color.WHITE)
		put.call(detail, "dark", Vector3(w * 0.5 + 0.62, 2.35, 0.2), Vector3(0.28, 0.07, 0.4), Color.WHITE)
		put.call(detail, "dark", Vector3(w * 0.5 + 0.62, 1.96, 0.28), Vector3(0.26, 0.06, 0.26), Color.WHITE)


## Ivy climbing up a wall from `from`.
static func _ivy(kit: Dictionary, from: Vector3, wide: float, tall: float, rng: RandomNumberGenerator) -> void:
	var st := _st(kit, "leaves")
	st.set_color(Color.WHITE)
	for i in 16:
		var up := rng.randf()
		var p := from + Vector3(rng.randf_range(-0.5, 0.5) * wide * (1.0 - up * 0.6), up * tall, 0.14)
		WorldLook.card(st, p, rng.randf_range(0.3, 0.55), Vector3(rng.randf_range(-0.35, 0.1), rng.randf_range(-0.4, 0.4), rng.randf() * TAU), p - Vector3(0, 0.6, 2.0))


# --- Terrace houses ---------------------------------------------------------------------------------

static func house_count() -> int:
	return WIDTHS.size() * 2 * LOOKS


## Makes one of the terrace houses ahead of time (they're shared by every City you visit).
static func prepare(i: int) -> void:
	_house(i % WIDTHS.size(), 2 + (i / WIDTHS.size()) % 2, i / (WIDTHS.size() * 2))


## {"shell": meshes, "detail": meshes, "out": how far the upstairs leans over the street}.
static func _house(width: int, floors: int, look: int) -> Dictionary:
	var key := Vector3i(width, floors, look)
	if _houses.has(key):
		return _houses[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + width * 100 + floors * 10 + look
	var w: float = WIDTHS[width]
	var hw := w * 0.5
	var hd := DEEP * 0.5
	var ground := 3.1
	var h := 3.0 * floors + 0.4
	var timber := look < 2 or (look == 2 and floors == 2)
	var tower := look == 3
	var out := 0.55 if timber else 0.0
	var stone: Color = STONES[rng.randi() % STONES.size()]
	var plaster: Color = PLASTERS[rng.randi() % PLASTERS.size()]
	var slate: Color = SLATES[rng.randi() % SLATES.size()]
	var wall := "plaster" if timber else "stone_wall"
	var tint := plaster if timber else stone
	var shell := {}
	var detail := {}
	_put(shell, "stone_wall", Vector3(0, ground * 0.5 - 0.2, 0), Vector3(w, ground + 0.4, DEEP), stone)
	_put(shell, wall, Vector3(0, (ground + h) * 0.5, out * 0.5), Vector3(w - 0.02, h - ground, DEEP + out), tint)
	var rise := w * rng.randf_range(0.8, 1.0)
	roof(shell, Transform3D.IDENTITY, w - 0.02, -hd, hd + out, h, rise, 0.22, 0.85, slate, wall, tint, rng.randf_range(-0.2, 0.2))
	var chimney := Vector3(hw * rng.randf_range(0.3, 0.55) * (1.0 if rng.randf() < 0.5 else -1.0), h + rise * 0.55, -rng.randf_range(0.5, 3.0))
	_put(shell, "stone_wall", chimney, Vector3(0.95, rise * 0.9, 0.95), stone.darkened(0.15))
	_put(shell, "stone_wall", chimney + Vector3(0, rise * 0.45, 0), Vector3(1.2, 0.25, 1.2), stone.darkened(0.25))
	var face := hd + out
	var side := 1.0 if tower or rng.randf() < 0.5 else -1.0  # the door's side
	var edge := "planks" if timber else "rock"
	var edge_tint := WOOD if timber else Color(0.9, 0.95, 0.9)
	door(shell, detail, Transform3D(Basis.IDENTITY, Vector3(side * w * 0.22, 0, hd)), 1.25, "rock", Color(0.9, 0.95, 0.9))
	if not tower:
		window(shell, detail, Transform3D(Basis.IDENTITY, Vector3(-side * w * 0.22, 1.65, hd)), 1.15, 1.2, not timber, true, "rock", Color(0.85, 0.9, 0.86))
	if timber:
		# The upstairs leans out over the street on brackets, in dark timber.
		_put(shell, "planks", Vector3(0, ground + 0.02, face + 0.02), Vector3(w + 0.02, 0.34, 0.2), WOOD)
		for x: float in [-hw + 0.25, -w * 0.1, w * 0.1, hw - 0.25]:
			_beam(detail, "planks", Vector3(x, ground - 0.75, hd), Vector3(x, ground - 0.1, face - 0.05), 0.18, 0.2, WOOD)
		var z := face + 0.035
		for f in floors - 1:
			var y0 := ground + 0.15 + f * 3.0
			var y1 := minf(y0 + 3.0, h)
			_put(detail, "planks", Vector3(0, y1, z), Vector3(w, 0.24, 0.1), WOOD)
			for x: float in [-hw + 0.13, -0.0, hw - 0.13]:
				_put(detail, "planks", Vector3(x, (y0 + y1) * 0.5, z), Vector3(0.24, y1 - y0, 0.1), WOOD)
			for s: float in [-1.0, 1.0]:
				_beam(detail, "planks", Vector3(s * (hw - 0.2), y0, z), Vector3(s * (hw - 1.0 - 0.3 * look), y1, z), 0.06, 0.17, WOOD)
				if look == 1:
					_beam(detail, "planks", Vector3(s * 0.15, y1, z), Vector3(s * 0.75, y0, z), 0.06, 0.17, WOOD)
		for s: float in [-1.0, 1.0]:  # up the gable
			_put(detail, "planks", Vector3(s * 0.62, h + rise * 0.26, z), Vector3(0.18, rise * 0.52, 0.09), WOOD)
			_beam(detail, "planks", Vector3(s * hw * 0.86, h + 0.1, z), Vector3(s * hw * 0.42, h + rise * 0.4, z), 0.06, 0.17, WOOD)
		_put(detail, "planks", Vector3(0, h + rise * 0.47, z), Vector3(w * 0.46, 0.2, 0.1), WOOD)
	# The sides (you see them at the end of a row).
	for s: float in [-1.0, 1.0]:
		var turn := Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3.ZERO)
		for f in range(1 if timber else 0, floors):
			window(shell, detail, turn * Transform3D(Basis.IDENTITY, Vector3(s * 1.2, 1.75 + f * 3.0, hw)), 0.9, 1.2, not timber, rng.randf() < 0.6, edge, edge_tint)
		if not timber:
			continue
		add_box(detail, "planks", turn * Transform3D(Basis.IDENTITY, Vector3(-s * out * 0.5, ground + 0.02, hw)), Vector3(DEEP + out, 0.34, 0.1), WOOD)
		for f in floors - 1:
			var y0 := ground + 0.15 + f * 3.0
			var y1 := minf(y0 + 3.0, h)
			add_box(detail, "planks", turn * Transform3D(Basis.IDENTITY, Vector3(-s * out * 0.5, y1 - 0.1, hw)), Vector3(DEEP + out, 0.24, 0.1), WOOD)
			for x: float in [-hd + 0.12, -1.8, hd - 0.12]:
				add_box(detail, "planks", turn * Transform3D(Basis.IDENTITY, Vector3(x, (y0 + y1) * 0.5, hw)), Vector3(0.24, y1 - y0, 0.1), WOOD)
			for x: float in [-hd + 0.2, hd - 1.5]:
				_beam(detail, "planks", turn * Vector3(x, y0, hw), turn * Vector3(x + 1.3, y1, hw), 0.17, 0.1, WOOD)
	for f in range(1, floors):
		for s: float in [-1.0, 1.0]:
			if tower and s < 0.0:
				continue
			window(shell, detail, Transform3D(Basis.IDENTITY, Vector3(s * w * 0.23, 1.75 + f * 3.0, face)), 0.95, 1.3, not timber, rng.randf() < 0.75, edge, edge_tint)
	window(shell, detail, Transform3D(Basis.IDENTITY, Vector3(0.35 if tower else 0.0, h + rise * 0.24, face)), 0.8, 1.0, not timber, rng.randf() < 0.6, edge, edge_tint)
	for f in floors:  # the back
		for s: float in [-1.0, 1.0]:
			window(shell, detail, Transform3D(Basis(Vector3.UP, PI), Vector3(s * w * 0.25, 1.7 + f * 3.0, -hd)), 0.9, 1.1, false, rng.randf() < 0.4, "planks", WOOD)
	if tower:
		# A round tower on the corner, with its own pointed hat.
		var c := Vector3(-hw + 1.55, 0, hd - 1.35)
		var top := h + rise * 0.42
		lathe(shell, "stone_wall", c, [[2.05, -0.3], [1.9, 1.0], [1.85, top], [2.15, top + 0.3], [2.15, top + 0.7]], 14, stone)
		spire(shell, c + Vector3(0, top + 0.65, 0), 2.2, rng.randf_range(5.0, 7.0), 14, slate)
		for y: float in [1.9, 4.9, top - 1.1]:
			window(shell, detail, Transform3D(Basis(Vector3.UP, 0.0), c + Vector3(0, y, 1.84)), 0.8, 1.15, true, true, "rock", Color(0.85, 0.9, 0.86))
	if not timber or look == 1:
		_ivy(detail, Vector3(side * w * 0.22 - 1.3, 0.4, hd), 1.6, 3.6 if not timber else 2.4, rng)
		_ivy(detail, Vector3(side * (hw - 0.4), 0.0, hd), 1.0, 2.6, rng)
	_houses[key] = {"shell": commit(shell), "detail": commit(detail), "out": out}
	return _houses[key]


## Puts a terrace house down. Returns how far its upstairs leans over the street.
func house(at: Transform3D, size: Vector2, floors: int, look: int) -> float:
	var width := 0
	for i in WIDTHS.size():
		if absf(WIDTHS[i] - size.x) < absf(WIDTHS[width] - size.x):
			width = i
	var h := _house(width, floors, look % LOOKS)
	var t := at * Transform3D(Basis.from_scale(Vector3(size.x / WIDTHS[width], 1.0, size.y / DEEP)), Vector3.ZERO)
	var cell := Vector2i(floori(at.origin.x / PATCH), floori(at.origin.z / PATCH))
	for part: String in ["shell", "detail"]:
		for file: String in h[part]:
			var key := [cell, part, file]
			if not _patches.has(key):
				_patches[key] = []
			_patches[key].append([h[part][file], t])
	return float(h.out) * size.y / DEEP


## Turns everything put down so far into patches.
func finish(background: bool) -> void:
	var n := 0
	var began := Time.get_ticks_msec()
	for key: Array in _patches:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for h: Array in _patches[key]:
			st.append_from(h[0], 0, h[1])
		_show(self, st.commit(), key[2], key[1] == "detail").name = "Houses%d" % n
		n += 1
		if background and Time.get_ticks_msec() - began > 8:
			await get_tree().process_frame
			if not is_inside_tree():
				return
			began = Time.get_ticks_msec()
	_patches.clear()
	if _paths:
		var mi := MeshInstance3D.new()
		mi.name = "Paths"
		mi.mesh = _paths.commit()
		mi.material_override = road_material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_paths = null


static func _show(parent: Node3D, mesh: Mesh, file: String, detail: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = kit_material(file)
	mi.add_to_group("no_merge")
	if file in ["glass", "dark"]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if detail:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = DETAIL_FAR
		mi.visibility_range_end_margin = 10.0
	parent.add_child(mi)
	return mi


# --- The named buildings ----------------------------------------------------------------------------

## Dresses a finished _building: a steep roof, windows, timber or stone corners and a door frame.
## `bare`: no windows downstairs (arches or a garage door are there).
static func dress(b: Node3D, size: Vector2, height: float, door_width: float, wall: Color, roof_color: Color, bare: bool = false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(b.name)) if not String(b.name).begins_with("House") else int(size.x * 10.0 + b.position.x * 7.0 + b.position.z)
	var k := clothes(wall)
	var timber: bool = k[0] == "plaster" and height < 8.5
	var stone := Color(1.0, 0.96, 0.8)
	var slate: Color = clothes(roof_color)[1] if clothes(roof_color)[0] == "roof" else TownLook._lift(roof_color.lerp(Color.GRAY, 0.3), 1.8)
	var shell := {}
	var detail := {}
	var hw := size.x * 0.5
	var hd := size.y * 0.5
	var top := 0.15 + height
	var across := size.x > size.y * 1.15  # the ridge runs along the longer way
	var span := size.y if across else size.x
	var long := size.x if across else size.y
	var rise := clampf(span * 0.6, 3.0, 11.0)
	var at := Transform3D(Basis(Vector3.UP, PI * 0.5) if across else Basis.IDENTITY, Vector3.ZERO)
	roof(shell, at, span, -long * 0.5, long * 0.5, top + 0.3, rise, 0.7, 1.1, slate, k[0], k[1], rng.randf_range(-0.25, 0.25))
	var stack := Vector3(-hw * 0.5, top + rise * 0.6, -hd * 0.35)
	_put(shell, "stone_wall", stack, Vector3(1.1, rise * 1.1, 1.1), stone.darkened(0.2))
	_put(shell, "stone_wall", stack + Vector3(0, rise * 0.55, 0), Vector3(1.4, 0.3, 1.4), stone.darkened(0.3))
	# Corners, a stone foot and a beam (or a stone band) under the roof.
	var file := "planks" if timber else "rock"
	var tint := WOOD if timber else Color(0.92, 0.96, 0.92)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_put(shell, file, Vector3(sx * (hw - 0.1), 0.15 + height * 0.5, sz * (hd - 0.1)), Vector3(0.45, height, 0.45), tint)
		_put(shell, "stone_wall", Vector3(sx * (hw + 0.04), 0.4, 0), Vector3(0.2, 0.9, size.y), stone)
		_put(shell, file, Vector3(sx * (hw + 0.03), top - 0.15, 0), Vector3(0.16, 0.34, size.y), tint)
	_put(shell, "stone_wall", Vector3(0, 0.4, -hd - 0.04), Vector3(size.x, 0.9, 0.2), stone)
	for sz: float in [-1.0, 1.0]:
		_put(shell, file, Vector3(0, top - 0.15, sz * (hd + 0.03)), Vector3(size.x, 0.34, 0.16), tint)
	var gap := maxf(door_width, 1.8) * 0.5 + 0.3
	for s: float in [-1.0, 1.0]:
		_put(shell, "stone_wall", Vector3(s * (gap + hw) * 0.5, 0.4, hd + 0.04), Vector3(hw - gap, 0.9, 0.2), stone)
	door(shell, detail, Transform3D(Basis.IDENTITY, Vector3(0, 0.0 if door_width > 0.0 else 0.1, hd)), door_width if door_width > 0.0 else 1.8, file, tint, door_width > 0.0)
	# Windows: every few metres, on every floor, front, sides and back.
	var rows: Array = [1.95]
	var y := 5.4
	while y + 1.3 < top:
		rows.append(y)
		y += 3.3
	var arched := not timber
	for wall_side: Array in [[Basis.IDENTITY, size.x, hd, true], [Basis(Vector3.UP, PI), size.x, hd, false], [Basis(Vector3.UP, PI * 0.5), size.y, hw, false], [Basis(Vector3.UP, -PI * 0.5), size.y, hw, false]]:
		var n := maxi(1, floori((float(wall_side[1]) - 1.4) / 3.3))
		for i in n:
			var x := (i + 0.5 - n * 0.5) * (float(wall_side[1]) - 1.4) / n
			for r in rows.size():
				if wall_side[3] and ((r == 0 and (bare or absf(x) < gap + 1.1)) or (b.name == &"Hospital" and absf(x) < 2.6)):
					continue
				if rows[r] + 1.2 > top or b.name == &"Crypt":
					continue
				window(shell, detail, Transform3D(wall_side[0], Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(x, rows[r], wall_side[2])), 1.0, 1.35, arched, rng.randf() < 0.8, file, tint)
			if timber:
				var px := x + 0.5 * (float(wall_side[1]) - 1.4) / n
				if i < n - 1 and not (wall_side[3] and absf(px) < gap + 0.2):
					add_box(detail, "planks", Transform3D(wall_side[0], Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(px, 0.15 + height * 0.5, float(wall_side[2]) + 0.02)), Vector3(0.22, height, 0.1), WOOD)
		if timber and rows.size() > 1:
			add_box(detail, "planks", Transform3D(wall_side[0], Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 3.95, float(wall_side[2]) + 0.03)), Vector3(wall_side[1], 0.26, 0.12), WOOD)
	if not across and b.name != &"Crypt":  # the gable faces the street
		for s: float in ([-1.0, 1.0] if span > 11.0 else [0.0]):
			window(shell, detail, Transform3D(Basis.IDENTITY, Vector3(s * span * 0.13, top + 0.3 + rise * 0.28, hd)), 0.9, 1.2, arched, true, file, tint)
	elif across and size.x > 16.0:  # small gables on the long roof
		var n := clampi(roundi(size.x / 12.0), 1, 4)
		for i in n:
			var x := (i + 0.5 - n * 0.5) * size.x / n
			roof(shell, Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)), 3.2, hd * 0.25, hd + 0.04, top + 0.6, 2.8, 0.35, 0.5, slate, k[0], k[1])
			window(shell, detail, Transform3D(Basis.IDENTITY, Vector3(x, top + 1.25, hd + 0.05)), 0.8, 0.9, arched, true, file, tint)
	if not timber and b.name != &"Crypt":
		_ivy(detail, Vector3(-hw * 0.75, 0.3, hd), 2.0, minf(height * 0.7, 5.0), rng)
		_ivy(detail, Vector3(hw * 0.85, 0.3, hd), 1.6, minf(height * 0.5, 4.0), rng)
	for part: Array in [[shell, false], [detail, true]]:
		var meshes := commit(part[0])
		for f: String in meshes:
			_show(b, meshes[f], f, part[1])
	if b.name != &"Crypt":
		var lantern := StreetLamp.new()
		lantern.style = StreetLamp.Style.WALL
		lantern.position = Vector3(-maxf(door_width, 1.8) * 0.5 - 0.75, 2.35, hd + 0.35)
		b.add_child(lantern)


## A wooden board behind a name on a front.
static func sign_board(parent: Node3D, at: Vector3, letters: int, font: int) -> void:
	var kit := {}
	var size := Vector3(letters * font * 0.0027 + 0.7, font * 0.0075 + 0.15, 0.1)
	_put(kit, "planks", at, size, Color(0.42, 0.3, 0.2))
	for s: float in [-1.0, 1.0]:
		_put(kit, "planks", at + Vector3(0, s * size.y * 0.5, 0.02), Vector3(size.x + 0.1, 0.1, 0.14), WOOD.darkened(0.3))
	_show(parent, (kit["planks"] as SurfaceTool).commit(), "planks", true)


# --- Streets ----------------------------------------------------------------------------------------

## A street along a line of points (City x, z): cobbles with moss between them, ragged at the edges.
func street(pts: Array, width: float, y: float, dirt: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ribbon(st, pts, width, y, dirt)
	var mi := MeshInstance3D.new()
	mi.name = "Street"
	mi.mesh = st.commit()
	mi.material_override = road_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## A dirt path from a to b (all the paths become one mesh).
func path(a: Vector2, b: Vector2, width: float) -> void:
	if _paths == null:
		_paths = SurfaceTool.new()
		_paths.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ribbon(_paths, [a, b], width, 0.016, true)


static func _ribbon(st: SurfaceTool, pts: Array, width: float, y: float, dirt: bool) -> void:
	var half := width * 0.5 + 0.5
	var closed: bool = pts.size() > 2 and (pts[0] as Vector2).distance_to(pts[-1]) < 0.1
	var edges: Array = []
	for i in pts.size():
		var before: Vector2 = pts[i] - pts[i - 1] if i > 0 else (pts[-1] - pts[-2] if closed else pts[1] - pts[0])
		var after: Vector2 = pts[i + 1] - pts[i] if i < pts.size() - 1 else (pts[1] - pts[0] if closed else pts[-1] - pts[-2])
		var n0 := before.normalized().orthogonal()
		var n1 := after.normalized().orthogonal()
		var n := (n0 + n1).normalized()
		edges.append(n * half / maxf(n.dot(n0), 0.5))
	st.set_normal(Vector3.UP)
	st.set_color(Color(1.0 if dirt else 0.0, 0.0, 0.0))
	var r := width * 0.5
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var c := [a - edges[i], b - edges[i + 1], b + edges[i + 1], a + edges[i]]
		var v: Array = c.map(func(p: Vector2) -> Vector3: return Vector3(p.x, y, p.y))
		_quad(st, v, [Vector2(-half, r), Vector2(-half, r), Vector2(half, r), Vector2(half, r)], Vector3.UP)


# --- The castle on the hill -------------------------------------------------------------------------

## The King's castle above the City: only to look at, out of reach behind the north wall.
func castle(where: Vector3, times: float) -> void:
	var at := Vector3.ZERO
	var kit := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var stone := Color(0.62, 0.64, 0.72)
	var slate := Color(0.6, 0.72, 0.75)
	var up := 30.0
	lathe(kit, "moss", at, [[92.0, -6.0], [78.0, 6.0], [62.0, 17.0], [54.0, up - 2.0], [44.0, up], [0.0, up + 0.5]], 26, Color(0.8, 0.85, 0.75), 0.05)
	lathe(kit, "stone_wall", at, [[46.0, up - 8.0], [45.0, up + 9.0], [43.5, up + 9.0], [43.5, up]], 18, stone)
	var base := at + Vector3(0, up, 0)
	var halls := [[Vector3(0, 0, 0), Vector3(34, 26, 24)], [Vector3(-16, 0, 8), Vector3(20, 18, 22)], [Vector3(19, 0, 5), Vector3(18, 21, 18)], [Vector3(4, 0, 18), Vector3(24, 13, 12)]]
	for h: Array in halls:
		var size: Vector3 = h[1]
		_put(kit, "stone_wall", base + h[0] + Vector3(0, size.y * 0.5, 0), size, stone)
		var wide := size.x > size.z
		roof(kit, Transform3D(Basis(Vector3.UP, PI * 0.5) if wide else Basis.IDENTITY, base + h[0]), minf(size.x, size.z), -maxf(size.x, size.z) * 0.5, maxf(size.x, size.z) * 0.5, size.y, minf(size.x, size.z) * 0.7, 0.8, 1.0, slate, "stone_wall", stone)
		for i in int(size.x / 3.5):
			for y: float in [5.0, 9.0, 13.0, 17.0]:
				if y < size.y - 3.0 and rng.randf() < 0.45:
					window(kit, kit, Transform3D(Basis.IDENTITY, base + h[0] + Vector3(-size.x * 0.5 + 2.0 + i * 3.5, y, size.z * 0.5)), 1.2, 2.0, true, true, "rock", stone)
	# [x, z, radius, height]: the thin towers with their pointed hats.
	for t: Array in [[-4, -6, 6.0, 62], [14, 2, 4.2, 47], [-19, 2, 4.6, 40], [-27, 14, 3.6, 27], [28, 10, 4.0, 34], [27, -8, 3.4, 43], [9, 24, 3.2, 22], [-10, 23, 3.4, 25], [-36, 22, 3.6, 17], [36, 24, 3.6, 16], [4, 43, 3.8, 15], [-18, 40, 3.6, 14], [24, 37, 3.6, 14]]:
		var c := base + Vector3(t[0], 0, t[1])
		var r: float = t[2]
		var tall: float = t[3]
		lathe(kit, "stone_wall", c, [[r * 1.1, -8.0], [r, 5.0], [r * 0.9, tall - 5.0], [r * 1.25, tall - 2.0], [r * 1.25, tall]], 14, stone.lerp(Color(0.8, 0.78, 0.82), rng.randf() * 0.4))
		spire(kit, c + Vector3(0, tall, 0), r * 1.3, r * 3.6, 14, slate)
		for y in range(8, int(tall) - 3, 7):
			if rng.randf() < 0.7:
				var a := rng.randf_range(-0.7, 0.7)
				window(kit, kit, Transform3D(Basis(Vector3.UP, a), c + Vector3(sin(a), 0, cos(a)) * r * 0.97 + Vector3(0, y, 0)), 0.9, 1.7, true, true, "rock", stone)
	var meshes := commit(kit)
	for f: String in meshes:
		var mi := _show(self, meshes[f], f, false)
		mi.name = "Castle_" + f
		mi.transform = Transform3D(Basis.from_scale(Vector3.ONE * times), where)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Green things -----------------------------------------------------------------------------------

## The woods outside the walls (you can't get there).
func woods(at: Array) -> void:
	var groups: Dictionary = {}
	for i in at.size():
		var t: Transform3D = at[i]
		var key := Vector3i(floori(t.origin.x / 90.0), floori(t.origin.z / 90.0), i % 3)
		if not groups.has(key):
			groups[key] = []
		groups[key].append(t.scaled_local(Vector3.ONE * 0.62))
	for key: Vector3i in groups:
		WorldLook.many(self, ForestLook.trees()[key.z][0], groups[key], WorldLook.material("redwood", 2.1), false, 260.0)
		WorldLook.many(self, ForestLook.trees()[key.z][1], groups[key], WorldLook.leaf_material(Color(1.45, 1.7, 1.45), 0.0, "canopy"), false, 520.0)


func gardens(trees: Array) -> void:
	WorldLook.plant(self, trees, WorldLook.material("bark", 2.6, Color(1.3, 1.25, 1.1)), [WorldLook.leaf_material(Color(0.5, 0.78, 0.55)), WorldLook.leaf_material(Color(0.66, 0.82, 0.48)), WorldLook.leaf_material(Color(0.46, 0.72, 0.6))])


## Grass along the streets and bushes: lists of Transform3D.
func tufts(grass: Array, bushes: Array) -> void:
	for part: Array in [[grass, WorldLook.tuft_mesh(), WorldLook.leaf_material(Color(0.5, 0.68, 0.45), 0.0, "tuft"), 70.0], [bushes, ForestLook.bush(), WorldLook.leaf_material(Color(0.45, 0.68, 0.45)), 160.0]]:
		var groups: Dictionary = {}
		for t: Transform3D in part[0]:
			var key := Vector2i(floori(t.origin.x / 40.0), floori(t.origin.z / 40.0))
			if not groups.has(key):
				groups[key] = []
			groups[key].append(t)
		for key: Vector2i in groups:
			var mmi := WorldLook.many(self, part[1], groups[key], part[2], false, part[3])
			if part[0] == bushes and mmi:
				mmi.add_to_group("bushes")  # you can hit them (Bushes)


# --- The mood ---------------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		DayNight.city = 1.0 - smoothstep(0.0, MOOD, City.distance_to(cam.global_position))


func _exit_tree() -> void:
	DayNight.city = 0.0
