class_name City
extends GreyBoxLevel
## The City (Phase 15), grey-boxed from reference/city_map_rough.jpg (GDD §15.1b): the Statue of
## the King on the roundabout, the shopping block, the Hospital, the guild halls, the Nice and OK
## neighbourhoods, and the shady district behind its wall. Mountain Drive comes in on the west
## road. RegionStreamer builds it as you get close and frees it when you're far away.
##
## Everything is built in the City's own space: +X east, +Z south, the roundabout at the origin,
## the ground at y 0. frame() places that space at the end of the road. The debug-menu places
## and the parked cars don't belong to this node (add_fixed() puts them in the level), so they're
## there even while the City isn't loaded.

## The layout below is written at the map's first size (900 x 700 m); every position is squeezed
## by K, which leaves the buildings their size but brings them closer together.
const K := 0.75
const BOUNDS := Rect2(-352.5, -217.5, 705, 525)  # the first size's edges, times K
const ENTRY := Vector3(-352.5, 0, 126)  # where Mountain Drive arrives
const SKIRT := 110.0  # the plateau and trees reach this far past the edge (not on the west side)
const ROAD_TOP := 0.02
const WALK_TOP := 0.15
const ISLAND_R := 18.0
const RING_R := 32.0

const GRASS := Color(0.36, 0.5, 0.3)
const ASPHALT := Color(0.24, 0.24, 0.27)
const PAVEMENT := Color(0.62, 0.6, 0.58)
const DIRT := Color(0.5, 0.4, 0.28)
const STONE := Color(0.72, 0.72, 0.76)
const DARK_STONE := Color(0.48, 0.47, 0.5)
const PLASTER := Color(0.85, 0.8, 0.68)
const WOOD := Color(0.45, 0.3, 0.18)
const BEAM := Color(0.3, 0.2, 0.12)
const ROOF := Color(0.42, 0.2, 0.16)
const SLATE := Color(0.3, 0.32, 0.38)
const LINE := Color(0.9, 0.9, 0.85)

## Which way a building's front faces (its rot_y).
const FACE_S := 0.0
const FACE_E := PI * 0.5
const FACE_N := PI
const FACE_W := -PI * 0.5

## The roads: [name, centre line (x, z, before K), width, colour]. Use roads() for the real ones.
const ROADS := [
	["West", [Vector2(-470, 168), Vector2(-360, 168), Vector2(-290, 128), Vector2(-200, 70), Vector2(-110, 25), Vector2(-30, 6)], 10.0, ASPHALT],
	["South", [Vector2(0, 30), Vector2(0, 180), Vector2(0, 300), Vector2(-5, 410)], 10.0, ASPHALT],
	["SouthWest", [Vector2(0, 300), Vector2(-200, 312), Vector2(-345, 330), Vector2(-362, 410)], 10.0, ASPHALT],
	["Avenue", [Vector2(0, 180), Vector2(470, 180)], 10.0, ASPHALT],
	["NorthWest", [Vector2(-22, -22), Vector2(-80, -110), Vector2(-110, -185)], 8.0, ASPHALT],
	["NorthEast", [Vector2(22, -22), Vector2(100, -90), Vector2(185, -150)], 8.0, ASPHALT],
	["Top", [Vector2(-110, -185), Vector2(0, -172), Vector2(120, -162), Vector2(185, -150)], 10.0, ASPHALT],
	["Keep", [Vector2(185, -150), Vector2(200, -220), Vector2(205, -290)], 8.0, ASPHALT],
	["East", [Vector2(185, -150), Vector2(232, -85), Vector2(260, -68), Vector2(470, -68)], 8.0, ASPHALT],
	["Cross", [Vector2(232, -85), Vector2(230, 180)], 8.0, ASPHALT],
	["WorkshopLane", [Vector2(-235, 92), Vector2(-235, -20)], 7.0, ASPHALT],
	["KnightLane", [Vector2(-78, -108), Vector2(-152, -110)], 7.0, ASPHALT],
	["LotLane", [Vector2(-75, 232), Vector2(0, 232)], 8.0, ASPHALT],
	["NightclubLane", [Vector2(-30, -200), Vector2(-30, -177)], 8.0, ASPHALT],
	["ShadyGate", [Vector2(230, 60), Vector2(262, 60)], 8.0, DIRT],
	["ShadyMain", [Vector2(262, 60), Vector2(462, 60)], 7.0, DIRT],
	["ShadyAlley", [Vector2(330, -44), Vector2(330, 160)], 5.0, DIRT],
]
## Roads with a dashed centre line.
const DASHED := ["West", "South", "SouthWest", "Avenue", "Top"]
## Roads out of the City that are closed for now (all but the west road): [road, the end it leaves by].
const CLOSED_EXITS := ["South", "SouthWest", "Avenue", "Keep", "East"]

## The Hospital's middle (before K); its front faces west.
const HOSPITAL := Vector2(45, 115)

## The shady district, behind its wall (after K), with one gate on the west side at GATE_Z.
const SHADY := Rect2(187.5, -37.5, 165, 161.25)
const GATE_Z := 45.0
const GATE_W := 12.0

## Debug-menu places: [label, City position (x, z before K), the way you look (x, z)].
const PLACES := [
	["City", Vector3(0, 0.3, 46), Vector2(0, -1)],
	["City Hospital", Vector3(18, 0.3, 115), Vector2(1, 0)],
	["City Inn", Vector3(-110, 0.3, 40), Vector2(0, 1)],
	["Arms Shop", Vector3(-125, 0.3, 115), Vector2(0, -1)],
	["Burgers", Vector3(-176, 0.3, 165), Vector2(-1, 0)],
	["City night shop", Vector3(-176, 0.3, 215), Vector2(-1, 0)],
	["Knight HQ", Vector3(-146, 0.3, -110), Vector2(-1, 0)],
	["Wizard HQ", Vector3(135, 0.3, 210), Vector2(0, 1)],
	["Town Hall", Vector3(128, 0.3, 10), Vector2(1, 0)],
	["Nightclub", Vector3(80, 0.3, -228), Vector2(1, 0)],
	["Shady district", Vector3(240, 0.3, 60), Vector2(1, 0)],
	["Gentleman's Club", Vector3(420, 0.3, 70), Vector2(0, 1)],
	["Shady Inn", Vector3(290, 0.3, 82), Vector2(0, 1)],
	["City gas station", Vector3(-385, 0.3, 152), Vector2(0, -1)],
]
## Parked cars to steal: [name, City position (x, z before K), yaw in City space, paint].
const CARS := [
	["CityCarA", Vector3(-120, 0.6, 175), 0.0, Color(0.7, 0.68, 0.6)],
	["CityCarB", Vector3(-10, 0.6, -228), PI * 0.5, Color(0.12, 0.12, 0.14)],
	["CityCarC", Vector3(14, 0.6, 124), 0.0, Color(0.85, 0.85, 0.88)],
	["CityCarD", Vector3(300, 0.6, 52), PI * 0.5, Color(0.35, 0.3, 0.15)],
]

## True once everything is built.
var ready_to_use := false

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
static var _frame: Transform3D
static var _has_frame := false


# --- Where the City is -----------------------------------------------------------------------------

## A layout point (before K) in City space.
static func at(x: float, z: float) -> Vector2:
	return Vector2(x, z) * K


static func at3(p: Vector3) -> Vector3:
	return Vector3(p.x * K, p.y, p.z * K)


## The roads, squeezed by K: [name, centre line, width, colour].
static func roads() -> Array:
	if _road_cache.is_empty():
		for r: Array in ROADS:
			var pts: Array = []
			for p: Vector2 in r[1]:
				pts.append(p * K)
			_road_cache.append([r[0], pts, r[2], r[3]])
	return _road_cache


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


# --- Building it -------------------------------------------------------------------------------------

## Builds the City. In the background it spreads the work over frames.
func build(background: bool) -> void:
	transform = frame()
	_rng.seed = 1515
	var steps: Array[Callable] = [_ground, _edges, _roads, _roundabout, _entry_gate, _west, _knights,
		_shopping, _south, _east, _north, _shady, _open_spaces, _paths]
	for i in FILL_ROADS.size():
		steps.append(_fill.bind(FILL_ROADS[i]))
	steps.append_array([_trees, _lamps, _people])
	for i in TOWNSFOLK + SHADY_TYPES:
		steps.append(_person.bind(i))
	for step: Callable in steps:
		step.call()
		if background and is_inside_tree():
			await get_tree().process_frame
		if not is_inside_tree():
			return
	ready_to_use = true


func _physics_process(delta: float) -> void:
	if not ready_to_use:
		return
	_stroll_timer -= delta
	if _stroll_timer > 0.0:
		return
	_stroll_timer = 0.5
	for s: Array in _strollers:
		var npc: NPC = s[0]
		if not is_instance_valid(npc) or npc.state != NPC.State.IDLE:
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
	# A plateau at road height: cliffs drop to the floor far below on three sides.
	var floor_y := RoadRegion.FLOOR_Y - frame().origin.y
	var x0 := BOUNDS.position.x
	var x1 := BOUNDS.end.x + SKIRT
	var z0 := BOUNDS.position.y - SKIRT
	var z1 := BOUNDS.end.y + SKIRT
	var ground := _box(Vector3((x0 + x1) * 0.5, floor_y * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, -floor_y, z1 - z0), GRASS)
	ground.name = "Ground"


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


func _roads() -> void:
	for i in roads().size():
		var road: Array = roads()[i]
		var pts: Array = road[1]
		var w: float = road[2]
		var top := ROAD_TOP + i * 0.004
		for k in pts.size() - 1:
			_strip(pts[k], pts[k + 1], w, top, road[3])
		for k in pts.size():
			var p: Vector2 = pts[k]
			if BOUNDS.grow(-1.0).has_point(p):
				_cyl(Vector3(p.x, top - 0.15, p.y), w * 0.5, w * 0.5, 0.3, road[3], null, true, 16)
		if road[3] == ASPHALT and w >= 8.0:
			_pavements(pts, w)
		if road[0] in DASHED:
			_dashes(pts, top)
		if road[0] in CLOSED_EXITS:
			_barrier(pts[pts.size() - 2], pts[pts.size() - 1], w)


## Pavement along both sides of a road (just paint on the grass: no kerb to catch the car).
func _pavements(pts: Array, w: float) -> void:
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var d := b - a
		var n := Vector2(-d.y, d.x).normalized() * (w * 0.5 + 1.6)
		for side: float in [-1.0, 1.0]:
			var mid := (a + b) * 0.5 + n * side
			_deco(Vector3(mid.x, 0.012, mid.y), Vector3(3.2, 0.02, d.length() + 3.0), PAVEMENT, null).rotation.y = atan2(d.x, d.y)


## A straight piece of road from a to b (City x, z), its top at `top`.
func _strip(a: Vector2, b: Vector2, width: float, top: float, color: Color) -> void:
	var d := b - a
	var mid := (a + b) * 0.5
	_box(Vector3(mid.x, top - 0.15, mid.y), Vector3(width, 0.3, d.length()), color, null, atan2(d.x, d.y))


func _dashes(pts: Array, top: float) -> void:
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var d := b - a
		var n := int(d.length() / 12.0)
		for j in range(1, n):
			var p := a + d * (float(j) / n)
			if p.length() < RING_R + 4.0:
				continue
			_deco(Vector3(p.x, top + 0.006, p.y), Vector3(0.15, 0.01, 2.5), LINE, null, false).rotation.y = atan2(d.x, d.y)


## A "Road closed" barrier near the end b of the road a -> b, where it leaves the City.
func _barrier(a: Vector2, b: Vector2, width: float) -> void:
	var d := (b - a).normalized()
	var at := b - d * 12.0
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


## The ring road and the Statue of the King.
func _roundabout() -> void:
	_cyl(Vector3(0, ROAD_TOP + 0.08 - 0.15, 0), RING_R, RING_R, 0.3, ASPHALT, null, true, 40)
	_cyl(Vector3(0, 0.2, 0), ISLAND_R + 0.4, ISLAND_R + 0.4, 0.4, STONE, null, true, 40)
	_cyl(Vector3(0, 0.25, 0), ISLAND_R, ISLAND_R, 0.42, GRASS.lightened(0.05), null, false, 40)
	for i in 32:
		var a := i * TAU / 32.0
		var p := Vector3(sin(a), 0, cos(a)) * 25.0
		_deco(Vector3(p.x, ROAD_TOP + 0.1, p.z), Vector3(0.15, 0.01, 2.2), LINE, null, false).rotation.y = a + PI * 0.5
	# The King: a big stone figure on a plinth, crowned, sword point-down, facing south.
	var k := Node3D.new()
	k.name = "StatueOfTheKing"
	add_child(k)
	_box(Vector3(0, 1.5, 0), Vector3(6, 2.6, 6), DARK_STONE, k)
	_box(Vector3(0, 3.0, 0), Vector3(4.5, 0.4, 4.5), STONE, k)
	var gold := Color(0.85, 0.7, 0.25)
	_cyl(Vector3(0, 5.4, 0), 0.9, 1.8, 4.4, STONE, k)  # robe
	_cyl(Vector3(0, 8.4, 0), 1.0, 1.0, 1.6, STONE, k)  # chest
	_cyl(Vector3(0, 9.8, 0), 0.6, 0.65, 1.2, STONE, k)  # head
	_cyl(Vector3(0, 10.6, 0), 0.75, 0.7, 0.5, gold, k, false, 10)  # crown
	_cyl(Vector3(0, 7.0, 1.3), 0.12, 0.12, 3.6, STONE.lightened(0.2), k)  # sword
	_box(Vector3(0, 8.7, 1.3), Vector3(1.4, 0.25, 0.25), gold, k)  # hilt
	_sign("The King", Vector3(0, 1.8, 3.02), k, 90)
	for a: float in [0.0, PI * 0.5, PI, PI * 1.5]:  # banners on poles around the island
		var p := Vector3(sin(a + PI * 0.25), 0, cos(a + PI * 0.25)) * 14.0
		_cyl(p + Vector3(0, 4.0, 0), 0.1, 0.1, 8.0, WOOD, null, true)
		_deco(p + Vector3(0, 6.2, 0) + Vector3(cos(a + PI * 0.25), 0, -sin(a + PI * 0.25)) * 0.9, Vector3(1.6, 2.6, 0.05), Color(0.6, 0.12, 0.15), null, false).rotation.y = a + PI * 0.25


## Stone towers either side of the west road where you arrive, with a banner across.
func _entry_gate() -> void:
	for side: float in [-1.0, 1.0]:
		var at := Vector3(ENTRY.x + 14.0, 0, ENTRY.z + side * 9.0)
		_box(at + Vector3(0, 6, 0), Vector3(5, 12, 5), DARK_STONE)
		for c: Vector2 in [Vector2(-2, -2), Vector2(2, -2), Vector2(-2, 2), Vector2(2, 2)]:
			_deco(at + Vector3(c.x, 12.5, c.y), Vector3(1, 1, 1), DARK_STONE)
	_deco(Vector3(ENTRY.x + 14.0, 10.5, ENTRY.z), Vector3(1.0, 1.4, 13), Color(0.6, 0.12, 0.15), null, false)
	var l := _sign("City", Vector3(ENTRY.x + 13.4, 10.5, ENTRY.z), null, 130, Color(1, 0.9, 0.6))
	l.rotation.y = -PI * 0.5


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
		_sign(label, Vector3(0, minf(height - 0.6, 3.6), front + 0.02), b, 110 if size.x > 12.0 else 80, sign_color)
	if not walk_in:
		_deco(Vector3(0, 1.3, front + 0.04), Vector3(1.8, 2.6, 0.08), WOOD.darkened(0.25), b)
	if wall == PLASTER or wall == PLASTER.darkened(0.15):
		for x: float in [-size.x * 0.5 + 0.2, size.x * 0.5 - 0.2]:
			_deco(Vector3(x, height * 0.5, front + 0.06), Vector3(0.4, height, 0.12), BEAM, b)
		_deco(Vector3(0, height * 0.55, front + 0.06), Vector3(size.x, 0.3, 0.12), BEAM, b)
	# A paved patch in front of the door.
	_box(Vector3(0, WALK_TOP - 0.15 - 0.03, front + 2.5), Vector3(minf(size.x, 8.0), 0.3, 5.0), PAVEMENT, b)
	return b


## A house: a closed front with a pitched roof (two slanted slabs).
func _house(center: Vector2, size: Vector2, height: float, wall: Color, rot_y: float) -> Node3D:
	center *= K
	_doors.append([center + Vector2(sin(rot_y), cos(rot_y)) * (size.y * 0.5), Vector2(sin(rot_y), cos(rot_y))])
	var b := _building("House%d" % get_child_count(), Vector3(center.x, 0, center.y), size, height, wall, ROOF, rot_y, 0.0, 0.0)
	_take(center, size, rot_y, 3.0)
	_deco(Vector3(0, 1.3, size.y * 0.5 + 0.04), Vector3(1.4, 2.6, 0.08), WOOD.darkened(0.25), b)
	for x: float in [-size.x * 0.25, size.x * 0.25]:
		_deco(Vector3(x, height * 0.6, size.y * 0.5 + 0.04), Vector3(1.2, 1.2, 0.06), Color(0.55, 0.7, 0.85), b, false)
	var rise := size.x * 0.3
	var slope := atan2(rise, size.x * 0.5)
	for side: float in [-1.0, 1.0]:
		var slab := _deco(Vector3(side * size.x * 0.25, height + 0.3 + rise * 0.5, 0), Vector3(size.x * 0.5 / cos(slope) + 0.4, 0.25, size.y + 0.6), ROOF, b)
		slab.rotation.z = -side * slope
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
func _lot(x0: float, x1: float, z0: float, z1: float, color: Color = ASPHALT, lines: bool = true) -> void:
	x0 *= K
	x1 *= K
	z0 *= K
	z1 *= K
	_lots.append(Rect2(x0, z0, x1 - x0, z1 - z0))
	_taken.append(Rect2(x0 - 3.0, z0 - 3.0, x1 - x0 + 6.0, z1 - z0 + 6.0))
	var top := ROAD_TOP + 0.08
	_box(Vector3((x0 + x1) * 0.5, top - 0.15, (z0 + z1) * 0.5), Vector3(x1 - x0, 0.3, z1 - z0), color)
	if lines and color == ASPHALT:
		var x := x0 + 4.0
		while x < x1 - 2.0:
			for z: float in [z0 + 3.0, z1 - 3.0]:
				_deco(Vector3(x, top + 0.006, z), Vector3(0.12, 0.01, 5.0), LINE, null, false)
			x += 3.0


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
	_sign("Shop", Vector3(0, 2.6, 3.52), shop, 90)
	_counter("res://data/shops/gas_station.tres", Vector3(0, WALK_TOP, -1.8), Color(0.85, 0.25, 0.2), shop)


# --- The districts ---------------------------------------------------------------------------------

## West: the Inn, the OK neighbourhoods, the Workshop and the gas station on the road in.
func _west() -> void:
	_gas_station(Vector2(-385, 128), FACE_S)
	# The Inn, at the roundabout end of the west road (walk in: the bar, and a room to rent).
	var size := Vector2(22, 16)
	var inn := _shop("Inn", "Inn", Vector2(-110, 55), size, 7.0, PLASTER, ROOF, FACE_N, true)
	_counter("res://data/shops/inn_bar.tres", Vector3(-5, WALK_TOP, -5.5), WOOD, inn, 0.0, false)
	for t: Vector3 in [Vector3(3, 0, 2), Vector3(7, 0, -3), Vector3(-4, 0, 3)]:
		_table(t + Vector3(0, WALK_TOP, 0), inn)
	_box(Vector3(5.5, WALK_TOP + 1.5, -4.0), Vector3(0.2, 3.0, 8.0), PLASTER.darkened(0.1), inn)  # the room's wall
	var bed := _bed(Vector3(8.5, WALK_TOP, -5.5), inn)
	bed.name = "InnBed"
	# The OK neighbourhood along the west road (south side) and round the Workshop.
	for x: float in [-320.0, -296.0, -272.0, -248.0, -224.0, -200.0, -176.0]:
		var z := (_road_z_at("West", x * K) + 20.0) / K  # 20 m off the road, once squeezed
		_house(Vector2(x, z), Vector2(10, 8), 4.0, [PLASTER, Color(0.75, 0.7, 0.62), Color(0.7, 0.62, 0.55)][int(x) % 3], FACE_N)
	for z: float in [12.0, 34.0, 56.0]:
		_house(Vector2(-252, z), Vector2(9, 8), 4.0, Color(0.75, 0.7, 0.62), FACE_E)
		_house(Vector2(-218, z), Vector2(9, 8), 4.0, PLASTER, FACE_W)
	# The Workshop (the Car Workshop), at the top of its lane.
	var ws := _shop("Workshop", "Workshop", Vector2(-235, -34), Vector2(28, 16), 6.0, Color(0.55, 0.55, 0.58), SLATE, FACE_S, false)
	_deco(Vector3(-6, 2.0, 8.05), Vector3(8, 4, 0.1), Color(0.4, 0.42, 0.45), ws)  # the big garage door
	_lot(-252, -218, -24, -10, ASPHALT, false)


## North-west: Knight HQ (walk in), the sparring field and the Park with its two ponds.
func _knights() -> void:
	var size := Vector2(36, 50)
	var hq := _shop("KnightHQ", "Knight HQ", Vector2(-180, -110), size, 10.0, DARK_STONE, SLATE, FACE_E, true, Color(0.9, 0.85, 0.75))
	# Shut from beat 10 on ("temporarily closed"), with a sign on the door.
	_venue_door(hq, "knight_hq", size)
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
	var dummies := 0
	for p: Vector3 in [Vector3(-8, 0, -14), Vector3(0, 0, -14), Vector3(8, 0, -14)]:
		var dummy: StaticBody3D = load("res://scripts/world/training_dummy.gd").new()
		dummy.name = "TrainingDummy%d" % dummies
		dummy.position = p + Vector3(0, WALK_TOP, 0)
		hq.add_child(dummy)
		dummies += 1
	for x: float in [-10.0, 10.0]:
		_box(Vector3(x, WALK_TOP + 0.45, 14), Vector3(6, 0.9, 1.0), WOOD, hq)  # benches
	# The sparring field: a fenced dirt square.
	var c := at(-262, -152)
	_deco(Vector3(c.x, 0.01, c.y), Vector3(46, 0.02, 36), DIRT, null, false)
	for edge: Array in [[Vector3(0, 0, -18), 46.0, 0.0], [Vector3(0, 0, 18), 46.0, 0.0], [Vector3(-23, 0, 0), 36.0, PI * 0.5], [Vector3(23, 0, 6), 24.0, PI * 0.5]]:
		_box(Vector3(c.x, 0.55, c.y) + edge[0], Vector3(edge[1], 0.12, 0.12), WOOD, null, edge[2])
	# The Park: grass, two ponds, oaks and benches.
	for pond: Vector3 in [at3(Vector3(-378, 0, -158)), at3(Vector3(-392, 0, -68))]:
		_cyl(pond + Vector3(0, 0.03, 0), 22.0, 22.0, 0.06, Color(0.3, 0.5, 0.75), null, false, 28)
		_cyl(pond + Vector3(0, 0.02, 0), 23.5, 23.5, 0.05, DIRT.lightened(0.2), null, false, 28)
	for i in 50:
		var p := at(_rng.randf_range(-450, -305), _rng.randf_range(-200, -30))
		if p.distance_to(at(-378, -158)) > 26.0 and p.distance_to(at(-392, -68)) > 26.0:
			_oaks.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.9, 1.4)), Vector3(p.x, 0, p.y)))
	for b: Vector3 in [at3(Vector3(-350, 0, -158)), at3(Vector3(-365, 0, -68)), at3(Vector3(-395, 0, -113))]:
		_box(b + Vector3(0, 0.45, 0), Vector3(1.8, 0.1, 0.5), WOOD)


## South-west: the shopping block round its big parking lot.
func _shopping() -> void:
	_lot(-165, -75, 125, 245)
	# The Arms Shop, with its gun range inside (walk in).
	var size := Vector2(40, 16)
	var arms := _shop("ArmsShop", "Arms Shop", Vector2(-125, 98), size, 6.0, DARK_STONE, SLATE, FACE_S, true)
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
	_shop("ClothesShop", "Clothes", Vector2(-45, 125), Vector2(26, 20), 5.0, PLASTER, ROOF, FACE_W, false)
	# Burgers: a MagicBurger (walk in).
	var burgers := _shop("Burgers", "MagicBurger", Vector2(-195, 165), Vector2(14, 20), 4.5, Color(0.85, 0.75, 0.35), Color(0.75, 0.2, 0.12), FACE_E, true, Color(1.0, 0.85, 0.3))
	_counter("res://data/shops/magicburger.tres", Vector3(0, WALK_TOP, -5.5), Color(0.75, 0.3, 0.15), burgers, 0.0, false)
	for x: float in [-3.5, 3.5]:
		_table(Vector3(x, WALK_TOP, 2.5), burgers, Color(0.8, 0.25, 0.2))
	# The night shop: a MysticalEast (walk in).
	var ns := _shop("NightShop", "MysticalEast", Vector2(-195, 215), Vector2(12, 10), 3.8, Color(0.35, 0.25, 0.5), Color(0.2, 0.15, 0.3), FACE_E, true, Color(0.75, 0.6, 1.0))
	_counter("res://data/shops/mysticaleast.tres", Vector3(0, WALK_TOP, -2.0), Color(0.35, 0.2, 0.55), ns, 0.0, false)
	# The Armour Shop (a front for now).
	_shop("ArmourShop", "Armour", Vector2(-120, 272), Vector2(26, 12), 5.0, DARK_STONE, SLATE, FACE_N, false)


## South: the Hospital (walk in), Camelot Cuts, the Job Center, the Potion Seller and Wizard HQ.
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
	_deco(Vector3(0, 6.6, size.y * 0.5 + 0.05), Vector3(1.0, 3.0, 0.1), Color(0.9, 0.2, 0.2), h, false)  # the red cross
	_deco(Vector3(0, 6.6, size.y * 0.5 + 0.05), Vector3(3.0, 1.0, 0.1), Color(0.9, 0.2, 0.2), h, false)
	_lot(5, 27, 100, 132)
	_shop("CamelotCuts", "Camelot Cuts", Vector2(105, 92), Vector2(18, 14), 4.5, PLASTER, ROOF, FACE_N, false)
	_shop("CityJobCenter", "Job Center", Vector2(105, 145), Vector2(22, 14), 4.5, Color(0.6, 0.65, 0.7), Color(0.3, 0.35, 0.4), FACE_S, false)
	_shop("PotionSeller", "Potions", Vector2(55, 225), Vector2(20, 16), 5.0, Color(0.45, 0.6, 0.5), ROOF, FACE_N, false, Color(0.6, 1.0, 0.7))
	# Wizard HQ (walk in): a hall with a tall tower.
	var wsize := Vector2(30, 30)
	var w := _shop("WizardHQ", "Wizard HQ", Vector2(135, 235), wsize, 9.0, Color(0.35, 0.3, 0.55), Color(0.2, 0.18, 0.4), FACE_N, true, Color(0.75, 0.65, 1.0))
	_cyl(Vector3(-11, 14.0, -11), 6.0, 6.5, 28.0, Color(0.35, 0.3, 0.55), w, true, 14)
	_cyl(Vector3(-11, 31.0, -11), 0.0, 7.0, 6.0, Color(0.2, 0.18, 0.4), w, false, 14)
	for x: float in [-10.0, 10.0]:  # bookshelves
		_box(Vector3(x, WALK_TOP + 1.5, -13.5), Vector3(7, 3.0, 1.0), WOOD.darkened(0.2), w)
	_cyl(Vector3(0, WALK_TOP + 0.6, -6), 0.6, 0.8, 1.2, STONE, w, true)  # the pedestal and its orb
	_cyl(Vector3(0, WALK_TOP + 1.6, -6), 0.5, 0.5, 0.8, Color(0.5, 0.75, 1.0), w)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, WALK_TOP + 2.0, -6)
	glow.light_color = Color(0.5, 0.7, 1.0)
	glow.omni_range = 8.0
	w.add_child(glow)


## East: the Town Hall by the roundabout, the Greedy Goblin, the graveyard, a night shop and a
## gas station.
func _east() -> void:
	var th := _shop("TownHall", "Town Hall", Vector2(160, 10), Vector2(60, 44), 12.0, STONE, SLATE, FACE_W, false, Color(1, 0.9, 0.6))
	for x: float in [-18.0, -9.0, 9.0, 18.0]:  # columns along the front
		_cyl(Vector3(x, 5.0, 24.0), 0.8, 0.9, 10.0, STONE.lightened(0.1), th, true)
	_box(Vector3(0, 10.4, 24.0), Vector3(42, 0.8, 3.0), STONE, th)
	_box(Vector3(0, 0.15, 25.5), Vector3(44, 0.3, 4.0), STONE.darkened(0.1), th)  # the steps
	_cyl(Vector3(0, 16.0, 0), 4.0, 4.0, 8.0, STONE, th, false, 12)  # clock tower
	_cyl(Vector3(0, 21.5, 0), 0.0, 4.8, 3.0, SLATE, th, false, 12)
	_shop("GreedyGoblin", "Greedy Goblin", Vector2(165, -80), Vector2(22, 16), 5.5, Color(0.4, 0.55, 0.3), ROOF, FACE_W, false, Color(0.6, 1.0, 0.4))
	_shop("NightShopEast", "MysticalEast", Vector2(325, -98), Vector2(14, 10), 3.8, Color(0.35, 0.25, 0.5), Color(0.2, 0.15, 0.3), FACE_S, false, Color(0.75, 0.6, 1.0))
	_gas_station(Vector2(405, -100), FACE_S)
	# The graveyard: a fence, rows of headstones and a crypt.
	var g := Rect2(at(285, -195), Vector2(150, 64) * K)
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
	_shop("Crypt", "", Vector2(g.get_center().x, g.position.y + 12.0) / K, Vector2(8, 8), 4.0, DARK_STONE, SLATE, FACE_S, false)


## North: the Nice Neighbourhood between the north roads, and the Nightclub with its parking lot.
func _north() -> void:
	var colors := [PLASTER, Color(0.85, 0.75, 0.65), Color(0.75, 0.8, 0.85), Color(0.9, 0.85, 0.75), PLASTER.darkened(0.1), Color(0.8, 0.72, 0.8)]
	var spots := [[Vector2(-40, -80), FACE_E], [Vector2(5, -70), FACE_S], [Vector2(40, -100), FACE_W],
		[Vector2(-50, -135), FACE_E], [Vector2(-5, -128), FACE_N], [Vector2(45, -142), FACE_N]]
	for i in spots.size():
		var h := _house(spots[i][0], Vector2(16, 14), 7.0, colors[i], spots[i][1])
		_box(Vector3(0, 0.5, 13.0), Vector3(20, 1.0, 0.4), Color(0.25, 0.4, 0.2), h)  # a hedge out front
	for i in 18:
		var p := Vector2(_rng.randf_range(-60, 60), _rng.randf_range(-155, -55))
		var clear := true
		for s: Array in spots:
			if p.distance_to(s[0]) < 15.0:
				clear = false
		if clear:
			_oaks.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(p.x * K, 0, p.y * K)))
	# The Nightclub (opens at night; a front for now) and its lot.
	var club := _shop("Nightclub", "Nightclub", Vector2(110, -228), Vector2(28, 40), 9.0, Color(0.15, 0.12, 0.2), Color(0.1, 0.08, 0.12), FACE_W, false, Color(1.0, 0.4, 0.9))
	var neon := OmniLight3D.new()
	neon.position = Vector3(0, 7.0, 22)
	neon.light_color = Color(1.0, 0.3, 0.85)
	neon.omni_range = 14.0
	club.add_child(neon)
	_lot(-100, 40, -262, -200)


## The shady district behind its wall: beat-down and squatter houses, the illegal jobs center,
## Strange Potions, the Shady Inn (walk in), a night shop and the Gentleman's Club (walk in).
func _shady() -> void:
	var r := SHADY
	_deco(Vector3(r.get_center().x, 0.01, r.get_center().y), Vector3(r.size.x, 0.02, r.size.y), Color(0.4, 0.38, 0.3), null, false)
	# The wall: west side (with the one gate), north and south sides. 5 m of dark stone.
	var wall := DARK_STONE.darkened(0.2)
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
	# Beat-down houses along the north side, squatter shacks along the south.
	var shabby := [Color(0.5, 0.45, 0.4), Color(0.45, 0.42, 0.38), Color(0.55, 0.48, 0.38)]
	for x: float in [270.0, 290.0, 352.0, 372.0, 392.0, 412.0, 432.0, 452.0]:
		_house(Vector2(x, -32), Vector2(12, 9), 4.0, shabby[int(x) % 3], FACE_S)
	for x: float in [270.0, 284.0, 352.0, 366.0, 380.0, 444.0, 456.0]:
		var shack := _house(Vector2(x, 150), Vector2(8, 6), 3.0, shabby[int(x) % 3].darkened(0.15), FACE_N)
		shack.rotation.y += _rng.randf_range(-0.12, 0.12)
	_shop("IllegalJobs", "Jobs", Vector2(300, 20), Vector2(18, 12), 4.5, Color(0.42, 0.4, 0.36), SLATE, FACE_S, false)
	_shop("StrangePotions", "Strange Potions", Vector2(368, 28), Vector2(14, 10), 4.5, Color(0.3, 0.25, 0.32), Color(0.18, 0.12, 0.2), FACE_S, false, Color(0.7, 1.0, 0.5))
	# The Shady Inn (walk in): a grubby bar and two beds you can't use yet.
	var inn := _shop("ShadyInn", "Shady Inn", Vector2(290, 100), Vector2(22, 16), 6.0, Color(0.48, 0.42, 0.34), ROOF.darkened(0.3), FACE_N, true)
	_counter("res://data/shops/shady_inn_bar.tres", Vector3(-5, WALK_TOP, -5.5), WOOD.darkened(0.3), inn, 0.0, false)
	_table(Vector3(3, WALK_TOP, 2), inn, WOOD.darkened(0.3))
	for x: float in [6.5, 9.0]:
		_cot(Vector3(x, WALK_TOP, -5.5), inn, Color(0.6, 0.58, 0.5))
	# A night shop.
	var ns := _shop("ShadyNightShop", "MysticalEast", Vector2(355, 98), Vector2(12, 10), 3.8, Color(0.3, 0.22, 0.4), Color(0.2, 0.15, 0.3), FACE_N, true, Color(0.75, 0.6, 1.0))
	_counter("res://data/shops/mysticaleast.tres", Vector3(0, WALK_TOP, -2.0), Color(0.35, 0.2, 0.55), ns, 0.0, false)
	# The Gentleman's Club (walk in, opens at night): a stage with two poles, a bar and sofas.
	var size := Vector2(30, 24)
	var club := _shop("GentlemansClub", "Gentleman's Club", Vector2(420, 90), size, 7.0, Color(0.2, 0.1, 0.15), Color(0.12, 0.06, 0.1), FACE_N, true, Color(1.0, 0.35, 0.6))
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


func _dancer(i: int) -> Dancer:
	var spec: Array = DANCERS[i]
	var d := Dancer.new()
	d.npc_id = "dancer_" + String(spec[0]).to_lower()
	d.name = "Dancer" + String(spec[0])
	d.display_name = spec[0]
	d.look = Looks.from_choice(spec[1])
	d.body_color = spec[2]
	d.legs_color = spec[3]
	d.tip_lines.assign(spec[4])
	d.add_to_group("dancers")
	return d


# --- Filling the streets ------------------------------------------------------------------------------

## Roads lined with ordinary buildings (houses, small shops) wherever there's room.
const FILL_ROADS := ["West", "South", "SouthWest", "Avenue", "NorthWest", "NorthEast", "Top", "Keep", "East", "Cross", "WorkshopLane", "LotLane"]
const SMALL_SHOPS := ["Bakery", "Cobbler", "Candles", "Tailor", "Smithy", "Pawn Shop", "Butcher", "Books", "Herbs", "Pies", "Hats", "Lutes"]


## Marks a building's ground as taken (its box turned by rot_y, grown by margin).
func _take(center: Vector2, size: Vector2, rot_y: float, margin: float) -> void:
	var c := absf(cos(rot_y))
	var s := absf(sin(rot_y))
	var half := Vector2(size.x * c + size.y * s, size.x * s + size.y * c) * 0.5 + Vector2(margin, margin)
	_taken.append(Rect2(center - half, half * 2.0))


## Places that stay open: the Park, the sparring field, the graveyard, the Nice Neighbourhood's
## gardens, the roundabout, the City gate and the shady district (it has its own buildings).
func _open_spaces() -> void:
	for r: Rect2 in [Rect2(-460, -210, 170, 190), Rect2(-290, -175, 60, 50), Rect2(280, -200, 160, 76),
			Rect2(-75, -165, 150, 120), Rect2(-470, 130, 60, 76)]:
		_taken.append(Rect2(r.position * K, r.size * K))
	_taken.append(Rect2(-RING_R - 8.0, -RING_R - 8.0, RING_R * 2.0 + 16.0, RING_R * 2.0 + 16.0))
	_taken.append(SHADY.grow(6.0))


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
		var mid := (p + best) * 0.5
		var along := best - p
		_deco(Vector3(mid.x, 0.01, mid.y), Vector3(2.4, 0.02, along.length() + 1.0), DIRT, null).rotation.y = atan2(along.x, along.y)
		_taken.append(_footprint(mid, Vector2(2.4, along.length()), atan2(along.x, along.y), 0.6))


const PATH_MAX := 45.0


## Lines both sides of a road with buildings facing it, where there's room.
func _fill(road_name: String) -> void:
	for road: Array in roads():
		if road[0] != road_name:
			continue
		var pts: Array = road[1]
		var w: float = road[2]
		var rows := 2 if w >= 8.0 else 1
		for k in pts.size() - 1:
			var a: Vector2 = pts[k]
			var b: Vector2 = pts[k + 1]
			var d := (b - a).normalized()
			var placed: Array[Rect2] = []
			for side: float in [-1.0, 1.0]:
				var n := Vector2(-d.y, d.x) * side
				for row in rows:
					# A terrace: buildings side by side along the road, a small gap between. The second
					# row stands behind the first, across a dirt lane it faces.
					var back := w * 0.5 + 3.4 + row * (ROW_DEPTH + LANE_W)
					var lane_from := INF
					var lane_to := -INF
					var t := 6.0
					while t < a.distance_to(b) - 6.0:
						var size := Vector2(_rng.randf_range(8.0, 13.0), _rng.randf_range(9.0, ROW_DEPTH))
						var c := a + d * (t + size.x * 0.5) + n * (back + size.y * 0.5)
						var rot := atan2(-n.x, -n.y)
						# The second row needs its lane clear too.
						var check_c := c - n * (LANE_W * 0.5 * row)
						var check_size := size + Vector2(0, LANE_W * row)
						var foot := _footprint(check_c, check_size, rot, 0.4)
						if _clear(foot, c, size.y * 0.5 + 0.5, road_name):
							_block(c, size, rot, row == 0)
							placed.append(_footprint(c, size, rot, 0.4))
							lane_from = minf(lane_from, t)
							lane_to = maxf(lane_to, t + size.x)
						t += size.x + _rng.randf_range(0.3, 1.5)
					if row == 1 and lane_to > lane_from:
						var mid := a + d * (lane_from + lane_to) * 0.5 + n * (back - LANE_W * 0.5)
						_deco(Vector3(mid.x, 0.011, mid.y), Vector3(LANE_W - 1.0, 0.02, lane_to - lane_from + 2.0), DIRT, null).rotation.y = atan2(d.x, d.y)
						placed.append(_footprint(mid, Vector2(lane_to - lane_from + 2.0, LANE_W), atan2(-n.x, -n.y), 0.0))
			_taken.append_array(placed)


const ROW_DEPTH := 12.0
const LANE_W := 6.0


## The ground a building covers (its box turned by rot_y), grown by margin.
func _footprint(center: Vector2, size: Vector2, rot_y: float, margin: float) -> Rect2:
	var c := absf(cos(rot_y))
	var s := absf(sin(rot_y))
	var half := Vector2(size.x * c + size.y * s, size.x * s + size.y * c) * 0.5 + Vector2(margin, margin)
	return Rect2(center - half, half * 2.0)


## Is there room for a building here: inside the edges, off everything taken and clear of the roads?
func _clear(foot: Rect2, center: Vector2, half_depth: float, own_road: String) -> bool:
	if not BOUNDS.grow(-24.0).encloses(foot):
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


## A plain building facing local +Z: one solid block, a roof, a door and windows (the small
## details aren't drawn from far away). Some are small shops with a sign.
func _block(center: Vector2, size: Vector2, rot_y: float, detailed: bool = true) -> void:
	var n := Node3D.new()
	n.name = "Building%d" % get_child_count()
	n.position = Vector3(center.x, 0, center.y)
	n.rotation.y = rot_y
	add_child(n)
	var floors := _rng.randi_range(1, 3)
	var h := 3.2 * floors + 0.6
	var stone := _rng.randf() < 0.35
	var wall: Color = (STONE.darkened(_rng.randf_range(0.0, 0.3)) if stone else
		[PLASTER, Color(0.82, 0.74, 0.6), Color(0.78, 0.7, 0.62), Color(0.88, 0.82, 0.7), Color(0.75, 0.72, 0.68)][_rng.randi() % 5])
	_box(Vector3(0, h * 0.5, 0), Vector3(size.x, h, size.y), wall, n)
	var front := size.y * 0.5 + 0.04
	var far := 180.0 if detailed else 90.0
	if _rng.randf() < 0.6:  # a pitched roof
		var rise := size.x * 0.28
		var slope := atan2(rise, size.x * 0.5)
		for s: float in [-1.0, 1.0]:
			var slab := _deco(Vector3(s * size.x * 0.25, h + rise * 0.5, 0), Vector3(size.x * 0.5 / cos(slope) + 0.4, 0.25, size.y + 0.5), [ROOF, SLATE, ROOF.darkened(0.2)][_rng.randi() % 3], n)
			slab.rotation.z = -s * slope
	else:  # a flat roof with battlements
		_deco(Vector3(0, h + 0.15, 0), Vector3(size.x + 0.3, 0.3, size.y + 0.3), wall.darkened(0.2), n)
		var x := -size.x * 0.5 + 0.5
		while x < size.x * 0.5:
			_deco(Vector3(x, h + 0.65, front - 0.3), Vector3(0.8, 0.7, 0.5), wall.darkened(0.2), n).visibility_range_end = far
			x += 1.8
	var door := _deco(Vector3(_rng.randf_range(-size.x * 0.25, size.x * 0.25), 1.2, front), Vector3(1.3, 2.4, 0.08), WOOD.darkened(0.25), n)
	door.visibility_range_end = far
	for f in floors:
		for x: float in [-size.x * 0.33, size.x * 0.33]:
			if f == 0 and absf(x - door.position.x) < 1.6:
				continue
			_deco(Vector3(x, 1.7 + f * 3.2, front), Vector3(1.1, 1.2, 0.06), Color(0.5, 0.62, 0.75), n, false).visibility_range_end = far
	if not stone:
		for x: float in [-size.x * 0.5 + 0.15, size.x * 0.5 - 0.15]:
			_deco(Vector3(x, h * 0.5, front + 0.02), Vector3(0.3, h, 0.1), BEAM, n).visibility_range_end = far
	if _rng.randf() < 0.3:
		var l := _sign(SMALL_SHOPS[_rng.randi() % SMALL_SHOPS.size()], Vector3(0, 3.0, front + 0.06), n, 72)
		l.visibility_range_end = far


# --- Trees, lamps and people -----------------------------------------------------------------------

## Pines all round the outside of the City (they hide the edge walls), oaks in the park and gardens.
func _trees() -> void:
	var outer := Rect2(BOUNDS.position + Vector2(0, -50), BOUNDS.size + Vector2(50, 100))
	var x := outer.position.x
	while x < outer.end.x:
		var z := outer.position.y
		while z < outer.end.y:
			var p := Vector2(x + _rng.randf_range(-3, 3), z + _rng.randf_range(-3, 3))
			if not BOUNDS.grow(2.0).has_point(p) and _rng.randf() < 0.8 and absf(p.x - BOUNDS.position.x) > 4.0:
				_pines.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(1.0, 1.8)), Vector3(p.x, 0, p.y)))
			z += 8.0
		x += 8.0
	_plant(_pines, true, Color(0, 0, 0, 0), false)  # outside the walls: no need to bump into them
	_plant(_oaks, false)


## Street lamps along the main roads, about every 50 m, alternating sides.
func _lamps() -> void:
	var n := 0
	for road: Array in roads():
		if road[3] != ASPHALT or float(road[2]) < 8.0:
			continue
		var pts: Array = road[1]
		var flip := 1.0
		for k in pts.size() - 1:
			var a: Vector2 = pts[k]
			var b: Vector2 = pts[k + 1]
			var d := (b - a).normalized()
			var side := Vector2(-d.y, d.x) * (float(road[2]) * 0.5 + 1.4)
			var t := 20.0
			while t < a.distance_to(b) - 10.0:
				var p := a + d * t + side * flip
				if p.length() > RING_R + 6.0 and BOUNDS.grow(-6.0).has_point(p):
					var lamp := StreetLamp.new()
					lamp.name = "Lamp%d" % n
					lamp.position = Vector3(p.x, 0, p.y)
					add_child(lamp)
					n += 1
				flip = -flip
				t += 50.0


## How many people walk about: townsfolk on the main streets, shady types behind the wall.
const TOWNSFOLK := 22
const SHADY_TYPES := 8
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
		ring.append(Vector2(sin(a), cos(a)) * (RING_R + 4.0))
	ring.append(ring[0])
	routes.append(ring)
	routes.append(_beside("West", 7.5, 1.0))
	routes.append(_beside("West", 7.5, -1.0))
	routes.append(_beside("South", 7.5, 1.0))
	routes.append(_beside("Avenue", 7.5, -1.0))
	routes.append(_beside("Top", 7.5, 1.0))
	routes.append([at(-160, 130), at(-80, 130), at(-80, 240), at(-160, 240), at(-160, 130)])  # the lot
	# Behind the wall.
	var shady_routes := [
		[at(268, 66), at(320, 66), at(400, 66), at(455, 66)],
		[at(336, -20), at(336, 40), at(336, 100), at(336, 140)],
	]
	routes.append_array(shady_routes)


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
	var points: Array = []
	for p: Vector2 in route:
		points.append(to_global(Vector3(p.x, 0.05, p.y)))
	_strollers.append([n, points, start, 1 if _rng.randf() < 0.5 else -1, _rng.randf_range(0.0, 6.0)])


## The z of a road's centre line at x (for lining things up along it).
func _road_z_at(road_name: String, x: float) -> float:
	for road: Array in roads():
		if road[0] != road_name:
			continue
		var pts: Array = road[1]
		for k in pts.size() - 1:
			var a: Vector2 = pts[k]
			var b: Vector2 = pts[k + 1]
			if (x - a.x) * (x - b.x) <= 0.0 and absf(b.x - a.x) > 0.01:
				return lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
	return 0.0
