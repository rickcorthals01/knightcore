class_name RoadRegion
extends GreyBoxLevel
## One stretch of the road to the City, built from code: the land on both sides of the road,
## the asphalt, trees, rocks, guard rails and invisible walls at the edges, plus the region's
## own places (the Mountain Start gas station, the closed turn-offs). RegionStreamer loads and
## frees these as you drive. Everything is placed in world space (the region sits at the origin).
##
## The land is one long strip along RoadPath: rows across the road every ROW metres, and the
## height of each point depends only on where it is along the road (s) and across it (u), so
## neighbouring regions meet without seams.

const ROW := 6.0
## Across the road: offsets from the centre line (+ is the right-hand side driving to the City).
const COLUMNS := [-60.0, -48.0, -38.0, -30.0, -23.0, -17.0, -12.0, -8.0, -5.5, -4.2, 0.0,
	4.2, 5.5, 8.0, 12.0, 17.0, 23.0, 30.0, 38.0, 48.0, 60.0]
const ROWS_PER_FRAME := 25  # how much gets built each frame while loading in the background

## Smalltowne's ground: the strip sinks under it where they overlap.
const TOWN := Rect2(-100, -95, 250, 240)
## The ground far below and beyond everything (seen from the mountain road).
const FLOOR_Y := -5.0

const GRASS := Color(0.34, 0.47, 0.28)
const FOREST_FLOOR := Color(0.26, 0.36, 0.22)
const ROCK := Color(0.52, 0.5, 0.48)
const ASPHALT := Color(0.24, 0.24, 0.27)
const DIRT := Color(0.5, 0.4, 0.28)
const STONE := Color(0.72, 0.72, 0.76)
const RAIL := Color(0.75, 0.75, 0.78)

var region_id := ""
var s_from := 0.0
var s_to := 0.0
## True once everything is built and the region is safe to drive on.
var ready_to_use := false

var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
## Ground trees keep away from: [centre (x, z), radius].
var _keep: Array = []


static func make(id: String, from_s: float, to_s: float) -> RoadRegion:
	var r := RoadRegion.new()
	r.name = id.to_pascal_case()
	r.region_id = id
	r.s_from = from_s
	r.s_to = to_s
	return r


# --- The shape of the land (the same answer for every region) ----------------------------------

## How much each kind of land applies at s: x forest, y mountain start, z mountain drive.
static func mix(s: float) -> Vector3:
	var fe := RoadPath.forest_end()
	var me := RoadPath.mountain_start_end()
	var forest := 1.0 - smoothstep(fe - 120.0, fe + 60.0, s)
	var drive := smoothstep(me - 60.0, me + 160.0, s)
	return Vector3(forest, maxf(0.0, 1.0 - forest - drive), drive)


static var _land_noise: FastNoiseLite


static func _n(s: float, u: float) -> float:
	if _land_noise == null:
		_land_noise = FastNoiseLite.new()
		_land_noise.seed = 1414
		_land_noise.frequency = 0.018
	return _land_noise.get_noise_2d(s, u)


## Height of the land at s along the road and u across it (world y).
static func height(s: float, u: float) -> float:
	var road_y := RoadPath.centre(s).y
	var a := absf(u)
	var w := mix(s)
	var hills := _n(s, u) * smoothstep(7.0, 24.0, a)
	var forest := hills * 2.5 + maxf(0.0, a - 50.0) * 0.9
	var start := 0.0 if a < 34.0 else (a - 34.0) * 0.45 + hills * 2.0
	var drive := 0.0
	if a > 6.0:
		if u < 0.0:  # the mountainside rises on the left
			drive = (a - 6.0) * 0.65 + hills * 3.0
		else:  # and drops away on the right, past the guard rail
			drive = -(a - 7.0) * 0.6 + hills * 1.5
	var y := road_y + forest * w.x + start * w.y + drive * w.z
	# The last stretch levels out to meet the City's plateau.
	var road_len := RoadPath.length()
	y = lerpf(y, road_y - 0.02, smoothstep(road_len - 260.0, road_len - 50.0, s))
	# The Creepy Path (Phase 27): the land on the left lies flat for the path out to the Coven.
	if u < 0.0:
		y = lerpf(road_y - 0.02, y, smoothstep(5.0, 11.0, absf(s - _creepy_s())))
	if a < ROAD_FLAT:
		y = road_y - 0.02
	# The Thunder Monks (2026-12-15): a flat shelf cut into the mountainside, on the left.
	if u < 0.0:
		y = lerpf(road_y - 0.02, y, smoothstep(17.0, 27.0, absf(s - monks_s())))
	return maxf(y, FLOOR_Y + 0.6)


const ROAD_FLAT := 5.6

## Where the Wizard's side quests are along the road.
const TOWER_U := -25.0
const MONKS_U := -26.0
const NEDWARD_U := 20.0
static var _monks_cache := -1.0


static func tower_s() -> float:
	return RoadPath.s_at(RoadPath.stretched(RoadPath.GAS_STATION_AT)) + 110.0


static func monks_s() -> float:
	if _monks_cache < 0.0:
		_monks_cache = RoadPath.s_at(RoadPath.stretched(RoadPath.MONKS_AT))
	return _monks_cache


static func nedward_s() -> float:
	return RoadPath.length() - 45.0


## A frame at a spot by the road: local -Z along the road (to the City), +X to the right.
static func spot_frame(s: float, u: float) -> Transform3D:
	var f := RoadPath.forward(s)
	return Transform3D(Basis(Vector3.UP, atan2(-f.x, -f.z)), RoadPath.point(s, u))


static var _creepy_cache := -1.0


static func _creepy_s() -> float:
	if _creepy_cache < 0.0:
		_creepy_cache = RoadPath.s_at(RoadPath.stretched(RoadPath.CREEPY_PATH_AT))
	return _creepy_cache


## How far the land may reach on one side (side -1 left, +1 right) at s. On the inside of a
## tight bend the rows would cross each other and fold up over the road, so there it stops short.
static func reach(s: float, side: float) -> float:
	var a := RoadPath.forward(s - 6.0)
	var b := RoadPath.forward(s + 6.0)
	var turn := a.angle_to(b)
	if turn < 0.001:
		return RoadPath.HALF_WIDTH
	var inner := signf((b - a).dot(RoadPath.right(s)))
	if inner != side:
		return RoadPath.HALF_WIDTH
	return clampf(12.0 / turn * 0.7, RoadPath.ROAD_HALF + 4.0, RoadPath.HALF_WIDTH)


## The land height at a world point (anywhere near the road).
static func height_at(world: Vector3) -> float:
	var l := RoadPath.local_of(world)
	return height(l.x, clampf(l.y, -RoadPath.HALF_WIDTH, RoadPath.HALF_WIDTH))


static func in_town(p: Vector3) -> bool:
	return TOWN.grow(-0.5).has_point(Vector2(p.x, p.z))


# --- Building ------------------------------------------------------------------------------------

## Builds the region. With `background` it spreads the work over frames (await it).
func build(background: bool) -> void:
	_rng.seed = hash(region_id)
	_places()
	var rows := maxi(1, ceili((s_to - s_from) / ROW))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var road := SurfaceTool.new()
	road.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pines: Array[Transform3D] = []
	var prev: Array[Vector3] = []
	var prev_s := s_from
	for i in rows + 1:
		var s := minf(s_from + i * ROW, s_to)
		var row: Array[Vector3] = []
		var reach_l := reach(s, -1.0)
		var reach_r := reach(s, 1.0)
		for col_u: float in COLUMNS:
			var u := clampf(col_u, -reach_l, reach_r)
			var p := RoadPath.point(s, u)
			p.y = height(s, u)
			if in_town(p):
				p.y = -0.4  # tucked under the town's own ground
			row.append(p)
		if not prev.is_empty():
			_land_quads(st, prev, row)
			_road_quad(road, prev_s, s)
			_trees(pines, prev_s, s)
			_extras(prev_s, s, i)
		prev = row
		prev_s = s
		if background and i % ROWS_PER_FRAME == 0 and is_inside_tree():
			await get_tree().process_frame
	st.generate_normals()
	var land_mesh := st.commit()
	var land := MeshInstance3D.new()
	land.name = "Land"
	land.mesh = land_mesh
	land.material_override = _material(_land_color())
	add_child(land)
	var body := StaticBody3D.new()
	body.name = "LandCollision"
	var col := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(land_mesh.get_faces())
	shape.backface_collision = true
	col.shape = shape
	body.add_child(col)
	add_child(body)
	road.generate_normals()
	var road_mesh := MeshInstance3D.new()
	road_mesh.name = "Road"
	road_mesh.mesh = road.commit()
	road_mesh.material_override = _material(ASPHALT)
	add_child(road_mesh)
	if background and is_inside_tree():
		await get_tree().process_frame
	# The Black Forest is darker and thicker than the trees further on.
	var m := mix((s_from + s_to) * 0.5)
	_plant(pines, true, Color(0.08, 0.2, 0.12).lerp(Color(0.17, 0.36, 0.2), 1.0 - m.x))
	_walls()
	for g: Dictionary in MeshMerge.collect(self, 60.0):
		MeshMerge.merge(self, g)
	ready_to_use = true


func _land_color() -> Color:
	var m := mix((s_from + s_to) * 0.5)
	return FOREST_FLOOR * m.x + GRASS * m.y + ROCK.lerp(GRASS, 0.45) * m.z


func _land_quads(st: SurfaceTool, a: Array[Vector3], b: Array[Vector3]) -> void:
	for j in a.size() - 1:
		# Two triangles per cell, wound so they face up.
		st.add_vertex(a[j])
		st.add_vertex(b[j])
		st.add_vertex(a[j + 1])
		st.add_vertex(a[j + 1])
		st.add_vertex(b[j])
		st.add_vertex(b[j + 1])


## The asphalt between s0 and s1, a hair above the land, with a dashed centre line.
func _road_quad(st: SurfaceTool, s0: float, s1: float) -> void:
	var lift := Vector3(0, 0.04, 0)
	var a0 := RoadPath.point(s0, -RoadPath.ROAD_HALF) + lift
	var a1 := RoadPath.point(s0, RoadPath.ROAD_HALF) + lift
	var b0 := RoadPath.point(s1, -RoadPath.ROAD_HALF) + lift
	var b1 := RoadPath.point(s1, RoadPath.ROAD_HALF) + lift
	if s1 < 10.0:
		return  # the town's own road covers the first stretch
	st.add_vertex(a0)
	st.add_vertex(b0)
	st.add_vertex(a1)
	st.add_vertex(a1)
	st.add_vertex(b0)
	st.add_vertex(b1)
	# A dash every other row.
	if int(s0 / ROW) % 2 == 0:
		var c := RoadPath.centre((s0 + s1) * 0.5) + Vector3(0, 0.045, 0)
		var dash := _deco(c, Vector3(0.15, 0.01, s1 - s0 - 2.0), Color(0.9, 0.9, 0.85), null, false)
		var f := RoadPath.forward((s0 + s1) * 0.5)
		dash.rotation.y = atan2(-f.x, -f.z)


func _trees(pines: Array[Transform3D], s0: float, s1: float) -> void:
	var m := mix(s0)
	# Trees per row: thick in the forest, sparse at Mountain Start, scattered on the mountain.
	var count := roundi(24.0 * m.x + 1.5 * m.y + 2.5 * m.z)
	for k in count:
		var s := _rng.randf_range(s0, s1)
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		var u := _rng.randf_range(10.0, RoadPath.HALF_WIDTH - 3.0) * side
		if absf(u) > reach(s, side) - 3.0:
			continue
		if m.z > 0.5 and u > 0.0 and _rng.randf() < 0.6:
			continue  # fewer on the drop side
		var p := RoadPath.point(s, u)
		if in_town(p) or _kept_clear(p):
			continue
		p.y = height(s, u) - 0.2
		var size := _rng.randf_range(0.9, 1.7) * (1.15 if m.x > 0.5 else 1.0)
		pines.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), p))


func _kept_clear(p: Vector3) -> bool:
	for k: Array in _keep:
		if Vector2(p.x, p.z).distance_to(k[0]) < k[1]:
			return true
	return false


## Rocks and guard rails, row by row.
func _extras(s0: float, s1: float, i: int) -> void:
	var m := mix(s0)
	# Guard rail on the drop side of the mountain road.
	if m.z > 0.4:
		var a := RoadPath.point(s0, 5.2)
		var b := RoadPath.point(s1, 5.2)
		a.y = height(s0, 5.0)
		b.y = height(s1, 5.0)
		var mid := (a + b) * 0.5 + Vector3(0, 0.45, 0)
		var rail := _box(mid, Vector3(0.25, 0.9, a.distance_to(b) + 0.1), RAIL)
		rail.look_at_from_position(mid, mid + (b - a), Vector3.UP)
	# Boulders, mostly on the mountain.
	if _rng.randf() < 0.12 * m.x + 0.25 * m.y + 0.45 * m.z:
		var s := _rng.randf_range(s0, s1)
		var u := _rng.randf_range(9.0, 45.0) * (-1.0 if m.z > 0.5 or _rng.randf() < 0.5 else 1.0)
		var p := RoadPath.point(s, u)
		if not in_town(p) and not _kept_clear(p):
			var size := Vector3(_rng.randf_range(1.5, 4.0), _rng.randf_range(1.0, 3.0), _rng.randf_range(1.5, 4.0))
			p.y = height(s, u) + size.y * 0.3
			_box(p, size, ROCK, null, _rng.randf() * TAU)


## Invisible walls along both edges of the strip, and across its ends where they're open.
func _walls() -> void:
	var body := StaticBody3D.new()
	body.name = "Edges"
	var s := s_from
	while s < s_to:
		var s1 := minf(s + 24.0, s_to)
		for side: float in [-1.0, 1.0]:
			if side < 0.0 and s <= _creepy_s() + 6.0 and s1 >= _creepy_s() - 6.0:
				continue  # the way out to the Coven (its own banks close the rest)
			var u := minf(reach(s, side), reach(s1, side)) * side
			var a := RoadPath.point(s, u)
			var b := RoadPath.point(s1, u)
			if in_town(a) and in_town(b):
				continue
			var mid := (a + b) * 0.5
			mid.y = maxf(height(s, u), height(s1, u)) + 10.0
			_wall_piece(body, mid, a.distance_to(b) + 1.0, b - a)
		s = s1
	# Where the strip leaves the town, close off the parts of its first row outside the town.
	if s_from <= 0.01:
		var s0 := 0.0
		while in_town(RoadPath.centre(s0)) and s0 < 400.0:
			s0 += 2.0
		for side: float in [-1.0, 1.0]:
			var u := 6.0
			while u < reach(s0, side):
				var p := RoadPath.point(s0, u * side)
				if not in_town(p):
					p.y = height(s0, u * side) + 10.0
					_wall_piece(body, p, 4.5, RoadPath.right(s0))
				u += 4.0
	add_child(body)  # after its shapes (see GreyBoxLevel._plant)
	# The far end runs into the City (its own edge walls take over there).


func _wall_piece(body: StaticBody3D, at: Vector3, length: float, along: Vector3) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, 24.0, length)
	col.shape = shape
	col.position = at
	col.rotation.y = atan2(along.x, along.z)
	body.add_child(col)


# --- Places along the road -------------------------------------------------------------------------

func _places() -> void:
	var cp := RoadPath.s_at(RoadPath.stretched(RoadPath.CREEPY_PATH_AT))
	if cp >= s_from and cp < s_to:
		_creepy_path(cp)
	var gs := RoadPath.s_at(RoadPath.stretched(RoadPath.GAS_STATION_AT))
	if gs >= s_from and gs < s_to:
		_gas_station(gs + 25.0)
		_closed_turnoff(gs - 30.0, -1.0, "Beach", 8.0, ASPHALT)
	if tower_s() >= s_from and tower_s() < s_to:
		_tower()
	if monks_s() >= s_from and monks_s() < s_to:
		_monks()
	if s_to >= RoadPath.length() - 0.01:
		_city_end()
		_nedwards_hut()


## The Creepy Path (Phase 27): a dirt track from the road out to the Coven's area, open.
func _creepy_path(s: float) -> void:
	var r := -RoadPath.right(s)
	var start := RoadPath.centre(s) + r * (RoadPath.ROAD_HALF - 0.5)
	var length := RoadPath.HALF_WIDTH - RoadPath.ROAD_HALF + 1.0
	var mid := start + r * length * 0.5
	mid.y = RoadPath.centre(s).y + 0.03 - 0.15
	var strip := _box(mid, Vector3(3.2, 0.3, length), Color(0.42, 0.33, 0.22))
	strip.rotation.y = atan2(r.x, r.z)
	var sign_at := start + r * 3.0 + RoadPath.forward(s) * 3.0 + Vector3(0, 2.2, 0)
	sign_at.y = RoadPath.centre(s).y + 2.2
	var label3d := _sign("Creepy Path", sign_at, null, 110)
	label3d.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_keep.append([Vector2(mid.x, mid.z), length * 0.5 + 6.0])
	_place_marker("Creepy Path", start + r * 8.0 + Vector3(0, 0.3, 0))


## A side road off to one side that ends in a barrier, with a sign.
func _closed_turnoff(s: float, side: float, label: String, width: float, color: Color) -> void:
	var f := RoadPath.forward(s)
	var r := RoadPath.right(s) * side
	var start := RoadPath.centre(s) + r * (RoadPath.ROAD_HALF - 0.5)
	var length := 34.0
	var mid := start + r * length * 0.5
	mid.y = RoadPath.centre(s).y + 0.03 - 0.15
	var strip := _box(mid, Vector3(width, 0.3, length), color)
	strip.rotation.y = atan2(r.x, r.z)
	var end := start + r * (length - 2.0)
	end.y = RoadPath.centre(s).y
	var bar := _box(end + Vector3(0, 0.6, 0), Vector3(width + 2.0, 0.3, 0.3), Color(0.9, 0.85, 0.2))
	bar.look_at_from_position(bar.position, bar.position + f, Vector3.UP)
	for k: float in [-1.0, 1.0]:
		_box(end + f * (width * 0.5 + 0.6) * k + Vector3(0, 0.5, 0), Vector3(0.3, 1.0, 0.3), Color(0.25, 0.25, 0.25))
	var sign_at := end + Vector3(0, 2.2, 0)
	var label3d := _sign(label, sign_at, null, 110)
	label3d.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_keep.append([Vector2(mid.x, mid.z), length * 0.5 + 4.0])
	_place_marker(label, end - r * 6.0 + Vector3(0, 0.3, 0))


## The gas station at Mountain Start, on the right-hand side of the road.
func _gas_station(s: float) -> void:
	var c := RoadPath.point(s, 22.0)
	c.y = RoadPath.centre(s).y
	var gas := Node3D.new()
	gas.name = "GasStation"
	gas.position = c
	var f := RoadPath.forward(s)
	gas.rotation.y = atan2(-f.x, -f.z)  # local -Z points along the road, +X away from it
	add_child(gas)
	_box(Vector3(-2, -0.12, 0), Vector3(30, 0.3, 26), ASPHALT, gas)
	for p: Vector3 in [Vector3(-6, 0, -6.5), Vector3(6, 0, -6.5), Vector3(-6, 0, 6.5), Vector3(6, 0, 6.5)]:
		_box(p + Vector3(0, 2.3, 0), Vector3(0.4, 4.6, 0.4), Color(0.85, 0.85, 0.85), gas)
	_box(Vector3(0, 4.75, 0), Vector3(13, 0.3, 15), Color(0.85, 0.25, 0.2), gas)
	_sign("Gas", Vector3(-6.55, 4.75, 0), gas, 120, Color(1, 1, 1), -PI * 0.5)
	for z: float in [-2.5, 2.5]:
		_pump(Vector3(0, 0, z), gas)
		_box(Vector3(0, 0.1, z), Vector3(1.2, 0.2, 2.2), STONE, gas)
	var shop := _building("GasShop", Vector3.ZERO, Vector2(10, 7), 3.5, Color(0.85, 0.85, 0.8), Color(0.85, 0.25, 0.2), 0.0, 0.0, 1.8)
	remove_child(shop)
	gas.add_child(shop)
	shop.position = Vector3(13, 0, 0)
	shop.rotation.y = -PI * 0.5  # front faces the pumps and the road
	_sign("Shop", Vector3(0, 2.6, 3.52), shop, 90)
	_counter("res://data/shops/gas_station.tres", Vector3(0, 0.15, -1.8), Color(0.85, 0.25, 0.2), shop)
	_keep.append([Vector2(c.x, c.z), 26.0])
	_place_marker("Mountain Start gas station", gas.to_global(Vector3(-9, 0.3, 0)))


## Where the road meets the City: a teleport spot just before its gate.
func _city_end() -> void:
	var s := RoadPath.length() - 6.0
	_place_marker("City gate", RoadPath.centre(s) - RoadPath.forward(s) * 14.0 + Vector3(0, 0.3, 0))


## A debug-menu teleport spot (group "places").
func _place_marker(label: String, at: Vector3) -> void:
	var m := Marker3D.new()
	m.name = label.replace(" ", "")
	m.set_meta("label", label)
	m.position = at
	m.add_to_group("places")
	add_child(m)


# --- The Wizard's side quests (2026-12-15): plain shapes until the photos ----------------------------

func _quest_site(site_name: String, s: float, u: float, label: String, clear: float) -> Node3D:
	var n := Node3D.new()
	n.name = site_name
	n.transform = spot_frame(s, u)
	add_child(n)
	_keep.append([Vector2(n.position.x, n.position.z), clear])
	_place_marker(label, n.to_global(Vector3(-signf(u) * 12.0, 0.3, 0)))
	return n


const TOWER_SIDE := 4.0  # half the tower's width
const TOWER_LOOPS := 8  # ramps, 4 to a loop
const TOWER_RISE := 3.0  # each


static func tower_top() -> float:
	return TOWER_LOOPS * TOWER_RISE


## The Tower of Bazel: a square tower with ramps winding up the outside to the roof.
func _tower() -> void:
	var t := _quest_site("TowerOfBazel", tower_s(), TOWER_U, "Tower of Bazel", 17.0)
	var top := tower_top()
	_box(Vector3(0, top * 0.5 - 1.0, 0), Vector3(TOWER_SIDE * 2.0, top + 2.0, TOWER_SIDE * 2.0), Color(0.6, 0.56, 0.5), t)
	var c := TOWER_SIDE + 1.25  # the middle of the ramps
	var path := Color(0.5, 0.42, 0.32)
	for i in TOWER_LOOPS:
		var y := i * TOWER_RISE
		# One ramp per side, then a landing on the corner.
		var turn := Node3D.new()
		turn.rotation.y = i * PI * 0.5
		t.add_child(turn)
		var run := TOWER_SIDE * 2.0
		var slope := atan2(TOWER_RISE, run)
		var ramp := _box(Vector3(c, y + TOWER_RISE * 0.5 - 0.15, 0), Vector3(2.5, 0.3, run / cos(slope) + 0.1), path, turn)
		ramp.rotation.x = slope  # up towards -Z
		var rail := _box(Vector3(c + 1.2, y + TOWER_RISE * 0.5 + 0.3, 0), Vector3(0.15, 0.6, run / cos(slope)), STONE, turn)
		rail.rotation.x = slope
		_box(Vector3(c, y + TOWER_RISE - 0.15, -c), Vector3(2.5, 0.3, 2.5), path, turn)
		_box(Vector3(c + 1.2, y + TOWER_RISE + 0.3, -c), Vector3(0.15, 0.6, 2.5), STONE, turn)
		_box(Vector3(c, y + TOWER_RISE + 0.3, -c - 1.2), Vector3(2.5, 0.6, 0.15), STONE, turn)
	_box(Vector3(c, top - 0.15, TOWER_SIDE - 1.25), Vector3(2.5, 0.3, 2.5), path, t)  # from the last landing onto the roof
	for x: float in [-3.6, 3.6]:
		for z: float in [-3.6, 3.6]:
			_box(Vector3(x, top + 0.8, z), Vector3(0.7, 1.6, 0.7), STONE, t)
	_box(Vector3(0, top + 0.5, 0), Vector3(0.7, 1.0, 0.7), STONE, t)  # where the scroll lies
	_sign("Tower of Bazel", Vector3(TOWER_SIDE + 0.05, 2.4, 0), t, 110, Color(1, 0.95, 0.8), PI * 0.5)


## The Thunder Monks' courtyard on the mountain: a shrine and three gongs.
const GONGS := [Vector3(-9, 0, -11), Vector3(-9, 0, 11), Vector3(9, 0, -11)]

func _monks() -> void:
	var m := _quest_site("ThunderMonks", monks_s(), MONKS_U, "Thunder Monks", 24.0)
	_box(Vector3(0, -0.1, 0), Vector3(24, 0.4, 28), STONE, m)
	for x: float in [-13.5, -6.5]:
		for z: float in [-3.0, 3.0]:
			_box(Vector3(x + 2.0, 2.1, z), Vector3(0.5, 4.0, 0.5), Color(0.6, 0.15, 0.12), m)
	_box(Vector3(-8, 4.3, 0), Vector3(10, 0.5, 9), Color(0.25, 0.3, 0.4), m)
	_box(Vector3(-8, 4.9, 0), Vector3(6, 0.7, 5), Color(0.25, 0.3, 0.4), m)
	_sign("Thunder Monks", Vector3(-2.9, 4.3, 0), m, 110, Color(1, 0.95, 0.8), PI * 0.5)


## Nedward the Foul's hut, just outside the City walls.
func _nedwards_hut() -> void:
	var h := _quest_site("NedwardsHut", nedward_s(), NEDWARD_U, "Nedward the Foul", 11.0)
	var hut := _building("Hut", Vector3.ZERO, Vector2(5, 4.5), 2.9, Color(0.4, 0.33, 0.24), Color(0.3, 0.32, 0.18), 0.0, 0.0, 1.5)
	remove_child(hut)
	h.add_child(hut)
	hut.position = Vector3(3, 0, 0)
	hut.rotation.y = -PI * 0.5  # the door faces the road
	_sign("Keep out (come in)", Vector3(0, 2.75, 2.32), hut, 50)
