class_name City
extends GreyBoxLevel
## The City, laid out again (GDD §38, 2026-12-17) after medieval Bruges: an oval wall and moat, canals,
## the market square with the King and the belfry, and blocks of terraces with stepped gables. The
## layout itself (streets, water, squares, every house) is CityPlan, written by
## tools/draw_city_plan.js, which checks that nothing overlaps; city_test checks it again.
## Mountain Drive comes in on the west road. RegionStreamer builds it as you get close and frees it
## when you're far away.
##
## Everything is built in the City's own space: +X east, +Z south, the roundabout at the origin,
## the ground at y 0. frame() places that space at the end of the road. The debug-menu places
## and the parked cars don't belong to this node (add_fixed() puts them in the level), so they're
## there even while the City isn't loaded.

## Positions are in metres (older code multiplies by K, from when the City was squeezed).
const K := 1.0
const BOUNDS := Rect2(-330, -260, 710, 577.5)  # the City's edges: the wall, the moat and the fields round it
const ENTRY := Vector3(-330, 0, 98)  # where Mountain Drive arrives
const LAYOUT := 2  # goes up when the City is laid out again, so old saves are put at the gate
const SKIRT := 110.0  # the plateau and trees reach this far past the edge (not on the west side)
const ROAD_TOP := 0.02
const WALK_TOP := 0.15
const ISLAND_R := 8.0  # the stone island under the King
const RING_R := 26.0  # how far round the King people stroll and cars turn
## The market square (the Markt), round the King.
const SQUARE := Rect2(-36, -32, 72, 64)

## The city wall: a rounded oval, |dx / a|^n + |dz / b|^n = 1 round WALL_C (City space, after K).
const WALL_C := Vector2(20, 32)
const WALL_AB := Vector2(290, 218)
const WALL_N := 3.5
const WALL_H := 9.0
const WALL_THICK := 3.0
## The moat runs MOAT_OFF outside the wall.
const MOAT_OFF := 10.0
const MOAT_W := 12.0
const WATER_Y := -0.35  # the water's surface
const WATER_DEPTH := 1.4  # the bottom of a canal
const BANK := 3.0  # the slope from the quay down to the bottom
const CELL := 2.5  # the ground's grid
## The street that runs round just inside the wall.
const RAMPARTS := "Ring"

const GRASS := Color(0.36, 0.5, 0.3)
const ASPHALT := Color(0.24, 0.24, 0.27)
const COBBLE := Color(0.47, 0.44, 0.4)
const QUAY := Color(0.6, 0.58, 0.55)
const WATER := Color(0.28, 0.45, 0.52)
const PAVEMENT := Color(0.62, 0.6, 0.58)
const DIRT := Color(0.5, 0.4, 0.28)
const STONE := Color(0.72, 0.72, 0.76)
const DARK_STONE := Color(0.48, 0.47, 0.5)
const PLASTER := Color(0.85, 0.8, 0.68)
const WOOD := Color(0.45, 0.3, 0.18)
const BEAM := Color(0.3, 0.2, 0.12)
const ROOF := Color(0.42, 0.2, 0.16)
const SLATE := Color(0.3, 0.32, 0.38)
const STATUE := Color(0.66, 0.68, 0.72)
const BELFRY := Color(0.6, 0.42, 0.32)
const FLOOR := Color(0.5, 0.45, 0.4)  # _building's floors
const LINE := Color(0.9, 0.9, 0.85)

## Which way a building's front faces (its rot_y).
const FACE_S := 0.0
const FACE_E := PI * 0.5
const FACE_N := PI
const FACE_W := -PI * 0.5

## Roads out of the City that are closed for now (all but the west road): [road, the end it leaves by].
const CLOSED_EXITS := ["South", "SouthWest", "Avenue", "Keep", "East", "HQRoad"]

## The Hospital's middle; its front faces west.
const HOSPITAL := Vector2(26, 92)

## The shady district, behind its wall, with one gate on the west side at GATE_Z.
const SHADY := Rect2(188, -36, 102, 148)
const STRANGE_POTIONS := Vector2(250, 27)
const SQUAT := Vector2(272, 27)
const GATE_Z := 38.0
const GATE_W := 10.0
## The ground round the Nightclub: no houses, no trees.
const CLUB_GROUND := Rect2(-48, -181, 160, 64)

## Debug-menu places: [label, City position, the way you look (x, z)].
const PLACES := [
	["City", Vector3(0, 0.3, 39), Vector2(0, -1)],
	["City Hospital", Vector3(6.4, 0.3, 92), Vector2(1, 0)],
	["City Inn", Vector3(-34.5, 0.3, 25), Vector2(-1, 0)],
	["Arms Shop", Vector3(-78, 0.3, 92.5), Vector2(0, -1)],
	["Burgers", Vector3(-111.75, 0.3, 110), Vector2(-1, 0)],
	["City night shop", Vector3(-106.5, 0.3, 141), Vector2(-1, 0)],
	["Knight Hall", Vector3(-103.5, 0.3, -62), Vector2(-1, 0)],
	["Wizard Guild", Vector3(85, 0.3, 139.5), Vector2(0, 1)],
	["Town Hall", Vector3(36.5, 0.3, 0), Vector2(1, 0)],
	["Nightclub", Vector3(46.5, 0.3, -139), Vector2(1, 0)],
	["Shady district", Vector3(182.5, 0.3, 38), Vector2(1, 0)],
	["Gentleman's Club", Vector3(264, 0.3, 42), Vector2(0, 1)],
	["Shady Inn", Vector3(206, 0.3, 41), Vector2(0, 1)],
	["City gas station", Vector3(-232, 0.3, 90), Vector2(0, -1)],
	["Potion Seller", Vector3(30, 0.3, 131.5), Vector2(0, 1)],
	["Workshop", Vector3(-176, 0.3, 15), Vector2(0, -1)],
	["Sparring field", Vector3(-176.5, 0.3, -61), Vector2(-1, 0)],
]
## Parked cars to steal, in the marked spaces: [name, City position, yaw in City space, paint].
const CARS := [
	["CityCarA", Vector3(-77.5, 0.6, 99), PI, Color(0.7, 0.68, 0.6)],
	["CityCarB", Vector3(10.5, 0.6, -138.5), PI, Color(0.12, 0.12, 0.14)],
	["CityCarC", Vector3(-186.5, 0.6, 13.8), PI, Color(0.85, 0.85, 0.88)],
	["CityCarD", Vector3(231.5, 0.6, 32.6), PI * 0.5, Color(0.35, 0.3, 0.15)],
	["CityCarE", Vector3(-65.5, 0.6, 99), PI, Color(0.25, 0.4, 0.6)],
	["CityCarF", Vector3(-89.5, 0.6, 145), 0.0, Color(0.6, 0.2, 0.15)],
	["CityCarG", Vector3(-71.5, 0.6, 145), 0.0, Color(0.3, 0.4, 0.3)],
	["CityCarH", Vector3(-82.5, 0.6, 115.5), 0.0, Color(0.75, 0.6, 0.2)],
	["CityCarI", Vector3(-19.5, 0.6, -152), PI, Color(0.55, 0.15, 0.4)],
	["CityCarJ", Vector3(19.5, 0.6, -152), PI, Color(0.2, 0.2, 0.24)],
	["CityCarK", Vector3(-10.5, 0.6, -120), 0.0, Color(0.8, 0.78, 0.7)],
	["CityCarL", Vector3(22.5, 0.6, -138.5), 0.0, Color(0.15, 0.35, 0.45)],
	["CityCarM", Vector3(202.5, 0.6, -64.5), PI, Color(0.45, 0.45, 0.5)],
]

## Knight cars (Phase 24): a lance and a bumper shield; only Knights drive them.
## [name, City position, yaw in City space, paint, name shown, keys flag].
const KNIGHT_CARS := [
	["CityLanceCar", Vector3(-187.6, 0.6, -80), 0.0, Color(0.85, 0.85, 0.9), "Knight car", ""],
	["CityKnightSubaru", Vector3(-101.5, 0.6, -76.5), 0.0, Color(0.15, 0.25, 0.6), "Knight Subaru", "kh_subaru_keys"],
]

## Lamps along the streets every this many metres (alternating sides).
const LAMP_EVERY := 32.0

## Static meshes are merged per patch this many metres across (MeshMerge).
const MERGE_CELL := 40.0

## True once everything is built.
var ready_to_use := false
## What it looks like (GDD §30.3).
var look: CityLook

var _rng := RandomNumberGenerator.new()
var _oaks: Array[Transform3D] = []
var _pines: Array[Transform3D] = []
var _lamp_spots: Array[Vector3] = []
## Ground that's taken (City x, z), so the filler buildings keep off it.
var _taken: Array[Rect2] = []
## Doors that need a way in: [point, the way the front faces] (City x, z). Lots: [Rect2].
var _doors: Array = []
var _lots: Array[Rect2] = []
## People walking about: [npc, route (global points), next index, step (+1/-1), wait].
var _strollers: Array = []
var _stroll_timer := 0.0

static var _road_cache: Array = []
static var _water_cache: Array = []
static var _frame: Transform3D
static var _has_frame := false


# --- Where the City is -----------------------------------------------------------------------------

## A layout point (before K) in City space.
static func at(x: float, z: float) -> Vector2:
	return Vector2(x, z) * K


static func at3(p: Vector3) -> Vector3:
	return Vector3(p.x * K, p.y, p.z * K)


## The streets of CityPlan: [name, centre line, width, colour].
static func roads() -> Array:
	if _road_cache.is_empty():
		for s: Array in CityPlan.STREETS:
			_road_cache.append([s[0], (s[3] as Array).duplicate(), float(s[2]), DIRT if s[1] == "dirt" else COBBLE])
	return _road_cache


## The points of one street.
static func street_line(road_name: String) -> Array:
	for r: Array in roads():
		if r[0] == road_name:
			return r[1]
	return []


## How far out a point is on the wall's oval: below 1 inside, 1 on the wall. `grow` moves the oval out.
static func wall_s(p: Vector2, grow: float = 0.0) -> float:
	var d := (p - WALL_C).abs()
	return pow(d.x / (WALL_AB.x + grow), WALL_N) + pow(d.y / (WALL_AB.y + grow), WALL_N)


## Is a City point inside the wall, at least `margin` metres in?
static func inside_wall(p: Vector2, margin: float = 0.0) -> bool:
	return wall_s(p, -margin) < 1.0


## Points round the wall's oval (grown by `grow`), closed (the last is the first).
static func wall_line(grow: float = 0.0, count: int = 240) -> Array:
	var out: Array = []
	for i in count + 1:
		var a := TAU * i / count
		var c := cos(a)
		var s := sin(a)
		out.append(WALL_C + Vector2(signf(c) * pow(absf(c), 2.0 / WALL_N) * (WALL_AB.x + grow),
			signf(s) * pow(absf(s), 2.0 / WALL_N) * (WALL_AB.y + grow)))
	return out


## All the water: [centre line, half width]. The moat, the canals, and the ponds (one point each).
static func water() -> Array:
	if _water_cache.is_empty():
		_water_cache.append([wall_line(MOAT_OFF), MOAT_W * 0.5])
		for c: Array in CityPlan.WATER:
			_water_cache.append([(c[0] as Array).duplicate(), float(c[1]) * 0.5])
		for p: Array in CityPlan.PONDS:
			_water_cache.append([[p[0]], float(p[1])])
	return _water_cache


## How far a City point is from the water's edge (the top of the bank): negative over the water.
static func water_distance(p: Vector2) -> float:
	var best := INF
	for w: Array in water():
		var pts: Array = w[0]
		if pts.size() == 1:
			best = minf(best, p.distance_to(pts[0]) - float(w[1]))
			continue
		for k in pts.size() - 1:
			best = minf(best, Geometry2D.get_closest_point_to_segment(p, pts[k], pts[k + 1]).distance_to(p) - float(w[1]))
	return best


## A point inside the Hospital (x, z across and into it, door at +z) in world space.
static func hospital_point(local: Vector3) -> Vector3:
	var r := FACE_W
	var c := HOSPITAL * K
	return to_world(Vector3(c.x + local.x * cos(r) + local.z * sin(r), local.y, c.y - local.x * sin(r) + local.z * cos(r)))


## The way you face inside the Hospital looking out of its door (a world yaw).
static func hospital_out_yaw() -> float:
	return yaw() + FACE_W + PI


## The front desk, where the nurse is.
static func reception() -> Vector3:
	return hospital_point(Vector3(0, 0, 10.5))


## Where you wake up after dying, once the hospital has you on its books.
static func hospital_bed() -> Vector3:
	return hospital_point(Vector3(0, WALK_TOP + 0.1, 2.0))


## On the west road, `along` metres past the arrival point, on the right-hand side (world space).
static func gate_spot(along: float) -> Vector3:
	return to_world(Vector3(ENTRY.x + 25.0 + along, 0.5, ENTRY.z + 2.5))


## Where a debug-menu place is, in City space.
static func place(label: String) -> Vector3:
	for p: Array in PLACES:
		if p[0] == label:
			return at3(p[1])
	return Vector3.ZERO


## City space -> world space: the west road's end meets the end of Mountain Drive, lined up with it.
static func frame() -> Transform3D:
	if not _has_frame:
		var s := RoadPath.length()
		var f := RoadPath.forward(s)
		var basis := Basis(f, Vector3.UP, Vector3(-f.z, 0, f.x))
		_frame = Transform3D(basis, RoadPath.centre(s) - basis * ENTRY)
		_has_frame = true
	return _frame


## The City's turn about the up axis (add it to a yaw in City space to get the world yaw).
static func yaw() -> float:
	var x := frame().basis.x
	return atan2(-x.z, x.x)


static func to_city(world: Vector3) -> Vector3:
	return frame().affine_inverse() * world


static func to_world(local: Vector3) -> Vector3:
	return frame() * local


## Is a world point inside the City's edges (grown by margin), anywhere from far below to the sky?
static func contains(world: Vector3, margin: float = 0.0) -> bool:
	var l := to_city(world)
	return BOUNDS.grow(margin).has_point(Vector2(l.x, l.z)) and l.y > -120.0


## How far a world point is from the City's edge, along the ground (0 inside).
static func distance_to(world: Vector3) -> float:
	var l := to_city(world)
	var p := Vector2(l.x, l.z)
	var dx := maxf(maxf(BOUNDS.position.x - p.x, p.x - BOUNDS.end.x), 0.0)
	var dz := maxf(maxf(BOUNDS.position.y - p.y, p.y - BOUNDS.end.y), 0.0)
	return Vector2(dx, dz).length()


## The debug-menu places and the parked cars, put straight into the level (they outlive the City
## node). Smalltowne calls this once, before a save is applied.
static func add_fixed(level: Node3D) -> void:
	var y := yaw()
	for p: Array in PLACES:
		var m := Marker3D.new()
		m.name = "City_" + String(p[0]).replace(" ", "").replace("'", "")
		m.set_meta("label", p[0])
		m.position = to_world(at3(p[1]))
		var look: Vector2 = p[2]
		m.rotation.y = y + atan2(-look.x, -look.y)
		m.add_to_group("places")
		level.add_child(m)
	for c: Array in CARS:
		var car := Car.new()
		car.name = c[0]
		car.display_name = "Car"
		car.paint = c[3]
		car.position = to_world(at3(c[1]))
		car.rotation.y = y + float(c[2])
		level.add_child(car)
	for c: Array in KNIGHT_CARS:
		var kc := Car.new()
		kc.name = c[0]
		kc.display_name = c[4]
		kc.knight = true
		kc.keys_flag = c[5]
		kc.paint = c[3]
		kc.position = to_world(at3(c[1]))
		kc.rotation.y = y + float(c[2])
		level.add_child(kc)


# --- Building it -------------------------------------------------------------------------------------

## Builds the City. In the background it spreads the work over frames.
func build(background: bool) -> void:
	transform = frame()
	_rng.seed = 1515
	look = CityLook.new()
	look.name = "Look"
	add_child(look)
	var steps: Array[Callable] = []
	for i in CityLook.house_count():
		steps.append(CityLook.prepare.bind(i))
	steps.append_array([_ground, _edges, _dig])
	for cj in ceili(float(roundi(BOUNDS.size.y / CELL)) / CHUNK):
		for ci in ceili(float(roundi(BOUNDS.size.x / CELL)) / CHUNK):
			steps.append(_terrain_chunk.bind(ci, cj))
	steps.append_array([_terrain_body, _water_surface])
	for i in roads().size():
		steps.append(_road.bind(i))
	steps.append_array([_market_square, _wall, _west, _knights,
		_shopping, _south, _east, _north, _nightlife, _shady, _wells, _open_spaces, _paths, _fields])
	for i in range(0, CityPlan.HOUSES.size(), 12):
		steps.append(_terraces.bind(i))
	steps.append_array([_mark_streets, _gardens, _trees, _lamps, _castle, _people])
	for i in roads().size():
		steps.append(_verge.bind(i))
	for i in TOWNSFOLK + SHADY_TYPES:
		steps.append(_person.bind(i))
	for id: String in Girls.LIST:
		steps.append(_girl.bind(id))
	for id: String in Girls.CITIZENS:
		steps.append(_citizen.bind(id))
	for step: Callable in steps:
		step.call()
		if background and is_inside_tree():
			await get_tree().process_frame
		if not is_inside_tree():
			return
	await look.finish(background)
	if not is_inside_tree():
		return
	await _signs(background)
	if not is_inside_tree():
		return
	# Fewer draw calls: merge the static meshes, a few dozen groups a frame.
	var groups := MeshMerge.collect(self, MERGE_CELL)
	for i in groups.size():
		MeshMerge.merge(self, groups[i])
		if background and i % 40 == 39 and is_inside_tree():
			await get_tree().process_frame
		if not is_inside_tree():
			return
	ready_to_use = true


## Signposts at the junctions and the map boards (GDD §28), from the streets as they were built.
func _signs(background: bool) -> void:
	var m := StreetMap.new()
	m.title = "The City"
	m.frame = frame()
	for r: Array in roads():
		m.add_road(r[0], r[1], r[2], r[3])
	for r: Array in roads():  # the streets that end at the square go on across it
		for p: Vector2 in [r[1][0], r[1].back()]:
			if SQUARE.grow(2.0).has_point(p):
				m.add_road("Square", [p, Vector2.ZERO], 8.0, COBBLE)
	m.connect_roads()
	if background:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	m.buildings = _map_buildings()
	m.water = water()
	m.walls = [[wall_line(), WALL_THICK]]
	m.areas = [["Market Square", SQUARE, Color(0.93, 0.88, 0.75)], ["", SHADY, Color(0.7, 0.62, 0.5)],
		["To Smalltowne", Rect2(ENTRY.x, ENTRY.z, 0, 0), Color.WHITE]]
	var gate := Vector2(ENTRY.x, ENTRY.z)
	var town: Array = [["Market Square", Vector2.ZERO], ["Smalltowne", gate], ["Shady District", Vector2(SHADY.position.x, GATE_Z)]]
	var shady: Array = [["City gate", Vector2(SHADY.position.x, GATE_Z)]]
	for b: Array in m.buildings:
		if b[0] != "":
			(shady if SHADY.has_point(b[1]) else town).append([b[0], _door_of(b)])
	street_map = m
	var by_name := func(n: String) -> Vector2:
		for b: Array in m.buildings:
			if b[0] == n:
				return _door_of(b, 8.0)
		return Vector2.ZERO
	var inside: Vector2 = gate
	var north: Vector2 = gate
	for r: Array in roads():
		if r[0] == "West":
			for p: Vector2 in r[1]:
				if inside_wall(p, 25.0):
					inside = p
					break
		elif r[0] == "NorthEast":
			north = r[1].back()
	var loops := Traffic.city_loops()
	var ok := func(p: Vector2) -> bool:
		if not (p.length() > RING_R + 3.0 and inside_wall(p, 5.0) and _wet(p) > 2.5):
			return false
		var w := to_world(Vector3(p.x, 0.1, p.y))  # off the line the cars take, also where they cut a corner
		return loops.all(func(c: Curve3D) -> bool: return c.get_closest_point(w).distance_to(w) > 6.0)
	var say := func(p: Vector2) -> Array:
		m.places = shady if SHADY.has_point(p) else town
		return m.arrows(p, 6, "City gate" if SHADY.has_point(p) else "Market Square")
	var lanes: Array = [RAMPARTS, "Square"]  # no signs at every back lane
	for s: Array in CityPlan.STREETS:
		if s[1] == "lane":
			lanes.append(s[0])
	await _put_signs([inside] + m.junctions(34.0, lanes), [inside, Vector2(0, RING_R), by_name.call("Wizard Guild"), north], ok, say, background)
	m.places = town


func _physics_process(delta: float) -> void:
	if not ready_to_use:
		return
	for s: Node3D in _sails:
		s.rotation.z += delta * 0.35
	_stroll_timer -= delta
	if _stroll_timer > 0.0:
		return
	_stroll_timer = 0.5
	_rest_far_people()
	for s: Array in _strollers:
		if not is_instance_valid(s[0]):
			continue  # gone (killed, or Loverboy's now)
		var npc: NPC = s[0]
		if npc.state != NPC.State.IDLE or npc.controlled:
			continue
		s[4] -= 0.5
		if s[4] > 0.0:
			continue
		var route: Array = s[1]
		var i: int = s[2] + s[3]
		if i < 0 or i >= route.size():
			s[3] = -s[3]
			i = s[2] + s[3]
		s[2] = i
		s[4] = _rng.randf_range(0.5, 4.0)
		npc.stroll_to(route[i])


# --- Ground, edges and roads ----------------------------------------------------------------------

func _ground() -> void:
	# A plateau at road height: cliffs drop to the floor far below on three sides. Inside the edges
	# the top is the terrain (with the moat and canals dug into it); round it, flat grass.
	var floor_y := RoadRegion.FLOOR_Y - frame().origin.y
	var x0 := BOUNDS.position.x
	var x1 := BOUNDS.end.x + SKIRT
	var z0 := BOUNDS.position.y - SKIRT
	var z1 := BOUNDS.end.y + SKIRT
	var low := -WATER_DEPTH - 0.6
	var ground := _box(Vector3((x0 + x1) * 0.5, (floor_y + low) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, low - floor_y, z1 - z0), GRASS)
	ground.name = "Ground"
	_grassy(ground)
	var b := BOUNDS
	for skirt: Rect2 in [Rect2(x0, z0, x1 - x0, b.position.y - z0), Rect2(x0, b.end.y, x1 - x0, z1 - b.end.y),
			Rect2(b.end.x, b.position.y, x1 - b.end.x, b.size.y)]:
		_grassy(_box(Vector3(skirt.get_center().x, low * 0.5, skirt.get_center().y), Vector3(skirt.size.x, -low, skirt.size.y), GRASS))


func _grassy(body: Node) -> void:
	(body.get_child(0) as MeshInstance3D).material_override = CityLook.ground_material()


# --- The terrain: flat ground with the water dug in ----------------------------------------------

var _heights := PackedFloat32Array()
var _edge := PackedFloat32Array()  # how far each grid point is from the water's edge
var _nx := 0
var _nz := 0
const CHUNK := 48  # cells per side of one piece of terrain mesh


## The heights on the grid (CELL apart, over BOUNDS): 0, except down the banks and in the water.
func _dig() -> void:
	_nx = roundi(BOUNDS.size.x / CELL) + 1
	_nz = roundi(BOUNDS.size.y / CELL) + 1
	_heights.resize(_nx * _nz)
	_heights.fill(0.0)
	_edge.resize(_nx * _nz)
	_edge.fill(99.0)
	for w: Array in water():
		var pts: Array = w[0]
		var half: float = w[1]
		var reach := half + 3.0
		for k in maxi(pts.size() - 1, 1):
			var a: Vector2 = pts[k]
			var c: Vector2 = pts[mini(k + 1, pts.size() - 1)]
			var lo := (Vector2(minf(a.x, c.x), minf(a.y, c.y)) - Vector2(reach, reach) - BOUNDS.position) / CELL
			var hi := (Vector2(maxf(a.x, c.x), maxf(a.y, c.y)) + Vector2(reach, reach) - BOUNDS.position) / CELL
			for j in range(maxi(ceili(lo.y), 1), mini(floori(hi.y), _nz - 2) + 1):
				for i in range(maxi(ceili(lo.x), 1), mini(floori(hi.x), _nx - 2) + 1):
					var p := BOUNDS.position + Vector2(i, j) * CELL
					var d := Geometry2D.get_closest_point_to_segment(p, a, c).distance_to(p) - half
					var at := j * _nx + i
					if d < _edge[at]:
						_edge[at] = d
						_heights[at] = minf(_heights[at], -WATER_DEPTH * clampf(-d / BANK, 0.0, 1.0))


## One piece of the terrain mesh (chunk ci, cj). A piece with no water in it is one flat square.
func _terrain_chunk(ci: int, cj: int) -> void:
	var i0 := ci * CHUNK
	var j0 := cj * CHUNK
	var i1 := mini(i0 + CHUNK, _nx - 1)
	var j1 := mini(j0 + CHUNK, _nz - 1)
	if i0 >= i1 or j0 >= j1:
		return
	var flat := true
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			if _edge[j * _nx + i] < 1.6:
				flat = false
				break
		if not flat:
			break
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := (i1 - i0) if flat else 1
	var stepz := (j1 - j0) if flat else 1
	var cols := (i1 - i0) / step + 1
	var rows := (j1 - j0) / stepz + 1
	for r in rows:
		for c in cols:
			var i := i0 + c * step
			var j := j0 + r * stepz
			var h := _heights[j * _nx + i]
			var hx := _heights[j * _nx + mini(i + 1, _nx - 1)] - _heights[j * _nx + maxi(i - 1, 0)]
			var hz := _heights[mini(j + 1, _nz - 1) * _nx + i] - _heights[maxi(j - 1, 0) * _nx + i]
			st.set_normal(Vector3(-hx, 2.0 * CELL, -hz).normalized())
			st.set_color(Color(0.0 if _edge[j * _nx + i] < 1.6 else 1.0, 0, 0))
			st.add_vertex(Vector3(BOUNDS.position.x + i * CELL, h, BOUNDS.position.y + j * CELL))
	for r in rows - 1:
		for c in cols - 1:
			var v := r * cols + c
			st.add_index(v)
			st.add_index(v + 1)
			st.add_index(v + cols)
			st.add_index(v + 1)
			st.add_index(v + cols + 1)
			st.add_index(v + cols)
	var mesh := MeshInstance3D.new()
	mesh.name = "Terrain_%d_%d" % [ci, cj]
	mesh.mesh = st.commit()
	mesh.material_override = CityLook.ground_material()
	add_child(mesh)


## What you stand on: one height map over the whole grid (the rock box catches anything below).
func _terrain_body() -> void:
	var body := StaticBody3D.new()
	body.name = "Terrain"
	add_child(body)
	var shape := HeightMapShape3D.new()
	shape.map_width = _nx
	shape.map_depth = _nz
	var data := PackedFloat32Array()
	data.resize(_heights.size())
	for k in _heights.size():
		data[k] = _heights[k] / CELL  # the shape is scaled by CELL (evenly: heights too)
	shape.map_data = data
	var col := CollisionShape3D.new()
	col.shape = shape
	col.scale = Vector3.ONE * CELL
	col.position = Vector3(BOUNDS.position.x + (_nx - 1) * CELL * 0.5, 0, BOUNDS.position.y + (_nz - 1) * CELL * 0.5)
	body.add_child(col)


## The water's surface, and the Water areas that slow you down while you wade.
func _water_surface() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var area := Water.new()
	area.name = "Water"
	add_child(area)
	for w: Array in water():
		var pts: Array = w[0]
		var half: float = float(w[1]) - BANK * 0.15
		for k in pts.size():
			var p: Vector2 = pts[k]
			_disc(st, p, half if pts.size() > 1 else float(w[1]) - BANK * 0.15)
			if k + 1 < pts.size():
				var q: Vector2 = pts[k + 1]
				var d := (q - p).normalized()
				var n := Vector2(-d.y, d.x) * half
				for v: Vector2 in [p + n, q + n, q - n, p + n, q - n, p - n]:
					st.add_vertex(Vector3(v.x, WATER_Y, v.y))
				var col := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(half * 2.0 - 1.0, 1.4, p.distance_to(q))
				col.shape = box
				col.position = Vector3((p.x + q.x) * 0.5, WATER_Y - 0.75, (p.y + q.y) * 0.5)
				col.rotation.y = atan2(d.x, d.y)
				area.add_child(col)
		if pts.size() == 1:
			var col := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = float(w[1]) - 2.0
			cyl.height = 1.4
			col.shape = cyl
			col.position = Vector3(pts[0].x, WATER_Y - 0.75, pts[0].y)
			area.add_child(col)
	var mesh := MeshInstance3D.new()
	mesh.name = "WaterSurface"
	mesh.mesh = st.commit()
	mesh.material_override = CityLook.water_material()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


func _disc(st: SurfaceTool, c: Vector2, r: float) -> void:
	var n := 20 if r > 12.0 else 10
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		for v: Vector2 in [c, c + Vector2(sin(a), cos(a)) * r, c + Vector2(sin(b), cos(b)) * r]:
			st.add_vertex(Vector3(v.x, WATER_Y, v.y))


## Invisible walls at the City's edge, with a gap for the west road. Trees hide them.
func _edges() -> void:
	var body := StaticBody3D.new()
	body.name = "Edges"
	add_child(body)
	var b := BOUNDS
	var gap0 := ENTRY.z - 10.0
	var gap1 := ENTRY.z + 10.0
	for wall: Array in [
		[Vector3(b.position.x, 10, (b.position.y + gap0) * 0.5), Vector3(1, 20, gap0 - b.position.y)],
		[Vector3(b.position.x, 10, (gap1 + b.end.y) * 0.5), Vector3(1, 20, b.end.y - gap1)],
		[Vector3(b.end.x, 10, b.get_center().y), Vector3(1, 20, b.size.y)],
		[Vector3(b.get_center().x, 10, b.position.y), Vector3(b.size.x, 20, 1)],
		[Vector3(b.get_center().x, 10, b.end.y), Vector3(b.size.x, 20, 1)],
	]:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = wall[1]
		col.shape = shape
		col.position = wall[0]
		body.add_child(col)


func _road(i: int) -> void:
	var road: Array = roads()[i]
	var pts: Array = road[1]
	var w: float = road[2]
	var top := ROAD_TOP + i * 0.0015
	for k in pts.size() - 1:
		_strip(pts[k], pts[k + 1], w, top, road[3])
		_bridge(pts[k], pts[k + 1], w, top)
	for k in pts.size():
		var p: Vector2 = pts[k]
		if BOUNDS.grow(-1.0).has_point(p):
			var shape := CylinderShape3D.new()  # fills the corner where two pieces meet
			shape.radius = w * 0.5
			shape.height = 0.3
			_unseen(Vector3(p.x, top - 0.15, p.y), shape)
	look.street(pts, w, top + 0.012, road[3] == DIRT)
	if road[0] in CLOSED_EXITS:
		_barrier(pts[pts.size() - 2], pts[pts.size() - 1], w)


## A straight piece of road from a to b (City x, z), its top at `top`.
func _strip(a: Vector2, b: Vector2, width: float, top: float, color: Color) -> void:
	var d := b - a
	var mid := (a + b) * 0.5
	var at := Vector3(mid.x, top - 0.15, mid.y)
	var size := Vector3(width, 0.3, d.length())
	# You see CityLook's street; the box itself only on a bridge.
	for i in 5:
		if water_distance(a.lerp(b, i / 4.0)) < 1.0:
			_box(at, size, color, null, atan2(d.x, d.y))
			return
	var shape := BoxShape3D.new()
	shape.size = size
	_unseen(at, shape).rotation.y = atan2(d.x, d.y)


## Something to stand on that you don't see.
func _unseen(at: Vector3, shape: Shape3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	body.position = at
	add_child(body)
	return body


## Where the road a -> b crosses water, stone sides: a low wall to stop you (and cars) going over,
## running down to the water so it reads as a bridge.
func _bridge(a: Vector2, b: Vector2, width: float, top: float) -> void:
	var d := b - a
	var len := d.length()
	var dir := d / len
	var n := Vector2(-dir.y, dir.x)
	var from := -1.0
	var t := 0.0
	while t <= len + 0.5:
		var over := t <= len and water_distance(a + dir * t) < 0.0
		if over and from < 0.0:
			from = t
		elif not over and from >= 0.0:
			var mid := a + dir * ((from + t) * 0.5)
			for side: float in [-1.0, 1.0]:
				var p := mid + n * side * (width * 0.5 + 0.25)
				_box(Vector3(p.x, (top + 0.9 - 0.8) * 0.5, p.y), Vector3(0.5, top + 0.9 + 0.8, t - from + 1.5), STONE, null, atan2(d.x, d.y))
				_deco(Vector3(p.x, top + 0.95, p.y), Vector3(0.75, 0.16, t - from + 1.7), PAVEMENT, null).rotation.y = atan2(d.x, d.y)
				for e: float in [-1.0, 1.0]:  # a post at each end
					var q := p + dir * e * ((t - from) * 0.5 + 0.9)
					_deco(Vector3(q.x, 0.6, q.y), Vector3(0.9, 1.5, 0.9), STONE, null).rotation.y = atan2(d.x, d.y)
					_deco(Vector3(q.x, 1.42, q.y), Vector3(1.1, 0.18, 1.1), PAVEMENT, null).rotation.y = atan2(d.x, d.y)
			from = -1.0
		t += 1.0


## A "Road closed" barrier near the end b of the road a -> b, where it leaves the City.
func _barrier(a: Vector2, b: Vector2, width: float) -> void:
	var d := (b - a).normalized()
	var at := b - d * 4.0
	var n := Node3D.new()
	n.name = "RoadClosed%d" % get_child_count()
	n.position = Vector3(at.x, 0, at.y)
	n.rotation.y = atan2(d.x, d.y)
	add_child(n)
	for x: float in [-width * 0.5 + 0.3, 0.0, width * 0.5 - 0.3]:
		_box(Vector3(x, 0.6, 0), Vector3(0.2, 1.2, 0.2), Color(0.9, 0.9, 0.9), n)
	_box(Vector3(0, 1.0, 0), Vector3(width, 0.35, 0.15), Color(0.85, 0.2, 0.15), n)
	var l := _sign("Road closed", Vector3(0, 1.7, -0.1), n, 64)
	l.rotation.y = PI


## The market square (the Markt): cobbles, the Statue of the King in the middle (cars go round him),
## market stalls, and the market hall with its belfry on the north side.
func _market_square() -> void:
	var sq := SQUARE
	_box(Vector3(sq.get_center().x, ROAD_TOP + 0.09 - 0.15, sq.get_center().y), Vector3(sq.size.x, 0.3, sq.size.y), COBBLE).get_child(0).free()
	var middle := sq.get_center().x
	look.street([Vector2(middle, sq.position.y), Vector2(middle, sq.end.y)], sq.size.x, ROAD_TOP + 0.1, false)
	_cyl(Vector3(0, 0.2, 0), ISLAND_R, ISLAND_R + 0.3, 0.4, STONE, null, true, 24)
	# The King: a big stone figure on a plinth, crowned, sword point-down, facing south.
	var k := Node3D.new()
	k.name = "StatueOfTheKing"
	add_child(k)
	_box(Vector3(0, 1.5, 0), Vector3(6, 2.6, 6), DARK_STONE, k)
	_box(Vector3(0, 3.0, 0), Vector3(4.5, 0.4, 4.5), STONE, k)
	var gold := Color(0.85, 0.7, 0.25)
	_cyl(Vector3(0, 5.4, 0), 0.9, 1.8, 4.4, STATUE, k)  # robe
	_cyl(Vector3(0, 8.4, 0), 1.0, 1.0, 1.6, STATUE, k)  # chest
	_cyl(Vector3(0, 9.8, 0), 0.6, 0.65, 1.2, STATUE, k)  # head
	_cyl(Vector3(0, 10.6, 0), 0.75, 0.7, 0.5, gold, k, false, 10)  # crown
	_cyl(Vector3(0, 7.0, 1.3), 0.12, 0.12, 3.6, STATUE, k)  # sword
	_box(Vector3(0, 8.7, 1.3), Vector3(1.4, 0.25, 0.25), gold, k)  # hilt
	_sign("The King", Vector3(0, 1.8, 3.02), k, 90)
	for i in CityPlan.STALLS.size():
		_stall(i, CityPlan.STALLS[i][0], CityPlan.STALLS[i][1])
	# The market hall (a front for now) and the belfry rising from its back.
	var brick := BELFRY
	var hall := _building("MarketHall", Vector3(0, 0, -46), Vector2(34, 18), 9.0, brick, ROOF, FACE_S, 0.0, 0.0)
	CityLook.dress(hall, Vector2(34, 18), 9.0, 0.0, brick, ROOF, true)
	_take(Vector2(0, -46), Vector2(34, 18), FACE_S, 2.0)
	for x: float in [-12.0, -6.0, 6.0, 12.0]:  # arches along the front
		_deco(Vector3(x, 1.6, 9.03), Vector3(2.4, 3.2, 0.06), WOOD.darkened(0.25), hall)
		_deco(Vector3(x, 3.3, 9.06), Vector3(3.0, 0.3, 0.2), PAVEMENT, hall)
	var belfry := Node3D.new()
	belfry.name = "Belfry"
	belfry.position = Vector3(0, 0, -57)
	add_child(belfry)
	_take(Vector2(0, -57), Vector2(14, 14), 0.0, 2.0)
	_box(Vector3(0, 17, 0), Vector3(13, 34, 13), brick, belfry)
	for c: Vector2 in [Vector2(-6, -6), Vector2(6, -6), Vector2(-6, 6), Vector2(6, 6)]:  # corner turrets
		_cyl(Vector3(c.x, 36.0, c.y), 0.9, 0.9, 4.0, brick, belfry, false, 8)
		_cyl(Vector3(c.x, 39.0, c.y), 0.0, 1.1, 2.0, SLATE, belfry, false, 8)
	_cyl(Vector3(0, 41.0, 0), 5.0, 5.4, 14.0, brick, belfry, false, 8)  # the octagon
	_cyl(Vector3(0, 48.4, 0), 5.6, 5.6, 0.8, STONE, belfry, false, 8)
	_cyl(Vector3(0, 50.8, 0), 0.0, 4.0, 4.0, SLATE, belfry, false, 8)
	for f: float in [0.0, PI * 0.5, PI, PI * 1.5]:  # clock faces
		var face := _deco(Vector3(sin(f) * 6.53, 26.0, cos(f) * 6.53), Vector3(4.0, 4.0, 0.08), Color(0.92, 0.88, 0.75), belfry, false)
		face.rotation.y = f
		_deco(Vector3(sin(f) * 6.58, 26.6, cos(f) * 6.58), Vector3(0.25, 1.4, 0.06), Color(0.1, 0.1, 0.1), belfry, false).rotation.y = f
	for side: float in [-1.0, 1.0]:  # banners on poles at the square's south corners
		var p := Vector3(side * 34.5, 0, 30.8)
		_cyl(p + Vector3(0, 4.0, 0), 0.1, 0.1, 8.0, WOOD, null, true)
		_deco(p + Vector3(side * -0.9, 6.2, 0), Vector3(1.6, 2.6, 0.05), Color(0.6, 0.12, 0.15), null, false)
	# Lamps round the edge of the square (Phase 21 look pass: it was dark at night).
	var inset := sq.grow(-2.5)
	var corners := [inset.position, Vector2(inset.end.x, inset.position.y), inset.end, Vector2(inset.position.x, inset.end.y)]
	for c in 4:
		var a: Vector2 = corners[c]
		var b: Vector2 = corners[(c + 1) % 4]
		var count := maxi(1, roundi(a.distance_to(b) / 22.0))
		for i in count:
			var p := a.lerp(b, float(i) / count)
			while _in_a_road(p):  # not in the way of the traffic
				p = p.move_toward(b, 1.0)
			var lamp := StreetLamp.new()
			lamp.name = "SquareLamp%d_%d" % [c, i]
			lamp.style = StreetLamp.Style.TORCH
			lamp.position = Vector3(p.x, ROAD_TOP, p.y)
			add_child(lamp)


## Goods on the stalls: what they're called and the colours in the crates.
const GOODS := [["Apples", Color(0.75, 0.15, 0.1), Color(0.45, 0.65, 0.2)], ["Cheese", Color(0.9, 0.75, 0.3), Color(0.85, 0.65, 0.35)], ["Fish", Color(0.6, 0.68, 0.75), Color(0.75, 0.55, 0.5)],
	["Bread", Color(0.72, 0.5, 0.25), Color(0.6, 0.38, 0.18)], ["Cloth", Color(0.5, 0.2, 0.5), Color(0.2, 0.4, 0.65)], ["Pumpkins", Color(0.9, 0.45, 0.1), Color(0.85, 0.6, 0.2)],
	["Flowers", Color(0.9, 0.4, 0.6), Color(0.95, 0.85, 0.4)], ["Pots", Color(0.65, 0.35, 0.22), Color(0.4, 0.45, 0.55)], ["Honey", Color(0.9, 0.6, 0.12), Color(0.95, 0.8, 0.45)]]
const AWNINGS := [Color(0.8, 0.2, 0.15), Color(0.2, 0.45, 0.75), Color(0.85, 0.7, 0.2), Color(0.3, 0.6, 0.3), Color(0.55, 0.3, 0.6)]


## A market stall, its counter towards local +Z: a striped awning, crates of goods and a name.
func _stall(i: int, at: Vector2, rot_y: float) -> void:
	var s := Node3D.new()
	s.name = "Stall%d" % i
	s.position = Vector3(at.x, ROAD_TOP + 0.09, at.y)
	s.rotation.y = rot_y
	add_child(s)
	var goods: Array = GOODS[i % GOODS.size()]
	_box(Vector3(0, 0.45, 0), Vector3(4.0, 0.9, 1.4), WOOD, s)
	for x: float in [-1.9, 1.9]:
		for z: float in [-0.8, 0.9]:
			_deco(Vector3(x, 1.3, z), Vector3(0.13, 2.6, 0.13), WOOD.darkened(0.2), s)
	var cloth: Color = AWNINGS[i % AWNINGS.size()]
	for k in 5:  # the awning, in stripes
		var stripe := cloth if k % 2 == 0 else Color(0.93, 0.9, 0.82)
		_deco(Vector3(-1.84 + k * 0.92, 2.6, 0.1), Vector3(0.92, 0.1, 2.6), stripe, s, false).rotation.x = 0.25
		_deco(Vector3(-1.84 + k * 0.92, 2.13, 1.37), Vector3(0.92, 0.3, 0.05), stripe, s, false)
	for k in 3:  # crates on the counter, heaped up
		var x := -1.3 + k * 1.3
		_deco(Vector3(x, 1.0, 0.15), Vector3(1.1, 0.22, 0.9), WOOD.lightened(0.15), s)
		for n in 6:
			var p := Vector3(x - 0.34 + (n % 3) * 0.34, 1.17 + 0.05 * ((n + k) % 2), -0.05 + floorf(n / 3.0) * 0.4)
			_deco(p, Vector3(0.27, 0.22, 0.27), goods[1 + (k + i) % 2], s, false).rotation.y = n * 0.7
	_box(Vector3(2.45, 0.35, -0.3), Vector3(0.7, 0.7, 0.7), WOOD.lightened(0.1), s)  # a crate beside it
	_sign(goods[0], Vector3(0, 0.55, 0.73), s, 48)
	_taken.append(_footprint(at, Vector2(6, 3.4), rot_y, 1.0))


## Is a City point on one of the roads (other than `but`)?
static func _in_a_road(p: Vector2, but: String = "") -> bool:
	for r: Array in roads():
		if r[0] == but:
			continue
		var line: Array = r[1]
		for i in line.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1]).distance_to(p) < float(r[2]) * 0.5 + 0.6:
				return true
	return false


## The city wall round the oval, with round towers, crenellations and a gate wherever a road goes
## through it (the road crosses the moat on a bridge). Over the canals it's an arch.
func _wall() -> void:
	var line := wall_line()
	# Where roads and canals go through.
	var gates: Array = []  # [point, along (the wall's way), half width, road name]
	var arches: Array = []  # [point, half width]
	for road: Array in roads():
		var pts: Array = road[1]
		for k in pts.size() - 1:
			for m in line.size() - 1:
				var x = Geometry2D.segment_intersects_segment(pts[k], pts[k + 1], line[m], line[m + 1])
				if x != null:
					gates.append([x, (line[m + 1] - line[m]).normalized(), float(road[2]) * 0.5 + 1.5, road[0]])
	for w: Array in water():
		var pts: Array = w[0]
		if pts.size() < 2 or pts == water()[0][0]:
			continue
		for k in pts.size() - 1:
			for m in line.size() - 1:
				var x = Geometry2D.segment_intersects_segment(pts[k], pts[k + 1], line[m], line[m + 1])
				if x != null:
					arches.append([x, float(w[1]) + 0.5])
	var wall := DARK_STONE
	var crenels: Array[Transform3D] = []
	var walked := 0.0
	for m in line.size() - 1:
		var a: Vector2 = line[m]
		var b: Vector2 = line[m + 1]
		var len := a.distance_to(b)
		var dir := (b - a) / len
		# Cut the piece where gates and arches are: walk along it a metre at a time.
		var runs: Array = []  # [from, to, kind] kind 0 wall, 1 arch, 2 gap
		var t := 0.0
		while t < len:
			var p := a + dir * (t + 0.5)
			var kind := 0
			for g: Array in gates:
				if p.distance_to(g[0]) < g[2] + 0.5:
					kind = 2
			for r: Array in arches:
				if kind == 0 and p.distance_to(r[0]) < r[1]:
					kind = 1
			if runs.is_empty() or runs[-1][2] != kind:
				runs.append([t, t, kind])
			runs[-1][1] = minf(t + 1.0, len)
			t += 1.0
		for run: Array in runs:
			if run[2] == 2:
				continue
			var mid: Vector2 = a + dir * ((run[0] + run[1]) * 0.5)
			var size: float = run[1] - run[0] + 0.6
			var y0 := 3.0 if run[2] == 1 else WATER_Y - 1.2
			_box(Vector3(mid.x, (y0 + WALL_H) * 0.5, mid.y), Vector3(WALL_THICK, WALL_H - y0, size), wall, null, atan2(dir.x, dir.y))
			var c: float = run[0] + 1.0
			while c < run[1]:
				var q := a + dir * c
				var out := Vector2(dir.y, -dir.x) * (WALL_THICK * 0.5 - 0.3)
				for side: float in [-1.0, 1.0]:
					crenels.append(Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)), Vector3(q.x + out.x * side, WALL_H + 0.5, q.y + out.y * side)))
				c += 2.6
		# A round tower every 120 m or so, away from the gates.
		walked += len
		if walked > 120.0:
			var near := false
			for g: Array in gates:
				if a.distance_to(g[0]) < 25.0:
					near = true
			for r: Array in arches:
				if a.distance_to(r[0]) < 15.0:
					near = true
			if not near:
				walked = 0.0
				_cyl(Vector3(a.x, (WALL_H + 3.0) * 0.5 - 0.6, a.y), 4.5, 5.0, WALL_H + 4.2, wall, null, true, 12)
				_cyl(Vector3(a.x, WALL_H + 5.2, a.y), 0.0, 5.4, 4.0, ROOF, null, false, 12)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	box.size = Vector3(0.6, 1.0, 1.2)
	mm.mesh = box
	mm.instance_count = crenels.size()
	for i in crenels.size():
		mm.set_instance_transform(i, crenels[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Crenels"
	mmi.multimesh = mm
	mmi.material_override = _material(wall)
	add_child(mmi)
	# The gates: a square tower each side of the road and an arch over it.
	var done: Array = []
	for g: Array in gates:
		var seen := false
		for p: Vector2 in done:
			if p.distance_to(g[0]) < 6.0:
				seen = true
		if seen:
			continue
		done.append(g[0])
		var gate := Node3D.new()
		gate.name = "Gate" + String(g[3])
		gate.position = Vector3(g[0].x, 0, g[0].y)
		var along: Vector2 = g[1]
		gate.rotation.y = atan2(along.x, along.y)
		add_child(gate)
		var half: float = g[2]
		for side: float in [-1.0, 1.0]:
			_box(Vector3(0, 7.5, side * (half + 3.0)), Vector3(7, 15, 6), wall, gate)
			for c: Vector2 in [Vector2(-3, -2.5), Vector2(3, -2.5), Vector2(-3, 2.5), Vector2(3, 2.5)]:
				_deco(Vector3(c.x, 15.5, side * (half + 3.0) + c.y), Vector3(1, 1, 1), wall, gate)
		_deco(Vector3(0, 12.0, 0), Vector3(WALL_THICK + 1.0, 6.0, half * 2.0 + 0.2), wall, gate)
		_deco(Vector3(0, 8.8, 0), Vector3(WALL_THICK + 1.1, 0.6, half * 2.0 + 0.3), DARK_STONE.darkened(0.3), gate)
		if g[3] == "West":  # where you arrive: the City's banner over the gate, outside
			_deco(Vector3(-WALL_THICK * 0.5 - 0.6, 12.0, 0), Vector3(0.1, 4.5, half * 2.0 - 1.0), Color(0.6, 0.12, 0.15), gate, false)
			var l := _sign("City", Vector3(-WALL_THICK * 0.5 - 0.7, 12.0, 0), gate, 130, Color(1, 0.9, 0.6))
			l.rotation.y = -PI * 0.5


## Outside the walls: a patchwork of fields with trees along their edges, and windmills.
func _fields() -> void:
	var tints := [Color(0.78, 0.74, 0.45), Color(0.55, 0.68, 0.4), Color(0.72, 0.62, 0.55), Color(0.45, 0.6, 0.5), Color(0.62, 0.72, 0.45)]
	var x := BOUNDS.position.x + 4.0
	while x < BOUNDS.end.x - 20.0:
		var z := BOUNDS.position.y + 4.0
		while z < BOUNDS.end.y - 16.0:
			var size := Vector2(_rng.randf_range(24, 40), _rng.randf_range(16, 28))
			var r := Rect2(Vector2(x, z), size)
			var clear := true
			for c: Vector2 in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y), r.get_center()]:
				if wall_s(c, MOAT_OFF + MOAT_W * 0.5 + 4.0) < 1.0 or not BOUNDS.grow(-2.0).has_point(c):
					clear = false
			for road: Array in roads():
				var pts: Array = road[1]
				for k in pts.size() - 1:
					if clear and Geometry2D.get_closest_point_to_segment(r.get_center(), pts[k], pts[k + 1]).distance_to(r.get_center()) < size.length() * 0.5 + 6.0:
						clear = false
			if clear:
				_deco(Vector3(r.get_center().x, 0.015, r.get_center().y), Vector3(size.x - 1.5, 0.03, size.y - 1.5), tints[_rng.randi() % tints.size()], null).material_override = WorldLook.material(["dirt", "grass", "hedge"][_rng.randi() % 3], 4.0, Color(1.5, 1.5, 1.2))
				if _rng.randf() < 0.5:
					for i in int(size.x / 7.0):
						_oaks.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * 0.8), Vector3(r.position.x + 3.0 + i * 7.0, 0, r.end.y)))
			z += size.y
		x += 32.0
	# Windmills in the corners, just outside the moat.
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var dir := corner.normalized()
		var p := WALL_C
		while wall_s(p, MOAT_OFF + MOAT_W) < 1.0:
			p += dir * 2.0
		p += dir * 14.0
		if BOUNDS.grow(-8.0).has_point(p):
			_windmill(p, atan2(-dir.x, -dir.y))


var _sails: Array[Node3D] = []


## A post mill: a wooden body on a stone base, four sails that turn.
func _windmill(at: Vector2, rot_y: float) -> void:
	var m := Node3D.new()
	m.name = "Windmill%d" % _sails.size()
	m.position = Vector3(at.x, 0, at.y)
	m.rotation.y = rot_y
	add_child(m)
	_cyl(Vector3(0, 1.5, 0), 3.0, 3.6, 3.0, STONE, m, true, 10)
	_box(Vector3(0, 6.5, 0), Vector3(5, 7, 5), WOOD.lightened(0.1), m)
	var roof := _deco(Vector3(0, 10.6, 0), Vector3(5.6, 1.4, 5.6), ROOF, m)
	roof.rotation.x = 0.0
	var hub := Node3D.new()
	hub.position = Vector3(0, 8.0, 2.8)
	hub.add_to_group("no_merge")  # the sails turn
	m.add_child(hub)
	for i in 4:
		var arm := Node3D.new()
		arm.rotation.z = i * PI * 0.5
		hub.add_child(arm)
		_deco(Vector3(0, 4.5, 0), Vector3(0.3, 9.0, 0.2), WOOD.darkened(0.2), arm)
		_deco(Vector3(0.9, 5.2, 0.05), Vector3(1.6, 7.0, 0.05), Color(0.9, 0.88, 0.8), arm, false)
	_sails.append(hub)
	_take(at, Vector2(8, 8), 0.0, 3.0)

# --- Buildings -----------------------------------------------------------------------------------------

## A building with its name on the front. Walk-ins get a doorway and a light; the rest are fronts
## (a shut door you can't open). Timber posts on the corners give the medieval look.
func _shop(node_name: String, label: String, center: Vector2, size: Vector2, height: float, wall: Color,
		roof: Color, rot_y: float, walk_in: bool, sign_color: Color = Color(1, 0.95, 0.8)) -> Node3D:
	center *= K
	var b := _building(node_name, Vector3(center.x, 0, center.y), size, height, wall, roof, rot_y, 0.0, 2.4 if walk_in else 0.0)
	_take(center, size, rot_y, 6.0)
	# Keep the ground in front of it clear (a forecourt, so its door faces the street).
	var ahead := Vector2(sin(rot_y), cos(rot_y))
	_doors.append([center + ahead * (size.y * 0.5), ahead])
	_take(center + ahead * (size.y * 0.5 + 12.0), Vector2(size.x, 24.0), rot_y, 2.0)
	var front := size.y * 0.5
	if label != "":
		b.set_meta("map_name", label)
		var font := 110 if size.x > 12.0 else 80
		_sign(label, Vector3(0, minf(height - 0.6, 3.6), front + 0.3), b, font, sign_color)
		CityLook.sign_board(b, Vector3(0, minf(height - 0.6, 3.6), front + 0.2), label.length(), font)
	CityLook.dress(b, size, height, 2.4 if walk_in else 0.0, wall, roof, node_name == "Workshop")
	if wall == PLASTER or wall == PLASTER.darkened(0.15):
		for x: float in [-size.x * 0.5 + 0.2, size.x * 0.5 - 0.2]:
			_deco(Vector3(x, height * 0.5, front + 0.06), Vector3(0.4, height, 0.12), BEAM, b)
		_deco(Vector3(0, height * 0.55, front + 0.06), Vector3(size.x, 0.3, 0.12), BEAM, b)
	# A paved patch in front of the door.
	_box(Vector3(0, WALK_TOP - 0.15 - 0.02, front + 1.4), Vector3(minf(size.x, 8.0), 0.3, 2.8), PAVEMENT, b)
	return b


## A house: a closed front with a pitched roof (two slanted slabs).
func _house(center: Vector2, size: Vector2, height: float, wall: Color, rot_y: float) -> Node3D:
	center *= K
	_doors.append([center + Vector2(sin(rot_y), cos(rot_y)) * (size.y * 0.5), Vector2(sin(rot_y), cos(rot_y))])
	var b := _building("House%d" % get_child_count(), Vector3(center.x, 0, center.y), size, height, wall, ROOF, rot_y, 0.0, 0.0)
	_take(center, size, rot_y, 3.0)
	CityLook.dress(b, size, height, 0.0, wall, ROOF)
	return b


## A table with four stools (inside a building).
func _table(at: Vector3, parent: Node3D, color: Color = WOOD) -> void:
	_box(at + Vector3(0, 0.375, 0), Vector3(1.2, 0.75, 1.2), color, parent)
	for o: Vector3 in [Vector3(1.05, 0, 0), Vector3(-1.05, 0, 0), Vector3(0, 0, 1.05), Vector3(0, 0, -1.05)]:
		_box(at + o + Vector3(0, 0.22, 0), Vector3(0.45, 0.45, 0.45), color.darkened(0.2), parent)


## A bed you can't sleep in (yet): just the shape.
func _cot(at: Vector3, parent: Node3D, sheet: Color = Color(0.9, 0.9, 0.92)) -> void:
	_box(at + Vector3(0, 0.25, 0), Vector3(1.1, 0.5, 2.1), WOOD, parent)
	_deco(at + Vector3(0, 0.55, 0.1), Vector3(1.0, 0.12, 1.8), sheet, parent, false)
	_deco(at + Vector3(0, 0.65, -0.8), Vector3(0.8, 0.15, 0.35), Color(1, 1, 1), parent, false)


## A door that's shut while the venue is closed (see VenueDoor).
func _venue_door(b: Node3D, venue: String, size: Vector2) -> void:
	var door := VenueDoor.new()
	door.name = "Door"
	door.venue = venue
	door.building = b
	door.building_size = size
	door.position = Vector3(0, WALK_TOP + 1.3, size.y * 0.5 - 0.15)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.4, 2.6, 0.12)
	mesh.mesh = box
	mesh.material_override = _material(WOOD.darkened(0.2))
	door.add_child(mesh)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	col.shape = shape
	door.add_child(col)
	b.add_child(door)


## A flat paved or tarmac area (x0..x1, z0..z1), just above the roads.
func _lot(x0: float, x1: float, z0: float, z1: float, color: Color = COBBLE, lines: bool = true) -> void:
	x0 *= K
	x1 *= K
	z0 *= K
	z1 *= K
	_lots.append(Rect2(x0, z0, x1 - x0, z1 - z0))
	_taken.append(Rect2(x0 - 1.0, z0 - 1.0, x1 - x0 + 2.0, z1 - z0 + 2.0))
	var top := ROAD_TOP + 0.09
	_box(Vector3((x0 + x1) * 0.5, top - 0.15, (z0 + z1) * 0.5), Vector3(x1 - x0, 0.3, z1 - z0), color).get_child(0).free()
	look.street([Vector2((x0 + x1) * 0.5, z0), Vector2((x0 + x1) * 0.5, z1)], x1 - x0, top, false)
	if lines and color == ASPHALT:
		var x := x0 + 4.0
		while x < x1 - 2.0:
			for z: float in [z0 + 3.0, z1 - 3.0]:
				_deco(Vector3(x, top + 0.006, z), Vector3(0.12, 0.01, 5.0), LINE, null, false)
			x += 3.0


## MagicBurger (BurgerBar, GDD §30.4), facing east: its terrace up to the parking lot, and the
## drive-through lane round the back. `at` is its middle, after K.
func _magicburger(at: Vector2) -> void:
	var b := BurgerBar.build(self, Vector3(at.x, 0, at.y), FACE_E)
	b.name = "Burgers"
	_fade_lights(b)
	_taken.append(Rect2(at.x - 14.0, at.y - 16.0, 34.0, 32.0))
	var counter := _counter("res://data/shops/magicburger.tres", Vector3(0, WALK_TOP, -2.5), BurgerBar.RED, b, 0.0, false)
	(counter.get_child(1) as MeshInstance3D).material_override = BurgerBar.paint(BurgerBar.RED)
	_box(Vector3(0, WALK_TOP - 0.15, 11.2), Vector3(16.8, 0.3, 12.6), PAVEMENT, b)
	for x: float in [-5.4, 5.4]:  # the middle stays free: people meet there
		for z: float in [8.2, 13.0]:
			BurgerBar.terrace_table(b, Vector3(x, WALK_TOP, z))
	# The lane: in on the north side, round the back, past the hatch (driver's side), out to the lot.
	var lane: Array = []
	for p: Vector2 in [Vector2(10.25, 21.4), Vector2(10.25, -8.0), Vector2(9.0, -9.25), Vector2(-9.0, -9.25), Vector2(-10.25, -8.0), Vector2(-10.25, 21.4)]:
		lane.append(at + Vector2(p.y, -p.x))
	look.street(lane, 5.0, ROAD_TOP + 0.1, false)
	for arrow: Array in [[10.25, 12.0, PI], [10.25, -3.0, PI], [4.0, -9.25, -PI * 0.5], [-4.0, -9.25, -PI * 0.5], [-10.25, -5.0, 0.0], [-10.25, 12.0, 0.0]]:
		_lane_arrow(b, Vector3(arrow[0], ROAD_TOP + 0.115, arrow[1]), arrow[2])
	BurgerBar.letters(b, "Drive-through", Vector3(-7.04, 2.98, 0), 96, BurgerBar.YELLOW, -PI * 0.5)
	BurgerBar.lane_menu(b, Vector3(13.2, 0, -1), -PI * 0.5 + 0.35)
	var window := Marker3D.new()
	window.name = "DriveThroughWindow"
	window.position = Vector3(-10.25, 1.2, 0)
	window.add_to_group("drive_through")
	window.set_meta("shop", load("res://data/shops/magicburger.tres"))
	b.add_child(window)


## A MysticalEast (NightShop, GDD §30.4) with the blue drink machine. `at` is its middle, after K.
func _mysticaleast(node_name: String, at: Vector2, rot_y: float) -> void:
	var b := NightShop.build(self, Vector3(at.x, 0, at.y), rot_y, "blue")
	b.name = node_name
	_fade_lights(b)
	_take(at, NightShop.SIZE, rot_y, 6.0)
	var ahead := Vector2(sin(rot_y), cos(rot_y))
	_take(at + ahead * 12.0, Vector2(18, 16), rot_y, 1.0)
	var counter := _counter("res://data/shops/mysticaleast.tres", Vector3(0, WALK_TOP, -2.3), NightShop.PURPLE, b, 0.0, false)
	(counter.get_child(1) as MeshInstance3D).material_override = NightShop.clean(NightShop.PURPLE)
	_box(Vector3(0, WALK_TOP - 0.15, 6.5), Vector3(10, 0.3, 5.0), PAVEMENT, b)


## Parking spaces, 3 m wide and 5 m deep, side by side along the rect: along x, or along z. With
## `ground` they get their own paving (when they aren't on a parking lot).
func _bays(r: Rect2, along_x: bool, ground: bool) -> void:
	var c := r.get_center()
	var top := ROAD_TOP + 0.1
	if ground:
		_lots.append(r)
		_taken.append(r.grow(2.0))
		if along_x:
			look.street([Vector2(c.x, r.position.y), Vector2(c.x, r.end.y)], r.size.x, top - 0.005, false)
		else:
			look.street([Vector2(r.position.x, c.y), Vector2(r.end.x, c.y)], r.size.y, top - 0.005, false)
	for i in int((r.size.x if along_x else r.size.y) / 3.0) + 1:
		if along_x:
			_deco(Vector3(r.position.x + i * 3.0, top + 0.012, c.y), Vector3(0.14, 0.01, r.size.y), LINE, null, false)
		else:
			_deco(Vector3(c.x, top + 0.012, r.position.y + i * 3.0), Vector3(r.size.x, 0.01, 0.14), LINE, null, false)


func _lane_arrow(parent: Node3D, at: Vector3, rot_y: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = rot_y
	parent.add_child(n)
	_deco(Vector3(0, 0, -0.4), Vector3(0.25, 0.01, 1.4), LINE, n, false)
	for side: float in [-1.0, 1.0]:
		_deco(Vector3(side * 0.22, 0, 0.35), Vector3(0.18, 0.01, 0.8), LINE, n, false).rotation.y = side * deg_to_rad(40)


## The special shops have many small lamps: they go out when you're far away.
func _fade_lights(b: Node3D) -> void:
	for l: Light3D in b.find_children("*", "Light3D", true, false):
		l.distance_fade_enabled = true
		l.distance_fade_begin = 45.0
		l.distance_fade_length = 15.0


## A gas station: forecourt, canopy, two working pumps and a shop. Local +Z faces the road.
func _gas_station(center: Vector2, rot_y: float) -> void:
	center *= K
	var gas := Node3D.new()
	gas.name = "GasStation%d" % get_child_count()
	gas.position = Vector3(center.x, 0, center.y)
	gas.rotation.y = rot_y
	add_child(gas)
	_taken.append(Rect2(center - Vector2(22, 26), Vector2(44, 52)))
	_lots.append(Rect2(center - Vector2(15, 13), Vector2(30, 26)))
	_box(Vector3(0, ROAD_TOP + 0.08 - 0.15, 0), Vector3(30, 0.3, 26), ASPHALT, gas)
	for p: Vector3 in [Vector3(-6.5, 0, -6), Vector3(6.5, 0, -6), Vector3(-6.5, 0, 6), Vector3(6.5, 0, 6)]:
		_box(p + Vector3(0, 2.3, 0), Vector3(0.4, 4.6, 0.4), Color(0.85, 0.85, 0.85), gas)
	_box(Vector3(0, 4.75, 0), Vector3(15, 0.3, 13), Color(0.85, 0.25, 0.2), gas)
	_sign("Gas", Vector3(0, 4.75, 6.55), gas, 120)
	for x: float in [-2.5, 2.5]:
		_pump(Vector3(x, 0, 0), gas)
	var shop := _building("GasShop", Vector3.ZERO, Vector2(10, 7), 3.5, Color(0.85, 0.85, 0.8), Color(0.85, 0.25, 0.2), 0.0, 0.0, 1.8)
	remove_child(shop)
	gas.add_child(shop)
	shop.position = Vector3(0, 0, -16)
	CityLook.dress(shop, Vector2(10, 7), 3.5, 1.8, Color(0.85, 0.85, 0.8), ROOF)
	_sign("Shop", Vector3(0, 3.3, 3.8), shop, 80)
	CityLook.sign_board(shop, Vector3(0, 3.3, 3.7), 4, 80)
	_counter("res://data/shops/gas_station.tres", Vector3(0, WALK_TOP, -1.8), Color(0.85, 0.25, 0.2), shop)


# --- The districts ---------------------------------------------------------------------------------

## West: the Inn, the OK neighbourhoods, the Workshop and the gas station on the road in.
func _west() -> void:
	_gas_station(Vector2(-232, 74), FACE_S)
	# The Inn, on the corner of the market square (walk in: the bar, and a room to rent).
	var size := Vector2(22, 16)
	var inn := _shop("Inn", "Inn", Vector2(-46, 25), size, 7.0, PLASTER, ROOF, FACE_E, true)
	_counter("res://data/shops/inn_bar.tres", Vector3(-5, WALK_TOP, -5.5), WOOD, inn, 0.0, false)
	for t: Vector3 in [Vector3(3, 0, 2), Vector3(7, 0, -3), Vector3(-4, 0, 3)]:
		_table(t + Vector3(0, WALK_TOP, 0), inn)
	_box(Vector3(5.5, WALK_TOP + 1.5, -4.0), Vector3(0.2, 3.0, 8.0), PLASTER.darkened(0.1), inn)  # the room's wall
	var bed := _bed(Vector3(8.5, WALK_TOP, -5.5), inn)
	bed.name = "InnBed"
	# The Workshop (the Car Workshop), at the top of its lane.
	var ws := _shop("Workshop", "Workshop", Vector2(-176, 1), Vector2(28, 16), 6.0, Color(0.55, 0.55, 0.58), SLATE, FACE_S, false)
	_deco(Vector3(-6, 2.0, 8.05), Vector3(8, 4, 0.1), Color(0.4, 0.42, 0.45), ws)  # the big garage door
	# A repair bay out front (Phase 24): park by it and pay.
	var bay := RepairBay.new()
	bay.name = "RepairBay"
	bay.venue = "workshop"
	bay.position = Vector3(3.0, 0.0, 9.5)
	_solid_box(bay, Vector3(1.6, 1.1, 0.7), Color(0.85, 0.7, 0.2))
	ws.add_child(bay)
	_sign("Repairs", Vector3(3.0, 2.0, 9.5), ws, 60)
	var bench := WorkshopBench.new()
	bench.name = "WorkshopBench"
	bench.venue = "workshop"
	bench.position = Vector3(6.0, 0.0, 9.5)
	_solid_box(bench, Vector3(1.6, 1.1, 0.7), Color(0.3, 0.5, 0.75))
	ws.add_child(bench)
	_sign("Workshop", Vector3(6.0, 2.0, 9.5), ws, 60)
	_lot(-189, -163, 11, 23)


## North-west: Knight Hall (walk in), the sparring field and the Park with its two ponds.
func _knights() -> void:
	var size := Vector2(36, 50)
	var hq := _shop("KnightHall", "Knight Hall", Vector2(-131, -62), size, 10.0, DARK_STONE, SLATE, FACE_E, true, Color(0.9, 0.85, 0.75))
	# Shut from beat 10 on ("temporarily closed"), with a sign on the door; open again for Knights (Phase 23).
	_venue_door(hq, "knight_hall", size)
	var closed := Label3D.new()
	closed.text = "CLOSED"
	closed.font_size = 120
	closed.outline_size = 16
	closed.modulate = Color(0.95, 0.9, 0.8)
	closed.position = Vector3(0, 0.3, 0.08)
	for c in hq.get_node("Door").get_children():
		if c is MeshInstance3D:
			c.add_child(closed)
	for x: float in [-size.x * 0.5, size.x * 0.5]:  # towers on the front corners
		_cyl(Vector3(x, 7.0, size.y * 0.5), 2.6, 2.8, 14.0, DARK_STONE, hq, true, 10)
		_cyl(Vector3(x, 15.2, size.y * 0.5), 0.0, 3.2, 2.4, SLATE, hq, false, 10)
	for z: float in [-12.0, 0.0, 12.0]:  # banners inside
		_deco(Vector3(-size.x * 0.5 + 0.4, 6.0, z), Vector3(0.05, 4.0, 2.0), Color(0.6, 0.12, 0.15), hq, false)
	_knight_bar(hq, size)
	_knight_courtyard(hq, size, 10.0)
	for x: float in [-10.0, 10.0]:
		_box(Vector3(x, WALK_TOP + 0.45, 14), Vector3(6, 0.9, 1.0), WOOD, hq)  # benches
	# Bob's desk at the back (Phase 25), piled with paperwork.
	_box(Vector3(12, WALK_TOP + 0.4, -22.6), Vector3(3.0, 0.8, 1.2), WOOD.darkened(0.2), hq)
	for i in 4:
		_box(Vector3(11.0 + i * 0.6, WALK_TOP + 0.85 + i * 0.05, -22.6), Vector3(0.4, 0.1 + i * 0.1, 0.5), Color(0.92, 0.9, 0.82), hq)
	_lot(-104, -93, -82, -42)  # the square in front of it
	# The sparring field: a fenced dirt square, open to the street at the north end.
	var c := Vector2(-187, -61)
	_deco(Vector3(c.x, 0.01, c.y), Vector3(28, 0.02, 50), DIRT, null, false).material_override = WorldLook.material("dirt", 3.8, Color(0.5, 0.56, 0.56), true)
	for edge: Array in [[Vector3(-9, 0, -25), 10.0, 0.0], [Vector3(9, 0, -25), 10.0, 0.0], [Vector3(0, 0, 25), 28.0, 0.0], [Vector3(-14, 0, 0), 50.0, PI * 0.5], [Vector3(14, 0, -15), 20.0, PI * 0.5], [Vector3(14, 0, 14), 22.0, PI * 0.5]]:
		for y: float in [0.5, 0.95]:
			_box(Vector3(c.x, y, c.y) + edge[0], Vector3(edge[1], 0.12, 0.12), WOOD, null, edge[2])
		for i in int(float(edge[1]) / 4.0) + 1:  # posts
			var p: Vector3 = edge[0] + Vector3(-float(edge[1]) * 0.5 + i * 4.0, 0, 0).rotated(Vector3.UP, edge[2])
			_deco(Vector3(c.x, 0.6, c.y) + p, Vector3(0.18, 1.2, 0.18), WOOD.darkened(0.15), null)
	# The jousting lane (Phase 24): three dummies down the middle, north to south, for Knight cars.
	for i in 3:
		var jd := JoustDummy.new()
		jd.name = "JoustDummy%d" % i
		jd.position = Vector3(c.x, 0, c.y + 16.0 - i * 10.0)
		jd.rotation.y = PI * 0.5
		add_child(jd)
	# The Park: grass, oaks and benches round its two ponds, with a path from end to end.
	for r: Array in CityPlan.OPEN:
		if r[0] != "park":
			continue
		var g: Rect2 = r[1]
		for i in int(g.get_area() / 75.0):
			var p := Vector2(_rng.randf_range(g.position.x, g.end.x), _rng.randf_range(g.position.y, g.end.y))
			if water_distance(p) > 4.0 and inside_wall(p, 16.0) and not _in_a_road(p) and not Rect2(-250, 50, 36, 45).has_point(p) and absf(p.x - _park_way(p.y).x) > 3.0 \
					and _oaks.all(func(t: Transform3D) -> bool: return Vector2(t.origin.x, t.origin.z).distance_to(p) > 6.0):
				_oaks.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.9, 1.4)), Vector3(p.x, 0, p.y)))
	var z := -66.0
	while z < 44.0:
		look.path(_park_way(z), _park_way(z + 3.6), 2.4)
		z += 3.5
	look.path(Vector2(-212.5, 34), Vector2(-203, 34), 2.4)
	look.path(Vector2(-215.5, 0.5), Vector2(-203, 2.5), 2.4)
	for b: Vector2 in [Vector2(-60, 1), Vector2(-14, 1), Vector2(8, -1), Vector2(22, 1), Vector2(40, -1)]:  # benches along it
		var at := _park_way(b.x) + Vector2(2.2 * b.y, 0)
		if water_distance(at) > 1.0:
			_box(Vector3(at.x, 0.45, at.y), Vector3(0.5, 0.1, 1.8), WOOD)
			for e: float in [-0.7, 0.7]:
				_deco(Vector3(at.x, 0.2, at.y + e), Vector3(0.4, 0.4, 0.12), STONE, null)


## The Park's winding path.
static func _park_way(z: float) -> Vector2:
	return Vector2(-218.0 + sin(z / 14.0) * 6.0, z)


## The Knight Hall's bar (Tessa's spot): a counter along the north wall with stools (building space).
func _knight_bar(hq: Node3D, size: Vector2) -> void:
	var x := -size.x * 0.5 + 3.0
	_counter("res://data/shops/knight_bar.tres", Vector3(x, WALK_TOP, 4.0), WOOD.darkened(0.15), hq, PI * 0.5, false)
	_box(Vector3(x, WALK_TOP + 0.55, -2.0), Vector3(0.8, 1.1, 9.6), WOOD.darkened(0.15), hq)  # the rest of the bar
	_deco(Vector3(-size.x * 0.5 + 0.6, WALK_TOP + 1.8, 0.0), Vector3(0.5, 0.12, 12.0), WOOD, hq, false)  # a shelf of bottles
	for z: float in [-5.0, -2.5, 0.0, 2.5, 5.0]:
		_box(Vector3(x + 1.4, WALK_TOP + 0.35, z), Vector3(0.5, 0.7, 0.5), WOOD.darkened(0.3), hq)  # stools
	_sign("Bar", Vector3(-size.x * 0.5 + 0.35, WALK_TOP + 3.2, 0.0), hq, 70, Color(0.95, 0.8, 0.5), PI * 0.5)


## The walled courtyard behind the Knight Hall (Pym, EnergyKnight's lessons, the dummies), through a
## doorway in the back wall. Building space: it lies past the back wall, at -z.
const COURTYARD_SIZE := Vector2(30, 13)

func _knight_courtyard(hq: Node3D, size: Vector2, height: float) -> void:
	var back := -size.y * 0.5
	# A doorway in the back wall: rebuild that wall in two pieces and a lintel.
	for c in hq.get_children():
		if c is StaticBody3D and absf(c.position.z - (back + 0.15)) < 0.05 and absf(c.position.x) < 0.05:
			c.free()
			break
	var w := size.x
	var gap := 2.4
	var side := (w - gap) * 0.5
	var wy := WALK_TOP + height * 0.5
	for s: float in [-1.0, 1.0]:
		_box(Vector3(s * (gap * 0.5 + side * 0.5), wy, back + 0.15), Vector3(side, height, 0.3), DARK_STONE, hq)
	_box(Vector3(0, WALK_TOP + 2.6 + (height - 2.6) * 0.5, back + 0.15), Vector3(gap, height - 2.6, 0.3), DARK_STONE, hq)
	# The yard: dirt, and a stone wall round it.
	var cw := COURTYARD_SIZE.x
	var cd := COURTYARD_SIZE.y
	var mid := back - cd * 0.5
	_box(Vector3(0, WALK_TOP - 0.2, mid), Vector3(cw, 0.4, cd), DIRT, hq)
	var wall_h := 3.5
	_box(Vector3(0, WALK_TOP + wall_h * 0.5, back - cd), Vector3(cw, wall_h, 0.4), DARK_STONE, hq)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(s * cw * 0.5, WALK_TOP + wall_h * 0.5, mid), Vector3(0.4, wall_h, cd), DARK_STONE, hq)
	var c2 := Vector2(hq.position.x, hq.position.z) - Vector2(sin(hq.rotation.y), cos(hq.rotation.y)) * (size.y * 0.5 + cd * 0.5)
	_take(c2, COURTYARD_SIZE, hq.rotation.y, 2.0)
	var dummies := 0
	for x: float in [-9.0, 0.0, 9.0]:
		var dummy: StaticBody3D = load("res://scripts/world/training_dummy.gd").new()
		dummy.name = "TrainingDummy%d" % dummies
		dummy.position = Vector3(x, WALK_TOP, back - cd + 2.0)
		hq.add_child(dummy)
		dummies += 1
	for x: float in [-11.0, 11.0]:
		_box(Vector3(x, WALK_TOP + 0.45, back - 1.6), Vector3(4, 0.9, 1.0), WOOD, hq)  # benches by the wall

## South-west: the shopping block round its big parking lot.
func _shopping() -> void:
	_lot(-100, -56, 96, 148)
	# The Arms Shop, with its gun range inside (walk in).
	var size := Vector2(40, 16)
	var arms := _shop("ArmsShop", "Arms Shop", Vector2(-78, 81), size, 6.0, DARK_STONE, SLATE, FACE_S, true)
	_box(Vector3(0, WALK_TOP + 0.55, 3.5), Vector3(8, 1.1, 0.8), WOOD.darkened(0.2), arms)  # counter
	_box(Vector3(0, WALK_TOP + 1.5, -1.35), Vector3(14, 3.0, 0.1), Color(0.35, 0.32, 0.3), arms)  # gun rack, behind the counter
	# The range: lanes along the back, from the left end, targets at the right end.
	_box(Vector3(0, WALK_TOP + 1.6, -1.5), Vector3(30, 3.2, 0.2), DARK_STONE.lightened(0.1), arms)
	for z: float in [-3.5, -6.0]:
		_box(Vector3(-15, WALK_TOP + 0.55, z), Vector3(1.2, 1.1, 1.8), WOOD, arms)  # shooting booths
	# Targets you can shoot (RangeTarget): three lanes, at three distances.
	var n := 0
	for lane: Vector2 in [Vector2(18.5, -2.8), Vector2(10.0, -4.75), Vector2(18.5, -6.7), Vector2(4.0, -2.8), Vector2(14.0, -6.7)]:
		var target := RangeTarget.new()
		target.name = "RangeTarget%d" % n
		target.position = Vector3(lane.x, WALK_TOP + 0.8, lane.y)
		arms.add_child(target)
		n += 1
	_sign("Range", Vector3(-12, 3.6, -1.38), arms, 60)
	# The Clothes Shop (a front for now).
	_shop("ClothesShop", "Clothes", Vector2(-38, 106), Vector2(26, 20), 5.0, PLASTER, ROOF, FACE_W, false)
	# Burgers: a MagicBurger (walk in).
	_magicburger(Vector2(-121, 110))
	# The night shop: a MysticalEast (walk in), with its parking spaces on the edge of the lot.
	_mysticaleast("NightShop", Vector2(-113, 141), FACE_E)
	# The Armour Shop (a front for now).
	_shop("ArmourShop", "Armour", Vector2(-80, 162), Vector2(26, 12), 5.0, DARK_STONE, SLATE, FACE_N, false)


## South: the Hospital (walk in), Camelot Cuts, the Job Center, the Potion Seller and Wizard Guild.
func _south() -> void:
	var size := Vector2(28, 36)
	var h := _shop("Hospital", "Hospital", HOSPITAL, size, 8.0, Color(0.9, 0.9, 0.92), Color(0.6, 0.62, 0.66), FACE_W, true, Color(0.9, 0.25, 0.25))
	_box(Vector3(0, WALK_TOP + 0.55, 9.0), Vector3(6, 1.1, 1.2), Color(0.85, 0.85, 0.9), h)  # reception
	var nurse := People.nurse()
	add_child(nurse)
	nurse.add_to_group("nurse")
	nurse.place_at(h.to_global(Vector3(0, WALK_TOP, 7.6)), h.global_rotation.y + PI)
	for z: float in [-4.0, -10.0]:
		for x: float in [-11.0, -6.0, 6.0, 11.0]:
			_cot(Vector3(x, WALK_TOP, z), h)
	# The maternity ward at the back (Phase 27): a partition with a doorway, and four cribs.
	for run: Vector2 in [Vector2(-14, -1.3), Vector2(1.3, 14)]:
		_box(Vector3((run.x + run.y) * 0.5, WALK_TOP + 1.75, -12.5), Vector3(run.y - run.x, 3.5, 0.25), Color(0.85, 0.88, 0.92), h)
	_sign("Maternity", Vector3(0, WALK_TOP + 3.0, -12.3), h, 60, Color(0.4, 0.5, 0.7))
	for x: float in [-8.0, -4.0, 4.0, 8.0]:
		_box(Vector3(x, WALK_TOP + 0.45, -16.0), Vector3(1.0, 0.9, 0.7), Color(0.95, 0.92, 0.85), h)
	_deco(Vector3(0, 6.6, size.y * 0.5 + 0.05), Vector3(1.0, 3.0, 0.1), Color(0.9, 0.2, 0.2), h, false)  # the red cross
	_deco(Vector3(0, 6.6, size.y * 0.5 + 0.05), Vector3(3.0, 1.0, 0.1), Color(0.9, 0.2, 0.2), h, false)
	for r: Array in CityPlan.OPEN:  # the small squares (the Knight Hall's is there already)
		var g: Rect2 = r[1]
		if r[0] == "plaza" and g.position.y > -40.0:
			_lot(g.position.x, g.end.x, g.position.y, g.end.y)
	_shop("CamelotCuts", "Camelot Cuts", Vector2(70, 84), Vector2(18, 14), 4.5, PLASTER, ROOF, FACE_W, false)
	_shop("CityJobCenter", "Job Center", Vector2(80, 112), Vector2(22, 14), 4.5, Color(0.6, 0.65, 0.7), Color(0.3, 0.35, 0.4), FACE_S, false)
	var potions := _shop("PotionSeller", "Potions", Vector2(30, 144), Vector2(20, 16), 5.0, Color(0.45, 0.6, 0.5), ROOF, FACE_N, false, Color(0.6, 1.0, 0.7))
	_counter("res://data/shops/potion_seller.tres", Vector3(4.0, WALK_TOP, 9.2), Color(0.35, 0.5, 0.4), potions)  # a stall by the door (Phase 24)
	# Wizard Guild (walk in): the hall downstairs, the Sanctum upstairs, and a tall tower out the back.
	var wsize := Vector2(30, 30)
	var robe := Color(0.35, 0.3, 0.55)
	var w := _shop("WizardGuild", "Wizard Guild", Vector2(85, 159), wsize, 9.0, robe, Color(0.2, 0.18, 0.4), FACE_N, true, Color(0.75, 0.65, 1.0))
	_cyl(Vector3(-10, 14.0, -19), 5.0, 5.5, 28.0, robe, w, true, 14)
	_cyl(Vector3(-10, 31.0, -19), 0.0, 6.0, 6.0, Color(0.2, 0.18, 0.4), w, false, 14)
	_take(Vector2(85, 159) + Vector2(10, 19), Vector2(12, 12), 0.0, 2.0)
	for x: float in [-10.0, 10.0]:  # bookshelves
		_box(Vector3(x, WALK_TOP + 1.5, -13.5), Vector3(7, 3.0, 1.0), WOOD.darkened(0.2), w)
	_cyl(Vector3(0, WALK_TOP + 0.6, -6), 0.6, 0.8, 1.2, STONE, w, true)  # the pedestal and its orb
	_cyl(Vector3(0, WALK_TOP + 1.6, -6), 0.5, 0.5, 0.8, Color(0.5, 0.75, 1.0), w)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, WALK_TOP + 2.0, -6)
	glow.light_color = Color(0.5, 0.7, 1.0)
	glow.omni_range = 8.0
	w.add_child(glow)
	_sanctum(w)


## Wizard Guild's upper floor, the Sanctum (building space, door at +z): stairs up the east side to a
## lounge, the spell range (west, at the back) and the Orb Room (east, at the back).
const SANCTUM_FLOOR := WALK_TOP + 4.5


func _sanctum(w: Node3D) -> void:
	var up := SANCTUM_FLOOR
	var plank := WOOD.darkened(0.1)
	# The floor, with the stairwell (x 10..15, z 1..15) left open.
	_box(Vector3(-2.5, up - 0.15, 0), Vector3(25, 0.3, 30), plank, w)
	_box(Vector3(12.5, up - 0.15, -7), Vector3(5, 0.3, 16), plank, w)
	_box(Vector3(9.9, up + 0.5, 8), Vector3(0.15, 1.0, 14), WOOD.darkened(0.3), w)  # the rail
	# The stairs: 15 steps of 0.3 m, up towards the back.
	for k in 15:
		var top := WALK_TOP + (k + 1) * 0.3
		var z1 := 13.0 - k * 0.767
		_box(Vector3(12.5, (WALK_TOP + top) * 0.5, z1 - 0.3835), Vector3(4, top - WALK_TOP, 0.767), plank, w)
	# Walls: across at z -3 (doorways to the range and the Orb Room), and between those two rooms.
	var wall := Color(0.35, 0.3, 0.55).darkened(0.15)
	var h := 9.0 - up
	for run: Vector2 in [Vector2(-15, -4), Vector2(-1.6, 7), Vector2(9.4, 15)]:
		_box(Vector3((run.x + run.y) * 0.5, up + h * 0.5, -3), Vector3(run.y - run.x, h, 0.3), wall, w)
	_box(Vector3(5, up + h * 0.5, -9), Vector3(0.3, h, 12), wall, w)
	# The lounge: sofas round a low table, a rug.
	_deco(Vector3(-3, up + 0.01, 6), Vector3(12, 0.02, 9), Color(0.45, 0.15, 0.3), w, false)
	_box(Vector3(-3, up + 0.25, 6), Vector3(3.0, 0.5, 1.6), WOOD.darkened(0.2), w)
	for s: Array in [[Vector3(-3, 0, 9.5), 0.0], [Vector3(-3, 0, 2.5), PI], [Vector3(-8.5, 0, 6), PI * 0.5]]:
		_box(s[0] + Vector3(0, up + 0.35, 0), Vector3(4.0, 0.7, 1.2), Color(0.3, 0.2, 0.5), w, s[1])
	for z: float in [-1.0, 13.0]:  # banners on the walls
		_deco(Vector3(-14.6, up + 2.4, z), Vector3(0.05, 3.0, 1.6), Color(0.55, 0.4, 0.85), w, false)
	# The spell range: tapestries, paintings, the dummy at the far (west) end.
	for z: float in [-12.0, -6.0]:
		_deco(Vector3(-14.6, up + 2.2, z), Vector3(0.05, 3.2, 2.4), Color(0.6, 0.25, 0.2) if z < -9.0 else Color(0.25, 0.45, 0.35), w, false)
	for x: float in [-11.0, -6.0, -1.0]:
		_deco(Vector3(x, up + 2.0, -14.6), Vector3(1.6, 1.2, 0.05), Color(0.75, 0.6, 0.3), w, false)  # frames
		_deco(Vector3(x, up + 2.0, -14.57), Vector3(1.3, 0.9, 0.05), Color(0.3, 0.35, 0.5).lightened(x * -0.02), w, false)
	var dummy: StaticBody3D = load("res://scripts/world/training_dummy.gd").new()
	dummy.name = "SanctumDummy"
	dummy.position = Vector3(-12, up, -9)
	w.add_child(dummy)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-5, up + 3.5, -9)
	lamp.light_color = Color(1.0, 0.8, 0.55)
	lamp.omni_range = 12.0
	lamp.light_energy = 1.6
	w.add_child(lamp)
	# The Orb Room: the big orb on its pedestal (a placeholder for now).
	_cyl(Vector3(10, up + 0.5, -9), 0.8, 1.1, 1.0, STONE, w, true, 12)
	var orb := BigOrb.new()
	orb.name = "BigOrb"
	orb.position = Vector3(10, up + 1.9, -9)
	w.add_child(orb)
	var blue := OmniLight3D.new()
	blue.position = Vector3(10, up + 2.5, -9)
	blue.light_color = Color(0.45, 0.65, 1.0)
	blue.omni_range = 9.0
	w.add_child(blue)
	var warm := OmniLight3D.new()
	warm.position = Vector3(-2, up + 3.5, 6)
	warm.light_color = Color(1.0, 0.75, 0.5)
	warm.omni_range = 14.0
	warm.light_energy = 2.2
	w.add_child(warm)
	var corner := OmniLight3D.new()  # Skeenus's corner of the lounge
	corner.position = Vector3(-11, up + 2.5, 5)
	corner.light_color = Color(1.0, 0.7, 0.45)
	corner.omni_range = 9.0
	corner.light_energy = 1.5
	w.add_child(corner)
	# Who hangs out up here.
	for p: Array in [[People.skeenus(), Vector3(-11, 0, 4), -PI * 0.5], [People.roberto(), Vector3(-1, 0, 11.4), 0.0], [People.old_wizard(), Vector3(-5, 0, 1.0), PI]]:
		var n: NPC = p[0]
		add_child(n)
		n.add_to_group("sanctum")
		n.place_at(w.to_global(p[1] + Vector3(0, up, 0)), w.global_rotation.y + float(p[2]))


## East: the Town Hall by the roundabout, the Greedy Goblin, the graveyard, a night shop and a
## gas station.
func _east() -> void:
	var th := _shop("TownHall", "Town Hall", Vector2(66, 0), Vector2(60, 44), 12.0, STONE, SLATE, FACE_W, false, Color(1, 0.9, 0.6))
	for x: float in [-18.0, -9.0, 9.0, 18.0]:  # columns along the front
		_cyl(Vector3(x, 5.0, 24.0), 0.8, 0.9, 10.0, STONE.lightened(0.1), th, true)
	_box(Vector3(0, 10.4, 24.0), Vector3(42, 0.8, 3.0), STONE, th)
	_box(Vector3(0, 0.15, 25.5), Vector3(44, 0.3, 4.0), STONE.darkened(0.1), th)  # the steps
	_cyl(Vector3(0, 23.0, 0), 4.0, 4.4, 22.0, STONE, th, false, 12)  # clock tower
	_cyl(Vector3(0, 36.0, 0), 0.0, 4.8, 4.5, SLATE, th, false, 12)
	_shop("GreedyGoblin", "Greedy Goblin", Vector2(128, -80), Vector2(22, 16), 5.5, Color(0.4, 0.55, 0.3), ROOF, deg_to_rad(-143.5), false, Color(0.6, 1.0, 0.4))
	_mysticaleast("NightShopEast", Vector2(204, -76), FACE_S)
	_gas_station(Vector2(252, -71), FACE_S)
	# The graveyard: a fence, rows of headstones and a crypt.
	var g := Rect2(176, -134, 78, 46)
	for edge: Array in [[Vector3(g.get_center().x, 0, g.position.y), g.size.x, 0.0], [Vector3(g.position.x, 0, g.get_center().y), g.size.y, PI * 0.5], [Vector3(g.end.x, 0, g.get_center().y), g.size.y, PI * 0.5]]:
		_box(edge[0] + Vector3(0, 0.8, 0), Vector3(edge[1], 1.6, 0.15), Color(0.15, 0.15, 0.17), null, edge[2])
	for x: float in [g.position.x, g.get_center().x + 12.0]:  # the south fence, with a gate gap
		var len := g.get_center().x - 12.0 - g.position.x
		_box(Vector3(x + len * 0.5, 0.8, g.end.y), Vector3(len, 1.6, 0.15), Color(0.15, 0.15, 0.17))
	var z := g.position.y + 8.0
	while z < g.end.y - 6.0:
		var x := g.position.x + 8.0
		while x < g.end.x - 8.0:
			if absf(x - g.get_center().x) > 8.0:
				_box(Vector3(x, 0.5, z), Vector3(1.0, 1.0, 0.25), STONE.darkened(0.2))
			x += 6.0
		z += 7.0
	_shop("Crypt", "", Vector2(g.get_center().x, g.position.y + 8.0), Vector2(8, 8), 4.0, DARK_STONE, SLATE, FACE_S, false)
	_doors.pop_back()  # its path runs straight to the gate
	look.path(Vector2(g.get_center().x, g.position.y + 12.0), Vector2(g.get_center().x, g.end.y + 1.0), 2.4)


## North: the nice houses round their gardens, and the Nightclub with its parking lot.
func _north() -> void:
	var colors := [PLASTER, Color(0.75, 0.8, 0.85), Color(0.9, 0.85, 0.75), PLASTER.darkened(0.1), Color(0.8, 0.72, 0.8)]
	for i in CityPlan.VILLAS.size():
		var v: Array = CityPlan.VILLAS[i]
		var h := _house(v[0], v[1], 7.0, colors[i % colors.size()], v[2])
		for x: float in [-4.6, 4.6]:  # a hedge out front, open at the door
			_box(Vector3(x, 0.5, (v[1] as Vector2).y * 0.5 + 1.9), Vector3(5.6, 1.0, 0.6), Color(0.25, 0.4, 0.2), h)
	for i in 60:  # trees in the shared gardens
		var p := Vector2(_rng.randf_range(-58, 90), _rng.randf_range(-104, -36))
		if _nice_ground(p) and _taken.all(func(r: Rect2) -> bool: return not r.has_point(p)) \
				and _oaks.all(func(t: Transform3D) -> bool: return Vector2(t.origin.x, t.origin.z).distance_to(p) > 8.0):
			_oaks.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(p.x, 0, p.y)))
	# The Nightclub (opens at night; a front for now) and its lot.
	var club := _shop("Nightclub", "Nightclub", Vector2(70, -139), Vector2(28, 40), 9.0, Color(0.15, 0.12, 0.2), Color(0.1, 0.08, 0.12), FACE_W, false, Color(1.0, 0.4, 0.9))
	var neon := OmniLight3D.new()
	neon.position = Vector3(0, 7.0, 22)
	neon.light_color = Color(1.0, 0.3, 0.85)
	neon.omni_range = 14.0
	club.add_child(neon)
	_lot(-30, 32, -155, -117)
	# Every marked parking space (the ones at the night shops have their own ground).
	for b: Array in CityPlan.BAYS:
		var r: Rect2 = b[0]
		_bays(r, b[1], not _lots.any(func(l: Rect2) -> bool: return l.has_point(r.get_center())))


## The nice houses' ground, between the two roads north and the market hall.
func _nice_ground(p: Vector2) -> bool:
	return p.y > -106.0 and p.y < -36.0 and p.x > -30.0 + (p.y + 32.0) * 0.5 + 7.0 and p.x < 32.0 - (p.y + 32.0) * 1.35 - 8.0


const NEON := [Color(1.0, 0.25, 0.75), Color(0.45, 0.3, 1.0), Color(0.2, 0.8, 1.0)]


## Round the Nightclub (no houses there, something nightclubby): a red carpet with ropes and neon
## arches, two searchlights, palm trees of light and an open-air dance floor.
func _nightlife() -> void:
	_taken.append(CLUB_GROUND)
	var party := NightLights.new()
	party.name = "NightLights"
	add_child(party)
	var mats: Array = NEON.map(func(c: Color) -> StandardMaterial3D: return NightLights.glow(c, 2.2))
	# The carpet, from the parking lot to the door.
	_box(Vector3(40.9, WALK_TOP - 0.15, -139), Vector3(17.6, 0.3, 8.4), DARK_STONE.darkened(0.3))
	_deco(Vector3(40.9, WALK_TOP + 0.012, -139), Vector3(17.4, 0.02, 4.6), Color(0.6, 0.05, 0.14), null, false)
	for side: float in [-1.0, 1.0]:
		var z := -139.0 + side * 3.1
		for i in 6:
			var x := 33.4 + i * 2.8
			_deco(Vector3(x, WALK_TOP + 0.5, z), Vector3(0.1, 1.0, 0.1), Color(0.85, 0.7, 0.25), null, false)
			if i == 5:
				continue
			for k in 4:  # a rope that hangs a little
				var t := (k + 0.5) / 4.0
				_deco(Vector3(x + t * 2.8, WALK_TOP + 0.92 - 0.26 * sin(t * PI), z), Vector3(0.74, 0.06, 0.06), Color(0.6, 0.05, 0.14), null, false).rotation.z = -cos(t * PI) * 0.3
		_unseen_box(Vector3(40.4, WALK_TOP + 0.5, z), Vector3(14.0, 1.0, 0.1))
	for i in 3:  # arches of light over it
		var x := 35.0 + i * 5.0
		for side: float in [-1.0, 1.0]:
			_tube(Vector3(x, 1.9, -139.0 + side * 3.8), Vector3(0.16, 3.6, 0.16), mats[i])
			_tube(Vector3(x, 4.45, -139.0 + side * 1.95), Vector3(0.16, 0.16, 4.15), mats[i]).rotation.x = side * 0.42
			_unseen_box(Vector3(x, 1.9, -139.0 + side * 3.8), Vector3(0.2, 3.6, 0.2))
	party.lamp(Vector3(40, 3.6, -139), NEON[0], 12.0)
	# The searchlights, sweeping the sky at night.
	for side: float in [-1.0, 1.0]:
		var p := Vector3(45.5, 0, -139.0 + side * 8.0)
		_cyl(p + Vector3(0, 0.45, 0), 0.8, 1.0, 0.9, DARK_STONE.darkened(0.4), null, true)
		party.searchlight(p + Vector3(0, 1.0, 0), NEON[0] if side < 0.0 else NEON[2], side)
	# Neon round the top and foot of the club itself.
	var club: Node3D = get_node("Nightclub")
	for y: float in [0.35, 8.6]:
		for side: float in [-1.0, 1.0]:
			_tube(Vector3(side * 14.12, y, 0), Vector3(0.1, 0.14, 40.2), mats[1], club)
			if y > 1.0:
				_tube(Vector3(0, y, side * 20.12), Vector3(28.2, 0.14, 0.1), mats[0], club)
	for i in 4:  # tall bars of light by the door
		for side: float in [-1.0, 1.0]:
			_tube(Vector3(side * (5.5 + i * 2.2), 4.4, 20.14), Vector3(0.14, 6.4 - i * 1.1, 0.1), mats[(i + 1) % 3], club)
	for i in CityPlan.PALMS.size():
		_palm(CityPlan.PALMS[i], mats[i % 3], mats[(i + 1) % 3])
	# The open-air dance floor: tiles that light up by turns, two speakers and a booth.
	var f: Rect2 = CityPlan.DANCE_FLOOR
	var c := f.get_center()
	_box(Vector3(c.x, WALK_TOP - 0.15, c.y), Vector3(f.size.x + 1.0, 0.3, f.size.y + 1.0), DARK_STONE.darkened(0.45))
	party.floor_tiles(f, WALK_TOP + 0.015, NEON)
	for side: float in [-1.0, 1.0]:
		_tube(Vector3(c.x, WALK_TOP + 0.03, c.y + side * (f.size.y * 0.5 + 0.35)), Vector3(f.size.x + 0.8, 0.06, 0.1), mats[0])
		_tube(Vector3(c.x + side * (f.size.x * 0.5 + 0.35), WALK_TOP + 0.03, c.y), Vector3(0.1, 0.06, f.size.y + 0.8), mats[2])
		var s := Vector3(c.x + side * 5.6, 0, f.end.y + 2.4)
		_box(s + Vector3(0, 1.5, 0), Vector3(1.7, 3.0, 1.4), Color(0.07, 0.07, 0.09))  # a speaker
		for y: float in [0.8, 2.0]:
			_deco(s + Vector3(0, y, -0.72), Vector3(1.0, 1.0, 0.06), Color(0.2, 0.2, 0.24), null, false)
			_tube(s + Vector3(0, y, -0.76), Vector3(0.3, 0.3, 0.04), mats[1])
	_box(Vector3(c.x, 0.65, f.end.y + 2.4), Vector3(4.2, 1.3, 1.1), Color(0.1, 0.08, 0.14))  # the booth
	_tube(Vector3(c.x, 1.0, f.end.y + 1.82), Vector3(4.0, 0.1, 0.06), mats[0])
	_tube(Vector3(c.x, 0.4, f.end.y + 1.82), Vector3(4.0, 0.1, 0.06), mats[2])
	party.lamp(Vector3(c.x, 3.5, c.y), NEON[1], 13.0)
	# Sofas to sit out a song.
	for p: Array in [[Vector3(30.0, 0, -169), FACE_E], [Vector3(52.0, 0, -169), FACE_W]]:
		_box(p[0] + Vector3(0, 0.35, 0), Vector3(4.0, 0.7, 1.2), Color(0.45, 0.1, 0.35), null, p[1])
		_tube(p[0] + Vector3(0, 0.08, 0), Vector3(4.2, 0.08, 1.4), mats[1]).rotation.y = p[1]


func _unseen_box(at: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_unseen(at, shape)


## A bar of light.
func _tube(at: Vector3, size: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var m := _deco(at, size, Color.WHITE, parent, false)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## A palm tree with rings of light round its trunk.
func _palm(at: Vector2, ring: Material, tip: Material) -> void:
	var n := Node3D.new()
	n.name = "Palm%d" % get_child_count()
	n.position = Vector3(at.x, 0, at.y)
	n.rotation.y = at.x * 1.7 + at.y
	add_child(n)
	for k in 5:
		_cyl(Vector3(0.05 * k * k, 0.6 + k * 1.15, 0), 0.17, 0.24, 1.2, Color(0.42, 0.31, 0.2), n, k == 0, 8)
		_tube(Vector3(0.05 * k * k, 1.15 + k * 1.15, 0), Vector3(0.5, 0.07, 0.5), ring, n)
	for k in 8:
		var leaf := Node3D.new()
		leaf.position = Vector3(0.85, 6.1, 0)
		leaf.rotation.y = k * TAU / 8.0
		n.add_child(leaf)
		_deco(Vector3(0.85, 0.2, 0), Vector3(1.8, 0.06, 0.5), Color(0.16, 0.42, 0.2), leaf, false).rotation.z = 0.25
		_deco(Vector3(2.3, 0.02, 0), Vector3(1.5, 0.05, 0.34), Color(0.2, 0.5, 0.24), leaf, false).rotation.z = -0.5
		_tube(Vector3(2.95, -0.36, 0), Vector3(0.12, 0.12, 0.12), tip, leaf)


## A well with a little roof on each small square.
func _wells() -> void:
	for at: Vector2 in CityPlan.WELLS:
		var w := Node3D.new()
		w.name = "Well%d" % get_child_count()
		w.position = Vector3(at.x, ROAD_TOP + 0.09, at.y)
		add_child(w)
		_cyl(Vector3(0, 0.45, 0), 1.1, 1.2, 0.9, STONE, w, true, 12)
		_cyl(Vector3(0, 0.91, 0), 0.85, 0.85, 0.04, Color(0.08, 0.14, 0.18), w, false, 12)
		for x: float in [-1.0, 1.0]:
			_deco(Vector3(x, 1.7, 0), Vector3(0.16, 1.8, 0.16), WOOD, w)
		_deco(Vector3(0, 2.2, 0), Vector3(2.0, 0.14, 0.14), WOOD.darkened(0.2), w)
		_deco(Vector3(0, 1.75, 0), Vector3(0.04, 0.9, 0.04), PLASTER, w, false)
		for side: float in [-1.0, 1.0]:
			_deco(Vector3(0, 2.75, side * 0.5), Vector3(2.6, 0.1, 1.25), ROOF, w).rotation.x = side * 0.65
		_take(at, Vector2(3, 3), 0.0, 1.0)


## The shady district behind its wall: beat-down and squatter houses, the illegal jobs center,
## Strange Potions, the Shady Inn (walk in), a night shop and the Gentleman's Club (walk in).
func _shady() -> void:
	var r := SHADY
	var across := r.get_center().x
	look.street([Vector2(across, r.position.y), Vector2(across, r.end.y)], r.size.x - 1.0, 0.02, true)
	# The wall: west side (with the one gate), north and south sides. 5 m of dark stone.
	var wall := DARK_STONE
	var top := r.position.y
	var bottom := r.end.y
	var g0 := GATE_Z - GATE_W * 0.5
	var g1 := GATE_Z + GATE_W * 0.5
	_box(Vector3(r.position.x, 2.5, (top + g0) * 0.5), Vector3(1.5, 5.0, g0 - top), wall)
	_box(Vector3(r.position.x, 2.5, (g1 + bottom) * 0.5), Vector3(1.5, 5.0, bottom - g1), wall)
	_box(Vector3(r.get_center().x, 2.5, top), Vector3(r.size.x, 5.0, 1.5), wall)
	_box(Vector3(r.get_center().x, 2.5, bottom), Vector3(r.size.x, 5.0, 1.5), wall)
	for z: float in [g0 - 1.5, g1 + 1.5]:
		_box(Vector3(r.position.x, 3.5, z), Vector3(3.0, 7.0, 3.0), wall)  # gate towers
	# Rows of beat-down houses and shacks along the dirt streets.
	var shabby := [Color(0.5, 0.45, 0.4), Color(0.45, 0.42, 0.38), Color(0.55, 0.48, 0.38), Color(0.42, 0.36, 0.3)]
	for i in CityPlan.SHACKS.size():
		var h: Array = CityPlan.SHACKS[i]
		_house(h[0], h[1], 3.0 + 0.4 * ((i * 7) % 4), shabby[(i * 5) % shabby.size()], h[2])
	# The yard with the fire barrel.
	_cyl(Vector3(215, 0.5, 97.5), 0.42, 0.38, 1.0, Color(0.3, 0.2, 0.15), null, true, 10)
	_tube(Vector3(215, 1.02, 97.5), Vector3(0.5, 0.1, 0.5), NightLights.glow(Color(1.0, 0.5, 0.12), 3.0))
	var fire := OmniLight3D.new()
	fire.position = Vector3(215, 1.8, 97.5)
	fire.light_color = Color(1.0, 0.55, 0.2)
	fire.omni_range = 11.0
	add_child(fire)
	for p: Array in [[Vector3(211.8, 0.25, 97), 1.2], [Vector3(217.6, 0.25, 99.4), -0.6], [Vector3(215.6, 0.25, 94.4), 0.1]]:
		_box(p[0], Vector3(1.8, 0.5, 0.5), WOOD.darkened(0.3), null, p[1])
	_shop("IllegalJobs", "Jobs", Vector2(214, 26), Vector2(18, 12), 4.5, Color(0.42, 0.4, 0.36), SLATE, FACE_S, false)
	_shop("StrangePotions", "Strange Potions", STRANGE_POTIONS, Vector2(14, 10), 4.5, Color(0.3, 0.25, 0.32), Color(0.18, 0.12, 0.2), FACE_S, true, Color(0.7, 1.0, 0.5))
	PotionShop.dress(get_node("StrangePotions"))
	_counter("res://data/shops/strange_potions.tres", PotionShop.COUNTER_AT, Color(0.3, 0.2, 0.34), get_node("StrangePotions"), 0.0, false)
	# The squat at the far end of the street (Granny's quest, GDD §32).
	PotionShop.squat(_shop("Squat", "", SQUAT, Vector2(14, 10), 4.2, Color(0.45, 0.42, 0.38), SLATE, FACE_S, true))
	# The Shady Inn (walk in): a grubby bar and two beds you can't use yet.
	var inn := _shop("ShadyInn", "Shady Inn", Vector2(206, 52), Vector2(22, 16), 6.0, Color(0.48, 0.42, 0.34), ROOF.darkened(0.3), FACE_N, true)
	_counter("res://data/shops/shady_inn_bar.tres", Vector3(-5, WALK_TOP, -5.5), WOOD.darkened(0.3), inn, 0.0, false)
	_table(Vector3(3, WALK_TOP, 2), inn, WOOD.darkened(0.3))
	for x: float in [6.5, 9.0]:
		_cot(Vector3(x, WALK_TOP, -5.5), inn, Color(0.6, 0.58, 0.5))
	# A night shop.
	_mysticaleast("ShadyNightShop", Vector2(228, 49), FACE_N)
	# The Gentleman's Club (walk in, opens at night): a stage with two poles, a bar and sofas.
	var size := Vector2(30, 24)
	var club := _shop("GentlemansClub", "Gentleman's Club", Vector2(264, 57), size, 7.0, Color(0.2, 0.1, 0.15), Color(0.12, 0.06, 0.1), FACE_N, true, Color(1.0, 0.35, 0.6))
	_venue_door(club, "gentlemans_club", size)
	_box(Vector3(0, WALK_TOP + 0.4, -7.5), Vector3(14, 0.8, 7), Color(0.35, 0.1, 0.2), club)  # the stage
	for x: float in [-3.5, 3.5]:
		_cyl(Vector3(x, WALK_TOP + 3.6, -5.5), 0.06, 0.06, 5.6, Color(0.85, 0.85, 0.9), club, true)
	_counter("res://data/shops/club_bar.tres", Vector3(11, WALK_TOP, 2), Color(0.3, 0.1, 0.18), club, -PI * 0.5, false)
	for x: float in [-9.0, -3.0, 3.0]:
		_box(Vector3(x, WALK_TOP + 0.35, 4), Vector3(3.5, 0.7, 1.2), Color(0.55, 0.1, 0.2), club)  # sofas
	# The dancers: two on the stage by the poles, two working the floor. You tip them (Dancer).
	for i in DANCERS.size():
		var d := _dancer(i)
		add_child(d)
		if i < 2:
			d.place_at(club.to_global(Vector3(-3.5 + 7.0 * i, WALK_TOP + 0.8, -4.9)), club.global_rotation.y + PI)
		else:
			var floor_route: Array = []
			for p: Vector2 in [Vector2(-8, 1.2), Vector2(-2, 1.6), Vector2(4, 1.4), Vector2(6.5, -2.5), Vector2(-6, -2.8)]:
				floor_route.append(club.to_global(Vector3(p.x, WALK_TOP, p.y)))
			var start := 0 if i == 2 else 3
			d.place_at(floor_route[start], club.global_rotation.y + PI)
			_strollers.append([d, floor_route, start, 1, 4.0 + i * 3.0])
	var pink := OmniLight3D.new()
	pink.position = Vector3(0, WALK_TOP + 5.0, -6)
	pink.light_color = Color(1.0, 0.35, 0.65)
	pink.omni_range = 12.0
	club.add_child(pink)
	if LoverboyQuest.owns_club():
		dress_witch_club()


## The Club's dancers: [name, look, top, legs, lines when you tip]. PLACEHOLDER lines.
const DANCERS := [
	["Candy", {"body": 1, "hair": 2, "hair_color": 3, "face": 1}, Color(1.0, 0.4, 0.7), Color(0.15, 0.1, 0.15),
		["Ooh, big spender!", "Keep 'em coming, knight.", "You're sweet. Weird, but sweet."]],
	["Roxy", {"body": 1, "hair": 6, "hair_color": 0, "face": 0}, Color(0.55, 0.2, 0.85), Color(0.1, 0.08, 0.12),
		["Five silver? I'll allow it.", "Mm, a man with coins.", "Don't fall in love, sugar."]],
	["Jade", {"body": 1, "hair": 4, "hair_color": 1, "face": 1}, Color(0.2, 0.75, 0.55), Color(0.12, 0.1, 0.1),
		["Thanks, handsome.", "You again? Good.", "That's the spirit."]],
	["Velvet", {"body": 1, "hair": 5, "hair_color": 2, "face": 0}, Color(0.75, 0.1, 0.2), Color(0.08, 0.06, 0.08),
		["Now we're talking.", "Careful, I bite.", "A tip! How chivalrous."]],
]


## The Witch Club (GDD §26): the club once a Witch owns it. A new name, the two women you brought,
## two witches who dance, and the Lord's statue.
const WITCH_DANCERS := [
	["Daisy", {"body": 1, "hair": 3, "hair_color": 1, "face": 0}, Color(0.9, 0.6, 0.3), Color(0.2, 0.18, 0.25),
		["Payday! On time! Who are you and what did you do to showbiz?", "You're still a bit sorry, right? Good."]],
	["Fern", {"body": 1, "hair": 4, "hair_color": 2, "face": 1}, Color(0.3, 0.6, 0.35), Color(0.2, 0.18, 0.25),
		["I pick my own songs now. They're all about ducks.", "Thanks, boss."]],
	["Ivy", {"body": 1, "hair": 6, "hair_color": 0, "face": 0}, Color(0.12, 0.3, 0.16), Color(0.08, 0.08, 0.1),
		["I do this on Dancing Hill for free. Don't tell them.", "The statue watches me. He has good taste."]],
	["Belladonna", {"body": 1, "hair": 2, "hair_color": 5, "face": 0}, Color(0.3, 0.1, 0.35), Color(0.08, 0.08, 0.1),
		["Coins! For the cauldron fund.", "I cursed the last man who didn't tip. He's a lamp now."]],
]
const WITCH_DANCER_AT := [Vector3(-9, 0, -6), Vector3(9, 0, -6), Vector3(-1.3, 0.8, -6.2), Vector3(1.3, 0.8, -6.2)]


func dress_witch_club() -> void:
	var club := get_node("GentlemansClub") as Node3D
	if club.has_node("LordStatue"):
		return
	for l: Node in club.find_children("*", "Label3D", true, false):
		if (l as Label3D).text == "Gentleman's Club":
			(l as Label3D).text = "Witch Club"
			(l as Label3D).modulate = Color(0.75, 0.4, 1.0)
	_lord_statue(Vector3(-11.5, WALK_TOP, -1.0), club).rotation.y = PI * 0.5
	var glow := OmniLight3D.new()
	glow.position = Vector3(-9.6, WALK_TOP + 1.6, -1.0)
	glow.light_color = Color(0.7, 0.3, 1.0)
	glow.light_energy = 3.0
	glow.omni_range = 5.0
	club.add_child(glow)
	for i in WITCH_DANCERS.size():
		var d := _dancer(i, WITCH_DANCERS)
		if i < LoverboyQuest.WOMEN:
			People.wear_recruit_look(d, i, GameState.get_flag("lq_women", []))
		else:
			People._wizard_hat(d, Color(0.1, 0.08, 0.12))
		add_child(d)
		var at: Vector3 = WITCH_DANCER_AT[i]
		d.place_at(club.to_global(at + Vector3(0, WALK_TOP + 0.05, 0)), club.global_rotation.y + PI)


func _dancer(i: int, list: Array = DANCERS) -> Dancer:
	var spec: Array = list[i]
	var d := Dancer.new()
	d.npc_id = "dancer_" + String(spec[0]).to_lower()
	d.name = "Dancer" + String(spec[0])
	d.display_name = spec[0]
	d.look = Looks.from_choice(spec[1])
	d.body_color = spec[2]
	d.legs_color = spec[3]
	d.tip_lines.assign(spec[4])
	d.dance = 1 + i % 3
	d.add_to_group("dancers")
	return d


# --- Filling the streets ------------------------------------------------------------------------------

const SMALL_SHOPS := ["Bakery", "Cobbler", "Candles", "Tailor", "Smithy", "Pawn Shop", "Butcher", "Books", "Herbs", "Pies", "Hats", "Lutes"]


## Marks a building's ground as taken (its box turned by rot_y, grown by margin).
func _take(center: Vector2, size: Vector2, rot_y: float, margin: float) -> void:
	var c := absf(cos(rot_y))
	var s := absf(sin(rot_y))
	var half := Vector2(size.x * c + size.y * s, size.x * s + size.y * c) * 0.5 + Vector2(margin, margin)
	_taken.append(Rect2(center - half, half * 2.0))


## Ground the plants stay off.
func _open_spaces() -> void:
	for r: Array in CityPlan.OPEN:
		if r[0] in ["lot", "plaza", "sand", "grave", "pit"]:
			_taken.append(r[1])
	_taken.append(SQUARE.grow(1.0))
	_taken.append(SHADY.grow(2.0))


## A dirt path from each house's and landmark's door to the nearest road or parking lot in front
## of it (in the shady district the ground is all dirt already). Reserves the ground it covers.
func _paths() -> void:
	for door: Array in _doors:
		var p: Vector2 = door[0]
		var ahead: Vector2 = door[1]
		if SHADY.grow(2.0).has_point(p):
			continue
		var best := Vector2.INF
		var best_d := PATH_MAX
		var targets: Array[Vector2] = []
		for road: Array in roads():
			var pts: Array = road[1]
			for k in pts.size() - 1:
				var q := Geometry2D.get_closest_point_to_segment(p, pts[k], pts[k + 1])
				var away := (p - q).normalized()
				targets.append(q + away * (float(road[2]) * 0.5 - 0.3))
		for r: Rect2 in _lots:
			targets.append(Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y)))
		for q: Vector2 in targets:
			var dist := p.distance_to(q)
			if dist < best_d and (dist < 0.5 or (q - p).normalized().dot(ahead) > 0.3):
				best = q
				best_d = dist
		if best == Vector2.INF or best_d < 1.5:
			continue
		var wet := false
		for s in int(best_d / 2.0) + 1:
			if _wet(p.lerp(best, s * 2.0 / maxf(best_d, 0.01))) < 0.5:
				wet = true
		if wet:
			continue
		var mid := (p + best) * 0.5
		var along := best - p
		look.path(p, best, 2.4)
		_taken.append(_footprint(mid, Vector2(2.4, along.length()), atan2(along.x, along.y), 0.6))


const PATH_MAX := 45.0


## Twelve of the plan's terrace houses, from number `from` on.
func _terraces(from: int) -> void:
	for i in range(from, mini(from + 12, CityPlan.HOUSES.size())):
		var h: Array = CityPlan.HOUSES[i]
		_block(h[0], h[1], h[2])
		_taken.append(_footprint(h[0], h[1], h[2], 0.6))


## The ground a building covers (its box turned by rot_y), grown by margin.
func _footprint(center: Vector2, size: Vector2, rot_y: float, margin: float) -> Rect2:
	var c := absf(cos(rot_y))
	var s := absf(sin(rot_y))
	var half := Vector2(size.x * c + size.y * s, size.x * s + size.y * c) * 0.5 + Vector2(margin, margin)
	return Rect2(center - half, half * 2.0)


## Is there room for a building here: inside the edges, off everything taken and clear of the roads?
func _clear(foot: Rect2, center: Vector2, half_depth: float, own_road: String) -> bool:
	for c: Vector2 in [foot.position, foot.end, Vector2(foot.position.x, foot.end.y), Vector2(foot.end.x, foot.position.y)]:
		if not inside_wall(c, 6.0):
			return false
	if _wet_rect(foot):
		return false
	for r: Rect2 in _taken:
		if r.intersects(foot):
			return false
	for road: Array in roads():
		var pts: Array = road[1]
		var clear: float = float(road[2]) * 0.5 + (half_depth + 2.0 if road[0] == own_road else foot.size.length() * 0.5 + 2.0)
		for k in pts.size() - 1:
			if Geometry2D.get_closest_point_to_segment(center, pts[k], pts[k + 1]).distance_to(center) < clear:
				return false
	return true


## How far a City point is from the water's edge, read off the grid (_dig): fast, and only good up
## to about 3 m (further than that it says 99).
func _wet(p: Vector2) -> float:
	var g := ((p - BOUNDS.position) / CELL).round()
	if g.x < 0 or g.y < 0 or g.x >= _nx or g.y >= _nz:
		return 99.0
	return _edge[int(g.y) * _nx + int(g.x)]


## Does a rectangle touch the water or its quay (checked on a grid of points ~2 m apart)?
func _wet_rect(r: Rect2) -> bool:
	var nx := ceili(r.size.x / 2.0)
	var nz := ceili(r.size.y / 2.0)
	for i in nx + 1:
		for j in nz + 1:
			if _wet(r.position + Vector2(r.size.x * i / nx, r.size.y * j / nz)) < 1.2:
				return true
	return false


## A terrace house facing local +Z: a solid block to bump into, and one of CityLook's houses to look at
## (one in four has a small shop's name on it).
func _block(center: Vector2, size: Vector2, rot_y: float) -> void:
	var floors := _rng.randi_range(2, 3)
	var n := StaticBody3D.new()
	n.name = "Building%d" % get_child_count()
	n.position = Vector3(center.x, 0, center.y)
	n.rotation.y = rot_y
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, 3.0 * floors + 0.4, size.y)
	col.shape = shape
	col.position.y = shape.size.y * 0.5
	n.add_child(col)
	n.set_meta("plot", size)
	add_child(n)
	var leans := look.house(n.transform, size, floors, _rng.randi() % CityLook.LOOKS)
	if _rng.randf() < 0.25:
		var label: String = SMALL_SHOPS[_rng.randi() % SMALL_SHOPS.size()]
		var at := Vector3(0, 3.15, size.y * 0.5 + leans + 0.2)
		_sign(label, at + Vector3(0, 0, 0.12), n, 64).visibility_range_end = 150.0
		CityLook.sign_board(n, at, label.length(), 64)


# --- The grey-box blocks, in the City's clothes ---------------------------------------------------------

func _material(color: Color, grid: bool = true) -> StandardMaterial3D:
	return CityLook.material(color) if grid else super(color, grid)


## Boards for the ceiling (CityLook.dress puts the real roof on top).
func _building(building_name: String, center: Vector3, size: Vector2, height: float, wall: Color, _roof: Color,
		rot_y: float = 0.0, door: float = 0.0, door_width: float = 1.8, floor_color: Color = FLOOR) -> Node3D:
	return super(building_name, center, size, height, wall, FLOOR, rot_y, door, door_width, floor_color)


## (The pictures lie along each box, so streets at any angle look right.)
func _box(center: Vector3, size: Vector3, color: Color, parent: Node3D = null, rot_y: float = 0.0) -> StaticBody3D:
	var body := super(center, size, color, parent, rot_y)
	_clothe(body.get_child(0), CityLook.block(size, color))
	return body


func _deco(center: Vector3, size: Vector3, color: Color, parent: Node3D = null, grid: bool = true) -> MeshInstance3D:
	var mesh := super(center, size, color, parent, grid)
	if grid:
		_clothe(mesh, CityLook.block(size, color))
	return mesh


## Cones become pointed roofs.
func _cyl(at: Vector3, r_top: float, r_bottom: float, height: float, color: Color, parent: Node3D = null, solid: bool = false, segments: int = 12) -> void:
	var p: Node3D = parent if parent else self
	if r_top == 0.0:
		var kit := {}
		var c := CityLook.clothes(color)
		CityLook.spire(kit, at - Vector3(0, height * 0.5, 0), r_bottom, height * 2.0, maxi(segments, 12), c[1] if c[0] == "roof" else TownLook._lift(color, 1.6))
		var meshes := CityLook.commit(kit)
		for file: String in meshes:
			CityLook._show(p, meshes[file], file, false)
		return
	var first := p.get_child_count()
	super(at, r_top, r_bottom, height, color, parent, solid, segments)
	_clothe(p.get_child(first), CityLook.tube(r_top, r_bottom, height, maxi(segments, 14) if r_bottom > 1.0 else segments, color))


static func _clothe(mi: MeshInstance3D, with: Array) -> void:
	mi.mesh = with[0]
	mi.material_override = with[1]


# --- Trees, lamps and people -----------------------------------------------------------------------

## Pines all round the outside of the City (they hide the edge walls), oaks in the park and gardens.
func _trees() -> void:
	var outer := Rect2(BOUNDS.position + Vector2(0, -50), BOUNDS.size + Vector2(50, 100))
	var x := outer.position.x
	while x < outer.end.x:
		var z := outer.position.y
		while z < outer.end.y:
			var p := Vector2(x + _rng.randf_range(-3, 3), z + _rng.randf_range(-3, 3))
			if not BOUNDS.grow(2.0).has_point(p) and _rng.randf() < 0.8 and absf(p.x - BOUNDS.position.x) > 4.0 and not _in_a_road(p):
				_pines.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(1.0, 1.8)), Vector3(p.x, 0, p.y)))
			z += 8.0
		x += 8.0
	look.woods(_pines)
	_oaks.assign(_oaks.filter(func(t: Transform3D) -> bool: return _wet(Vector2(t.origin.x, t.origin.z)) > 3.0))
	look.gardens(_oaks)


## Which 2 m squares have a street on them (for the plants).
var _street_cells: Dictionary = {}


func _mark_streets() -> void:
	for road: Array in roads():
		var pts: Array = road[1]
		var r: float = float(road[2]) * 0.5 + 0.3
		for k in pts.size() - 1:
			var a: Vector2 = pts[k]
			var b: Vector2 = pts[k + 1]
			var n := ceili(a.distance_to(b) / 1.5)
			for i in n:
				var p := a.lerp(b, float(i) / n)
				for x in range(floori((p.x - r) / 2.0), floori((p.x + r) / 2.0) + 1):
					for z in range(floori((p.y - r) / 2.0), floori((p.y + r) / 2.0) + 1):
						_street_cells[Vector2i(x, z)] = true


func _on_street(p: Vector2) -> bool:
	return _street_cells.has(Vector2i(floori(p.x / 2.0), floori(p.y / 2.0)))


## Trees and bushes on the empty grass between the buildings.
func _gardens() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	var bushes: Array = []
	var trees: Array[Vector2] = []
	for i in 900:
		var p := WALL_C + Vector2(rng.randf_range(-1, 1) * WALL_AB.x, rng.randf_range(-1, 1) * WALL_AB.y)
		var tree := i % 3 == 0 and trees.size() < 110
		var room := 5.0 if tree else 1.6
		if not inside_wall(p, 7.0) or not _clear(Rect2(p - Vector2(room, room) * 0.5, Vector2(room, room)), p, room * 0.5, ""):
			continue
		if not tree:
			bushes.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.6)), Vector3(p.x, -0.05, p.y)))
		elif trees.all(func(q: Vector2) -> bool: return q.distance_to(p) > 13.0):
			trees.append(p)
			_oaks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.5)), Vector3(p.x, 0, p.y)))
	look.tufts([], bushes)


## Grass along the sides of one street.
func _verge(i: int) -> void:
	var road: Array = roads()[i]
	var pts: Array = road[1]
	var rng := RandomNumberGenerator.new()
	rng.seed = 400 + i
	var grass: Array = []
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var n := (b - a).normalized().orthogonal()
		for t in int(a.distance_to(b) * 1.6):
			var p := a.lerp(b, rng.randf()) + n * (float(road[2]) * 0.5 + 0.1 + 1.2 * pow(rng.randf(), 1.5)) * (1.0 if rng.randf() < 0.5 else -1.0)
			if _wet(p) < 0.6 or SQUARE.grow(1.0).has_point(p) or not inside_wall(p, 3.0) or (_on_street(p) and _in_a_road(p)) \
					or _lots.any(func(r: Rect2) -> bool: return r.has_point(p)):
				continue
			grass.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.3, 0.65)), Vector3(p.x, -0.02, p.y)))
	look.tufts(grass, [])


## The King's castle on its hill, past the north wall where the road to the Keep leaves.
func _castle() -> void:
	look.castle(Vector3(95, 0, -440), 2.1)


## Street lamps along the main roads, about every 50 m, alternating sides.
func _lamps() -> void:
	var n := 0
	for road: Array in roads():
		if road[3] != COBBLE or float(road[2]) < 6.0 or road[0] == RAMPARTS:
			continue
		var pts: Array = road[1]
		var every := LAMP_EVERY if float(road[2]) >= 8.0 else LAMP_EVERY * 1.4
		var walked := every * 0.5
		var flip := 1.0
		for k in pts.size() - 1:
			var a: Vector2 = pts[k]
			var b: Vector2 = pts[k + 1]
			var d := (b - a).normalized()
			var side := Vector2(-d.y, d.x) * (float(road[2]) * 0.5 + 0.75)
			var t := 0.0
			while t < a.distance_to(b):
				var p := a + d * t + side * flip
				if walked >= every and _lamp_fits(p, road[0]):
					var lamp := StreetLamp.new()
					lamp.name = "Lamp%d" % n
					lamp.style = StreetLamp.Style.TORCH
					lamp.position = Vector3(p.x, 0, p.y)
					add_child(lamp)
					n += 1
					walked = 0.0
					flip = -flip
				t += 2.0
				walked += 2.0


## Not on another street, on a square or lot, in the water or in front of a door.
func _lamp_fits(p: Vector2, road_name: String) -> bool:
	return not _in_a_road(p, road_name) and not SQUARE.grow(2.0).has_point(p) and inside_wall(p, 3.0) and _wet(p) > 1.0 \
			and not _lots.any(func(r: Rect2) -> bool: return r.grow(0.5).has_point(p)) \
			and not _doors.any(func(q: Array) -> bool: return p.distance_to(q[0]) < 5.0)


## How many people walk about: townsfolk on the main streets, shady types behind the wall.
const TOWNSFOLK := 44
const SHADY_TYPES := 14
const SHADY_LINES := [
	["Keep walking.", "You lost?", "Got anything for me? No? Then beat it."],
	["Nice shoes. Shame if... nah. Or yes.", "The Templars don't come in here. Mostly.", "Want to buy a watch? It's got time on it."],
	["I live here now. Don't ask.", "The Shady Inn's got beds. Sort of.", "Spare a silver? Spare two?"],
]

var _routes: Array = []


## The routes people walk (they're added one per step: each person takes a while to make).
func _people() -> void:
	var routes: Array = _routes
	var ring: Array = []
	for i in 12:
		var a := i * TAU / 12.0
		ring.append(Vector2(sin(a), cos(a)) * (RING_R + 4.2))
	ring.append(ring[0])
	routes.append(ring)
	routes.append(_beside("West", 3.6, 1.0))
	routes.append(_beside("West", 3.6, -1.0))
	routes.append(_beside("South", 3.6, 1.0))
	routes.append(_beside("Avenue", 3.6, -1.0))
	routes.append(_beside("Top", 3.6, 1.0))
	routes.append([Vector2(-97, 108), Vector2(-60, 108), Vector2(-60, 138), Vector2(-97, 138), Vector2(-97, 108)])  # the lot
	for lane: String in ["Smiths", "Weavers", "Tanners", "Wizards", "TownLane", "a12", "a18"]:  # the back streets
		routes.append(_beside(lane, 0.8, 1.0))
	# Behind the wall.
	var shady_routes := [
		[Vector2(196, 37), Vector2(226, 37), Vector2(255, 37), Vector2(281, 37)],
		[Vector2(238, -26), Vector2(238, 2), Vector2(238, 62), Vector2(238, 102)],
	]
	routes.append_array(shady_routes)


## Past this, people on the street are hidden and stand still (there are a lot of them).
const PEOPLE_SEEN := 110.0
## Everyone who lives on the street: walkers, citizens and the girls.
var _crowd: Array = []


func _rest_far_people() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_crowd = _crowd.filter(func(x: Variant) -> bool: return is_instance_valid(x))
	for n: NPC in _crowd:
		if n.controlled or not n.state in [NPC.State.IDLE, NPC.State.WALK_HOME]:
			continue
		var near := n.global_position.distance_to(cam.global_position) < PEOPLE_SEEN
		if n.visible != near:
			n.visible = near
			n.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED


## The girls you can date, and the people with something to say.
var girls: CityGirls


func _girl(id: String) -> void:
	if girls == null:
		girls = CityGirls.new()
		girls.name = "CityGirls"
		girls.city = self
		add_child(girls)
	girls.add(id)
	_crowd.append(girls.people[id])


func _citizen(id: String) -> void:
	var n := Girls.citizen(id)
	add_child(n)
	_crowd.append(n)
	var place: String = Girls.CITIZENS[id][1]
	var at := to_global(Girls.spot(place, -1.0) + Vector3(0, 0.1, 0))
	var d := to_global(City.place(place)) - at
	n.place_at(at + d.normalized() * -2.5, atan2(-d.x, -d.z))


## Person i: the first TOWNSFOLK are townsfolk, the rest shady types.
func _person(i: int) -> void:
	var town_routes := _routes.size() - 2
	if i < TOWNSFOLK:
		var route: Array = _routes[i % town_routes]
		_walker(People.townsperson(100 + i), route if route.size() >= 2 else _routes[0])
		return
	i -= TOWNSFOLK
	var n := NPC.new()
	n.npc_id = "shady_%d" % i
	n.display_name = ["Shady type", "Squatter", "Thug"][i % 3]
	n.look = Looks.from_choice(Looks.random_choice("female" if i % 4 == 3 else "male"))
	n.body_color = Color.from_hsv(_rng.randf(), 0.25, 0.3)
	n.legs_color = Color(0.15, 0.14, 0.14)
	n.one_liners.assign(SHADY_LINES[i % 3])
	n.resolve = People.random_resolve() if i % 2 == 0 else NPC.Resolve.DEFENSIVE
	_walker(n, _routes[town_routes + i % 2])


## A route along one side of a road, `off` metres from its centre (side +1 right, -1 left).
func _beside(road_name: String, off: float, side: float) -> Array:
	for road: Array in roads():
		if road[0] != road_name:
			continue
		var pts: Array = road[1]
		var out: Array = []
		for k in pts.size():
			var a: Vector2 = pts[maxi(k - 1, 0)]
			var b: Vector2 = pts[mini(k + 1, pts.size() - 1)]
			var d := (b - a).normalized()
			var p: Vector2 = pts[k] + Vector2(-d.y, d.x) * off * side
			if BOUNDS.grow(-20.0).has_point(p) and p.length() > RING_R + 6.0:
				out.append(p)
		return out
	return []


func _walker(n: NPC, route: Array) -> void:
	if route.size() < 2:
		return
	var start := _rng.randi_range(0, route.size() - 1)
	var at: Vector2 = route[start]
	n.position = Vector3(at.x + _rng.randf_range(-2, 2), 0.05, at.y + _rng.randf_range(-2, 2))
	add_child(n)
	_crowd.append(n)
	var points: Array = []
	for p: Vector2 in route:
		points.append(to_global(Vector3(p.x, 0.05, p.y)))
	_strollers.append([n, points, start, 1 if _rng.randf() < 0.5 else -1, _rng.randf_range(0.0, 6.0)])
