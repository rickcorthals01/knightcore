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
const COLUMNS := [-60.0, -55.0, -50.0, -47.0, -44.0, -41.0, -38.0, -35.0, -32.0, -29.0, -26.0, -23.0, -20.0, -17.0, -14.0, -11.0, -8.0, -5.5, -4.2, 0.0,
	4.2, 5.5, 8.0, 11.0, 14.0, 17.0, 20.0, 23.0, 26.0, 29.0, 32.0, 35.0, 38.0, 41.0, 44.0, 47.0, 50.0, 55.0, 60.0]
const ROWS_PER_FRAME := 8  # how much gets built each frame while loading in the background

## Smalltowne's ground: the strip sinks under it where they overlap.
const TOWN := Rect2(-100, -95, 250, 240)
## The ground far below and beyond everything (seen from the mountain road).
const FLOOR_Y := -5.0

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
## The look (GDD §30), and the trodden paths drawn on the land: [from, to] (x, z).
var _look: ForestLook
var _paths: Array = []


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


static func _mana_near(s: float) -> float:
	return absf(s - ManaRoad.FROM_S)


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
		y = lerpf(road_y - 0.02, y, smoothstep(5.0, 11.0, absf(s - _deep_s())))  # and for the Deep Black Forest
	else:
		y = lerpf(road_y - 0.02, y, smoothstep(6.0, 13.0, absf(s - HuntersLodge.ROAD_S)))  # and on the right for the Hunters Lodge
		y = lerpf(road_y - 0.02 - ManaRoad.drop(a), y, smoothstep(8.0, 36.0, _mana_near(s)))  # and the road down to the Mana Well
	for p: Dictionary in spots():  # level ground round the pretty places, and the beds of their ponds
		if absf(s - p.s) < 34.0 and u * p.side > 0.0:
			var d := Vector2(s - p.s, u - p.u).length()
			y = lerpf(p.y, y, smoothstep(13.0, 26.0, d))
			if p.r > 0.0:
				y -= POND_DEPTH * (1.0 - smoothstep(p.r - 3.5, p.r + 0.6, d))
	if a < ROAD_FLAT:
		y = road_y - 0.02
	# The Thunder Monks (2026-12-15): a flat shelf cut into the mountainside, on the left.
	if u < 0.0:
		y = lerpf(road_y - 0.02, y, smoothstep(17.0, 27.0, absf(s - monks_s())))
	return maxf(y, FLOOR_Y + 0.6)


const ROAD_FLAT := 5.6

## The pretty places in the Black Forest (2026-12-16): [metres along the road, side, what, pond radius].
## Each has a path that leaves the road, goes past it and comes back.
const SPOTS := [[640.0, 1.0, "pond", 8.5], [1010.0, -1.0, "glade", 0.0], [1380.0, 1.0, "fallen", 5.5],
	[1740.0, -1.0, "pond", 8.0], [2080.0, 1.0, "glade", 0.0], [2360.0, -1.0, "fallen", 5.5]]
const SPOT_U := 31.0  # how far from the road
const POND_DEPTH := 1.15
const WATER_DOWN := 0.34  # the water is this far below the land round it
static var _spots: Array = []


## The same, worked out: s, u, side, y (the land's height there), r, what. On the other side of the
## road if the bend is too tight on this one.
static func spots() -> Array:
	if _spots.is_empty():
		var out: Array = []
		for p: Array in SPOTS:
			var side: float = p[1]
			if minf(reach(p[0] - 20.0, side), reach(p[0] + 20.0, side)) < 50.0:
				side = -side
			out.append({"s": p[0], "u": SPOT_U * side, "side": side, "y": RoadPath.centre(p[0]).y - 0.02, "r": p[3], "what": p[2]})
		_spots = out
	return _spots


## Is this world point in (or right beside) a pond?
static func in_pond(world: Vector3) -> bool:
	var l := RoadPath.local_of(world)
	return spots().any(func(p: Dictionary) -> bool: return p.r > 0.0 and Vector2(l.x - p.s, l.y - p.u).length() < p.r + 1.5)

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


## Granny's quest (GDD §32): the clearing where Mildred waits for her delivery, and the little wood just
## outside the City walls where Boris lives.
const MILDRED_U := 25.0
const BORIS_U := -27.0


static func mildred_s() -> float:
	return _creepy_s() + 70.0


static func boris_s() -> float:
	return RoadPath.length() - 92.0


static var _deep_cache := -1.0


static func _deep_s() -> float:
	if _deep_cache < 0.0:
		_deep_cache = DeepForest.entry_s()
	return _deep_cache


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
	_look = ForestLook.new()
	_look.name = "Look"
	add_child(_look)
	_look.set_process(s_from <= 0.01)  # the forest sets the mood
	_places()
	var rows := maxi(1, ceili((s_to - s_from) / ROW))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pines: Array[Transform3D] = []
	var prev: Array = []
	var prev_s := s_from
	for i in rows + 1:
		var s := minf(s_from + i * ROW, s_to)
		var row := _row(s)
		if not prev.is_empty():
			var from := prev
			if spots().any(func(p: Dictionary) -> bool: return p.r > 0.0 and absf(s - p.s) < p.r + 8.0):
				for k in 2:  # finer round a pond, for its shore
					var between := _row(lerpf(prev_s, s, (k + 1) / 3.0))
					_land_quads(st, from, between)
					from = between
			_land_quads(st, from, row)
			_trees(pines, prev_s, s)
			_extras(prev_s, s, i)
		prev = row
		prev_s = s
		if background and i % ROWS_PER_FRAME == 0 and is_inside_tree():
			await get_tree().process_frame
	st.index()
	await _breathe(background)
	st.generate_normals()
	var land_mesh := st.commit()
	var land := MeshInstance3D.new()
	land.name = "Land"
	land.mesh = land_mesh
	land.material_override = _land_material()
	add_child(land)
	await _breathe(background)
	var body := StaticBody3D.new()
	body.name = "LandCollision"
	var col := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(land_mesh.get_faces())
	shape.backface_collision = true
	col.shape = shape
	body.add_child(col)
	add_child(body)
	await _breathe(background)
	for i in range(0, _tall.size(), 500):
		_look.plant(_tall.slice(i, i + 500))
		await _breathe(background)
	_look.undergrowth(_ferns, _bushes, _grass)
	await _breathe(background)
	WorldLook.plant(self, pines, WorldLook.material("bark", 2.2), [WorldLook.leaf_material(Color(1.0, 1.1, 0.8)), WorldLook.leaf_material(Color(0.8, 1.0, 0.75))])
	await _breathe(background)
	_walls()
	await _breathe(background)
	var merged := 0
	for g: Dictionary in MeshMerge.collect(self, 60.0):
		MeshMerge.merge(self, g)
		merged += 1
		if merged % 6 == 0:
			await _breathe(background)
	ready_to_use = true


## While loading in the background: let the game draw a frame before the next piece.
func _breathe(background: bool) -> void:
	if background and is_inside_tree():
		await get_tree().process_frame


## One row of the land across the road at s: [[point, (u, s), which land], ...].
func _row(s: float) -> Array:
	var row: Array = []
	var reach_l := reach(s, -1.0)
	var reach_r := reach(s, 1.0)
	var m := mix(s)
	var land := Color(m.x, m.y, m.z)
	for col_u: float in COLUMNS:
		var u := clampf(col_u, -reach_l, reach_r)
		var p := RoadPath.point(s, u)
		p.y = height(s, u)
		if in_town(p):
			# Just under the town's own ground at its edge, well under it further in.
			p.y = -0.4 if TOWN.grow(-9.0).has_point(Vector2(p.x, p.z)) else minf(p.y, -0.03)
		row.append([p, Vector2(u, s), land])
	if m.z > 0.02:  # on the mountain: down to the plain, for who looks at it from below
		var last: Vector3 = row[-1][0]
		var fall := maxf(last.y - FLOOR_Y, 0.1)
		var out := RoadPath.right(s) * fall * 0.35
		row.append([Vector3(last.x + out.x, FLOOR_Y, last.z + out.z), Vector2(reach_r + fall, s), land])
	else:
		row.append([row[-1][0], Vector2(reach_r, s), land])
	return row


func _land_quads(st: SurfaceTool, a: Array, b: Array) -> void:
	for j in a.size() - 1:
		if a[j][0] == a[j + 1][0] and b[j][0] == b[j + 1][0]:
			continue  # past the edge, on the inside of a bend
		# Two triangles per cell, wound so they face up.
		for v: Array in [a[j], b[j], a[j + 1], a[j + 1], b[j], b[j + 1]]:
			st.set_uv(v[1])
			st.set_color(v[2])
			st.add_vertex(v[0])


## Moss, meadow or mountain with the road and the paths drawn on it (see road_land.gdshader).
func _land_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/road_land.gdshader")
	for t: Array in [["moss_tex", "moss"], ["grass_tex", "grass"], ["road_tex", "cobble"], ["path_tex", "forest_path"], ["rock_tex", "boulder"]]:
		m.set_shader_parameter(t[0], load(WorldLook.TEX % t[1]))
	var lines: PackedVector4Array = []
	for l: Array in _paths.slice(0, 40):
		lines.append(Vector4(l[0].x, l[0].y, l[1].x, l[1].y))
	m.set_shader_parameter("line_count", lines.size())
	lines.resize(40)
	m.set_shader_parameter("lines", lines)
	var ponds: PackedVector3Array = []
	for p: Dictionary in spots():
		if p.r > 0.0 and p.s >= s_from and p.s < s_to:
			var at := RoadPath.point(p.s, p.u)
			ponds.append(Vector3(at.x, at.z, p.r))
	m.set_shader_parameter("pond_count", ponds.size())
	ponds.resize(8)
	m.set_shader_parameter("ponds", ponds)
	return m


## The same clothes as Smalltowne, with stone for rocks and rails (GDD §30).
func _material(color: Color, grid: bool = true) -> StandardMaterial3D:
	if grid and color in [ROCK, RAIL]:
		return WorldLook.material("boulder", 2.2, Color(1, 1, 1), true)
	return TownLook.clothes(color) if grid else super(color, grid)


func _building(building_name: String, center: Vector3, size: Vector2, tall: float, wall: Color, roof: Color,
		rot_y: float = 0.0, door: float = 0.0, door_width: float = 1.8, floor_color: Color = Color(0.45, 0.3, 0.18)) -> Node3D:
	var b := super(building_name, center, size, tall, TownLook.wall_color(building_name, wall), roof, rot_y, door, door_width, floor_color)
	TownLook.dress_house(b, size, tall, door, door_width)
	return b


func _trees(pines: Array[Transform3D], s0: float, s1: float) -> void:
	var m := mix(s0)
	# Trees per row: thick in the forest, sparse at Mountain Start, scattered on the mountain.
	var count := roundi(9.0 * m.x + 1.3 * m.y + 1.6 * m.z + _rng.randf() - 0.5)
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
		var turn := Basis(Vector3.UP, _rng.randf() * TAU)
		if m.x > 0.35:
			_tall.append(Transform3D(turn.scaled(Vector3.ONE * size * 0.72), p))
		else:
			pines.append(Transform3D(turn.scaled(Vector3.ONE * size * 0.8), p))
	if m.x > 0.35:
		_undergrowth(s0, s1)


var _tall: Array = []
var _ferns: Array = []
var _bushes: Array = []
var _grass: Array = []


## Ferns, bushes and grass on the forest floor: in patches, more of them along the road.
func _undergrowth(s0: float, s1: float) -> void:
	for k in 26:
		var s := _rng.randf_range(s0, s1)
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		var u := (6.0 + 40.0 * pow(_rng.randf(), 1.7)) * side
		if absf(u) > reach(s, side) - 2.0:
			continue
		var p := RoadPath.point(s, u)
		if TOWN.grow(4.0).has_point(Vector2(p.x, p.z)):
			continue
		_grow(p, s, u, _n(s * 2.3 + 400.0, u * 2.3))


## One plant at p; patch says which kind grows here. Never on a path or in a pond.
func _grow(p: Vector3, s: float, u: float, patch: float) -> void:
	var flat := Vector2(p.x, p.z)
	for l: Array in _paths:
		if Geometry2D.get_closest_point_to_segment(flat, l[0], l[1]).distance_to(flat) < 1.9:
			return
	for q: Dictionary in spots():
		if q.r > 0.0 and Vector2(s - q.s, u - q.u).length() < q.r + 0.4:
			return
	p.y = height(s, u) - 0.05
	var turn := Basis(Vector3.UP, _rng.randf() * TAU)
	var roll := _rng.randf() + patch
	if roll > 0.72:
		_ferns.append(Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.7, 1.35)), p))
	elif roll < 0.1 and absf(u) > 8.0:
		_bushes.append(Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.8, 1.6)), p))
	else:
		_grass.append(Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.35, 0.75)), p))


## One of the pretty places (GDD §30): a path off the road and back, past a pond, an old stump in a
## glade, or a fallen giant you walk under.
func _pretty_place(q: Dictionary) -> void:
	var side: float = q.side
	var put := func(ds: float, u: float, up: float = 0.0) -> Vector3:
		var p := RoadPath.point(q.s + ds, u * side)
		p.y = height(q.s + ds, u * side) + up
		return p
	var bends: Array = [Vector2(-34, 3), Vector2(-21, 14), Vector2(-8, 19.5), Vector2(8, 19.5), Vector2(21, 14), Vector2(34, 3)]
	for i in bends.size() - 1:
		var a: Vector3 = put.call(bends[i].x, bends[i].y, 0.0)
		var b: Vector3 = put.call(bends[i + 1].x, bends[i + 1].y, 0.0)
		_paths.append([Vector2(a.x, a.z), Vector2(b.x, b.z)])
	var middle: Vector3 = put.call(0.0, SPOT_U, 0.0)
	_keep.append([Vector2(middle.x, middle.z), 11.5])
	if q.what == "fallen":
		for along: Vector2 in [Vector2(-16, 8), Vector2(-14, 14), Vector2(-11, 22)]:  # no trees growing through it
			var log_at: Vector3 = put.call(along.x, along.y, 0.0)
			_keep.append([Vector2(log_at.x, log_at.z), 5.5])
	var label: String = {"pond": "Forest pond", "glade": "Forest glade", "fallen": "Fallen giant"}[q.what]
	_place_marker(label + (" 2" if q.s > 1500.0 else ""), put.call(0.0, 18.5, 0.3))
	var r: float = q.r
	if r > 0.0:
		_look.pond(Vector3(middle.x, q.y - WATER_DOWN, middle.z), r + 0.4)
		# Stepping stones across it, and a few rocks on the shore.
		var stones := 6 if r > 7.0 else 3
		for i in stones:
			var p: Vector3 = put.call(-r + 1.4 + i * (2.0 * r - 2.8) / (stones - 1.0), SPOT_U + sin(i * 1.9), 0.0)
			p.y = q.y - WATER_DOWN + 0.06  # their tops are dry
			_look.boulder(p, Vector3(_rng.randf_range(1.6, 2.2), _rng.randf_range(1.1, 1.5), _rng.randf_range(1.5, 2.1)), _rng.randf() * TAU, i)
		for a: float in [0.6, 2.3, 4.0, 5.3]:
			_look.boulder(put.call(cos(a) * (r + 1.0), SPOT_U + sin(a) * (r + 1.0), 0.1), Vector3.ONE * _rng.randf_range(1.0, 2.3), a, int(a * 3.0))
	match q.what:
		"pond":
			_look.stump(put.call(-r - 0.8, SPOT_U - 6.6, 0.0), 0.95, _rng.randf() * TAU)
			_look.fallen(put.call(r + 1.0, SPOT_U - 8.0, 0.45), put.call(r + 5.6, SPOT_U - 4.6, 0.75), 0.55)
			_look.shaft(put.call(3.0, SPOT_U + 2.0, 0.0), 1.7)
			_look.shaft(put.call(-13.0, 19.0, 0.0), 1.1)
		"glade":
			_look.stump(middle, 1.7, 1.0)
			for a: float in [0.4, 1.5, 2.9, 4.4, 5.5]:
				_look.boulder(put.call(cos(a) * 7.5, SPOT_U + sin(a) * 7.5, 0.15), Vector3.ONE * _rng.randf_range(1.2, 2.6), a, int(a * 3.0))
			for d: Vector2 in [Vector2(0, 0), Vector2(-5, 4), Vector2(5.5, -3)]:
				_look.shaft(put.call(d.x, SPOT_U + d.y, 0.0), 1.9)
		"fallen":
			# Its roots by the road side of the path, its top on a rock past it: you walk under it.
			_look.fallen(put.call(-15.0, 11.5, 3.2), put.call(-9.5, 29.0, 5.0), 0.95)
			_look.boulder(put.call(-9.7, 27.6, 1.7), Vector3(5.0, 7.2, 4.6), 0.7, 1)
			_look.boulder(put.call(-14.6, 12.8, 0.7), Vector3(4.0, 4.9, 3.6), 2.0, 2)
			_look.shaft(put.call(4.0, 22.0, 0.0), 1.6)
	# Extra ferns and grass round it.
	for i in 90:
		var a := _rng.randf() * TAU
		var away := _rng.randf_range(2.5 if r == 0.0 else r + 0.6, 15.0)
		var ds := cos(a) * away
		var u: float = (SPOT_U + sin(a) * away) * side
		_grow(RoadPath.point(q.s + ds, u), q.s + ds, u, 0.2)


func _kept_clear(p: Vector3) -> bool:
	for l: Array in _paths:
		if Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), l[0], l[1]).distance_to(Vector2(p.x, p.z)) < 3.4:
			return true
	for k: Array in _keep:
		if Vector2(p.x, p.z).distance_to(k[0]) < k[1]:
			return true
	return false


## Rocks and guard rails, row by row.
func _extras(s0: float, s1: float, i: int) -> void:
	var m := mix(s0)
	# Guard rail on the drop side of the mountain road (not where the road to the Mana Well leaves).
	if m.z > 0.4 and minf(_mana_near(s0), _mana_near(s1)) > 6.5:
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
			p.y = height(s, u) + size.y * 0.15
			_look.boulder(p, size, _rng.randf() * TAU, _rng.randi_range(0, 2))


const WAY_OUT := 6.5  # half as wide as the gap for a track


## Invisible walls along both edges of the strip, and across its ends where they're open.
func _walls() -> void:
	var body := StaticBody3D.new()
	body.name = "Edges"
	# The ways out on the left, to the Coven and the Deep Black Forest: gaps just as wide as their tracks.
	# And on the right, to the Hunters Lodge. [where, side]
	var gaps := [[_creepy_s(), -1.0], [_deep_s(), -1.0], [HuntersLodge.ROAD_S, 1.0], [ManaRoad.FROM_S, 1.0]]
	var s := s_from
	while s < s_to:
		var s1 := minf(s + 24.0, s_to)
		for g: Array in gaps:
			for cut: float in [float(g[0]) - WAY_OUT, float(g[0]) + WAY_OUT]:
				if cut > s + 0.01 and cut < s1:
					s1 = cut
		for side: float in [-1.0, 1.0]:
			if gaps.any(func(g: Array) -> bool: return side == g[1] and absf((s + s1) * 0.5 - float(g[0])) < WAY_OUT):
				continue
			var u := minf(reach(s, side), reach(s1, side)) * side
			var a := RoadPath.point(s, u)
			var b := RoadPath.point(s1, u)
			if in_town(a) and in_town(b):
				continue
			var mid := (a + b) * 0.5
			# From under the lowest ground along it to well over the highest (the land can step: the Monks' shelf).
			var low := INF
			var high := -INF
			for k in 9:
				var h := height(lerpf(s, s1, k / 8.0), u)
				low = minf(low, h)
				high = maxf(high, h)
			mid.y = (low + high) * 0.5 + 8.0
			_wall_piece(body, mid, a.distance_to(b) + 1.0, b - a, high - low + 28.0)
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


func _wall_piece(body: StaticBody3D, at: Vector3, length: float, along: Vector3, tall: float = 24.0) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, tall, length)
	col.shape = shape
	col.position = at
	col.rotation.y = atan2(along.x, along.z)
	body.add_child(col)


# --- Places along the road -------------------------------------------------------------------------

func _places() -> void:
	for p: Dictionary in spots():
		if p.s >= s_from and p.s < s_to:
			_pretty_place(p)
	var cp := RoadPath.s_at(RoadPath.stretched(RoadPath.CREEPY_PATH_AT))
	if cp >= s_from and cp < s_to:
		_turn_off(cp, "Creepy Path")
	if _deep_s() >= s_from and _deep_s() < s_to:
		_turn_off(_deep_s(), "Deep Black Forest")
	if HuntersLodge.ROAD_S >= s_from and HuntersLodge.ROAD_S < s_to:
		_turn_off(HuntersLodge.ROAD_S, "Hunters Lodge", 1.0, 6.4)
	if ManaRoad.FROM_S >= s_from and ManaRoad.FROM_S < s_to:
		_turn_off(ManaRoad.FROM_S, "Mana Well", 1.0, 6.8, true)
	var gs := RoadPath.s_at(RoadPath.stretched(RoadPath.GAS_STATION_AT))
	if gs >= s_from and gs < s_to:
		_gas_station(gs + 25.0)
		_closed_turnoff(gs - 30.0, -1.0, "Beach", 8.0, ASPHALT)
	if tower_s() >= s_from and tower_s() < s_to:
		_tower()
	if monks_s() >= s_from and monks_s() < s_to:
		_monks()
	if mildred_s() >= s_from and mildred_s() < s_to:
		_keep.append([_flat_at(mildred_s(), MILDRED_U), 5.5])
	if boris_s() >= s_from and boris_s() < s_to:
		_boar_wood()
	if s_to >= RoadPath.length() - 0.01:
		_city_end()
		_nedwards_hut()


## An open track off one side of the road (-1 left, 1 right), with a lantern: the Creepy Path out to the
## Coven's area (Phase 27), the one into the Deep Black Forest, and the road to the Hunters Lodge.
func _turn_off(s: float, label: String, side: float = -1.0, width: float = 3.2, down := false) -> void:
	var r := RoadPath.right(s) * side
	var start := RoadPath.centre(s) + r * (RoadPath.ROAD_HALF - 0.5)
	var length := RoadPath.HALF_WIDTH - RoadPath.ROAD_HALF + 1.0
	var mid := start + r * length * 0.5
	mid.y = RoadPath.centre(s).y + 0.03 - 0.15
	if not down:
		var strip := _box(mid, Vector3(width, 0.3, length), Color(0.42, 0.33, 0.22))
		strip.rotation.y = atan2(r.x, r.z)
		(strip.get_child(0) as Node3D).visible = false  # drawn on the land
	var lanes: Array = [0.0] if width < 4.0 else [-1.7, 0.0, 1.7]  # a wide track is drawn as three beside each other
	var f := RoadPath.forward(s)
	for lane: float in lanes:
		var from := Vector2(start.x, start.z) + Vector2(f.x, f.z) * lane
		_paths.append([from, from + Vector2(r.x, r.z) * (length + 2.0)])
	var lamp := StreetLamp.new()
	lamp.style = StreetLamp.Style.LANTERN
	lamp.position = start + r * 4.5 - f * (1.6 + width * 0.5)
	lamp.position.y = RoadPath.centre(s).y
	add_child(lamp)
	var sign_at := start + r * 3.0 + f * (1.4 + width * 0.5) + Vector3(0, 2.2, 0)
	sign_at.y = RoadPath.centre(s).y + 2.2
	var label3d := _sign(label, sign_at, null, 110)
	label3d.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_keep.append([Vector2(mid.x, mid.z), 10.0])
	_place_marker(label, start + r * 8.0 + Vector3(0, 0.3, 0))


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


static func _flat_at(s: float, u: float) -> Vector2:
	var p := RoadPath.point(s, u)
	return Vector2(p.x, p.z)


## Boris's home: a ring of trees round a mud puddle.
func _boar_wood() -> void:
	_keep.append([_flat_at(boris_s(), BORIS_U), 5.5])
	for i in 34:
		var a := i * 2.4
		var far := 7.0 + (i % 5) * 2.4
		var s := boris_s() + cos(a) * far
		var u := BORIS_U + sin(a) * far
		if u > -13.0:
			continue
		var p := RoadPath.point(s, u)
		p.y = height(s, u) - 0.2
		_tall.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * (0.6 + (i % 4) * 0.12)), p))
	var mud := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 2.2
	disc.bottom_radius = 2.2
	disc.height = 0.06
	disc.radial_segments = 14
	mud.mesh = disc
	mud.material_override = WorldLook.material("dirt", 2.0, Color(0.5, 0.38, 0.28))
	var at := RoadPath.point(boris_s() + 1.5, BORIS_U - 2.0)
	at.y = height(boris_s() + 1.5, BORIS_U - 2.0) - 0.015
	mud.position = at
	add_child(mud)


## Nedward the Foul's hut, just outside the City walls.
func _nedwards_hut() -> void:
	var h := _quest_site("NedwardsHut", nedward_s(), NEDWARD_U, "Nedward the Foul", 11.0)
	var hut := _building("Hut", Vector3.ZERO, Vector2(5, 4.5), 2.9, Color(0.4, 0.33, 0.24), Color(0.3, 0.32, 0.18), 0.0, 0.0, 1.5)
	remove_child(hut)
	h.add_child(hut)
	hut.position = Vector3(3, 0, 0)
	hut.rotation.y = -PI * 0.5  # the door faces the road
	_sign("Keep out (come in)", Vector3(0, 2.75, 2.32), hut, 50)
