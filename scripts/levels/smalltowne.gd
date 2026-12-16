class_name Smalltowne
extends GreyBoxLevel
## Smalltowne, the starter town (grey-box). Built from code around a roundabout.
## North is -Z, east is +X. Compass angles: 0 = north, 90 = east, 180 = south, 270 = west.
##
## Layout (see docs/reference/smalltowne_sketch.jpg):
##   centre      roundabout with the fountain and the wizard statue
##   north       MagicBurger, terrace, drive-through lane around it
##   north-east  road to the Job Center; a dirt path on east to the horse breeder
##   east        the Tavern (bar downstairs, rooms upstairs)
##   west        MysticalEast (24/7 nightshop)
##   south-west  the park; the main road out (closed for now)
##   south       forest path to the starting hill
##   north-west  road past Globby's workshop and the gas station (closed further on)

const ISLAND_R := 8.0  # the fountain island
const RING_R := 15.0  # outer edge of the ring road
const WALK_R := 18.0  # outer edge of the pavement around it
const ROAD_W := 8.0
const ROAD_TOP := 0.02
const WALK_TOP := 0.15
const PATH_TOP := 0.03
## Map bounds (x from, x to, z from, z to). Forest fills the edges.
const BOUNDS := Rect2(-100, -95, 250, 240)
## The north map edge is open from its west end to here: the road to the City leaves through it.
const NORTH_GAP_END := -28.0

const GRASS := Color(0.36, 0.5, 0.3)
const ASPHALT := Color(0.24, 0.24, 0.27)
const PAVEMENT := Color(0.62, 0.6, 0.58)
const DIRT := Color(0.5, 0.4, 0.28)
const STONE := Color(0.72, 0.72, 0.76)
const WOOD := Color(0.45, 0.3, 0.18)
const ROOF := Color(0.35, 0.22, 0.2)

## Ground the trees keep away from: segments [a, b, radius], circles [centre, radius],
## and boxes [node, half size] in that node's local x/z.
var _keep_segs: Array = []
var _keep_circles: Array = []
var _keep_boxes: Array = []
var _pines: Array[Transform3D] = []
var _oaks: Array[Transform3D] = []
var _rng := RandomNumberGenerator.new()


## How it looks (GDD §30). Roads drawn on the ground: [from, to, width, dirt?].
var look: TownLook
var _drawn: Array = []


func _ready() -> void:
	_open_creator_if_new()
	_rng.seed = 7
	look = TownLook.new()
	look.name = "Look"
	add_child(look)
	_ground()
	_roundabout()
	_roads()
	_magicburger()
	_mysticaleast()
	_tavern()
	_job_center()
	_park()
	_rosie_cottage()
	_nw_road_sites()
	_horse_breeder()
	_starting_hill()
	_lamps()
	_people()
	_cars()
	_story_people()
	_job_places()
	_forest()
	look.ground(_drawn, BOUNDS)
	_signs()
	look.plants(_drawn, get_tree().get_nodes_in_group("buildings").filter(func(n: Node) -> bool: return is_ancestor_of(n)), _is_wild)
	_world_beyond()
	var story := StoryDirector.new()
	story.name = "Story"
	add_child(story)
	# Fewer draw calls: the town's static meshes merged per 40 m patch (Phase 21).
	for g: Dictionary in MeshMerge.collect(self, 40.0):
		MeshMerge.merge(self, g)
	SaveSystem.apply_world(self)


# --- The world past the town -----------------------------------------------------------------

## The ground far below everything (seen from the mountain road), and the streamer that loads
## the road to the City as you drive it (Phase 14).
func _world_beyond() -> void:
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "WorldFloor"
	var plane := PlaneMesh.new()
	plane.size = Vector2(12000, 12000)
	floor_mesh.mesh = plane
	floor_mesh.position = Vector3(0, RoadRegion.FLOOR_Y, -2000)
	floor_mesh.material_override = _material(GRASS.darkened(0.15))
	add_child(floor_mesh)
	var streamer := RegionStreamer.new()
	streamer.name = "Regions"
	add_child(streamer)
	var traffic := Traffic.new()
	traffic.name = "Traffic"
	traffic.streamer = streamer
	add_child(traffic)
	var wildlife := Wildlife.new()
	wildlife.name = "Wildlife"
	add_child(wildlife)
	City.add_fixed(self)  # the City's teleport spots and parked cars (Phase 15)


## Every street _road() laid: [points, width, colour], for the map and the signposts.
var _streets: Array = []


## Signposts at the junctions and the map board by the roundabout (GDD §28).
func _signs() -> void:
	var m := StreetMap.new()
	m.title = "Smalltowne"
	var ring: Array = []
	for i in 37:
		var p := dir(i * 10.0) * (ISLAND_R + RING_R) * 0.5
		ring.append(Vector2(p.x, p.z))
	m.add_road("Ring", ring, RING_R - ISLAND_R, ASPHALT)
	for s: Array in _streets:
		m.add_road("Street%d" % m.roads.size(), s[0], s[1], s[2])
	m.connect_roads()
	m.buildings = _map_buildings()
	for b: Array in m.buildings:
		if b[0] != "":
			m.places.append([b[0], _door_of(b)])
	var out := RoadPath.centre(20.0)
	m.places.append(["The City", Vector2(out.x, out.z)])
	var park := get_node("Park") as Node3D
	m.places.append(["Park", Vector2(park.position.x, park.position.z)])
	m.areas.append(["Park", Rect2(-15, 21, 12, 20), Color(0.6, 0.72, 0.45)])
	m.areas.append(["To the City", Rect2(dir(315).x * 108.0, dir(315).z * 108.0, 0, 0), Color.WHITE])
	street_map = m
	var all := m.places
	var south := m.roads.filter(func(r: Array) -> bool: return is_zero_approx(r[1][0].x) and r[1][0].y > 0.0)
	var arrive: Vector2 = south[0][1][0] if not south.is_empty() else Vector2(0, RING_R)
	_put_signs(m.junctions(14.0), [arrive], func(p: Vector2) -> bool: return p.length() > RING_R, func(p: Vector2) -> Array:
		m.places = all
		return m.arrows(p, 6, "The City"))
	m.places = all


# --- The look (GDD §30) ------------------------------------------------------------------------

func _material(color: Color, grid: bool = true) -> StandardMaterial3D:
	return TownLook.clothes(color) if grid else super(color, grid)


func _building(building_name: String, center: Vector3, size: Vector2, height: float, wall: Color, roof: Color,
		rot_y: float = 0.0, door: float = 0.0, door_width: float = 1.8, floor_color: Color = WOOD) -> Node3D:
	var b := super(building_name, center, size, height, TownLook.wall_color(building_name, wall), roof, rot_y, door, door_width, floor_color)
	TownLook.dress_house(b, size, height, door, door_width)
	return b


## Draws a road or yard on the ground instead of showing its box (you still stand on the box).
func _draw(body: Node3D, a: Vector2, b: Vector2, width: float, dirt: bool = false) -> void:
	if body:
		(body.get_child(0) as Node3D).visible = false
	_drawn.append([a, b, width, dirt])


## Room for grass here (x, z)? Not on a road, a yard, the pavement or the island.
func _is_wild(p: Vector2, room: float) -> bool:
	if p.length() < WALK_R + room:
		return false
	for r: Array in _drawn:
		if Geometry2D.get_closest_point_to_segment(p, r[0], r[1]).distance_to(p) < r[2] * 0.5 + room:
			return false
	return _is_free(p, room)


# --- Helpers ---------------------------------------------------------------------------------

## The flat direction for a compass angle in degrees.
static func dir(a: float) -> Vector3:
	var r := deg_to_rad(a)
	return Vector3(sin(r), 0, -cos(r))


## A marker you can teleport to from the debug menu (group "places").
func _place(place_name: String, at: Vector3, facing_deg: float = 0.0) -> void:
	var m := Marker3D.new()
	m.name = place_name.replace(" ", "").replace("'", "")
	m.set_meta("label", place_name)
	m.position = at
	m.rotation.y = -deg_to_rad(facing_deg)
	m.add_to_group("places")
	add_child(m)


## A straight strip of road or path along compass angle `a`, from radius r0 to r1 (from 0,0).
func _road(a: float, r0: float, r1: float, width: float, color: Color, top: float, origin: Vector3 = Vector3.ZERO) -> void:
	var d := dir(a)
	var mid := origin + d * (r0 + r1) * 0.5
	var strip := _box(Vector3(mid.x, top - 0.15, mid.z), Vector3(width, 0.3, r1 - r0), color, null, -deg_to_rad(a))
	var p0 := origin + d * r0
	var p1 := origin + d * r1
	_draw(strip, Vector2(p0.x, p0.z), Vector2(p1.x, p1.z), width, color == DIRT)
	_keep_segs.append([Vector2(p0.x, p0.z), Vector2(p1.x, p1.z), width * 0.5 + 2.5])
	_streets.append([[Vector2(p0.x, p0.z), Vector2(p1.x, p1.z)], width, color])


## An axis-aligned flat area (plaza, pavement, car park). x0..x1, z0..z1.
func _flat(x0: float, x1: float, z0: float, z1: float, top: float, color: Color) -> void:
	var area := _box(Vector3((x0 + x1) * 0.5, top - 0.15, (z0 + z1) * 0.5), Vector3(x1 - x0, 0.3, z1 - z0), color)
	if color == ASPHALT:  # a yard: drawn as one very wide, short road
		var long := Vector2(maxf(x1 - x0 - (z1 - z0), 0.0), maxf(z1 - z0 - (x1 - x0), 0.0)) * 0.5
		var mid := Vector2((x0 + x1) * 0.5, (z0 + z1) * 0.5)
		_draw(area, mid - long, mid + long, minf(x1 - x0, z1 - z0) * 1.12)
	_keep_circles.append([Vector2((x0 + x1) * 0.5, (z0 + z1) * 0.5), Vector2(x1 - x0, z1 - z0).length() * 0.5 + 2.0])


## A flat disc (with collision).
func _disc(center: Vector3, radius: float, top: float, height: float, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = Vector3(center.x, top - height * 0.5, center.z)
	add_child(body)
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 48
	mesh.mesh = cyl
	mesh.material_override = _material(color)
	body.add_child(mesh)
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	col.shape = shape
	body.add_child(col)
	return body


## Part of a flat ring (pavement), from compass angle a_from to a_to (degrees, a_to > a_from).
func _ring(r_in: float, r_out: float, top: float, a_from: float, a_to: float, color: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bottom := top - 0.4
	var steps := maxi(3, ceili((a_to - a_from) / 3.0))
	var pt := func(r: float, a: float, y: float) -> Vector3:
		return Vector3(sin(a) * r, y, -cos(a) * r)
	for i in steps:
		var a0 := deg_to_rad(lerpf(a_from, a_to, float(i) / steps))
		var a1 := deg_to_rad(lerpf(a_from, a_to, float(i + 1) / steps))
		var mid := (a0 + a1) * 0.5
		var out_n := Vector3(sin(mid), 0, -cos(mid))
		_quad(st, Vector3.UP, [pt.call(r_in, a0, top), pt.call(r_out, a0, top), pt.call(r_out, a1, top), pt.call(r_in, a1, top)])
		_quad(st, out_n, [pt.call(r_out, a0, top), pt.call(r_out, a0, bottom), pt.call(r_out, a1, bottom), pt.call(r_out, a1, top)])
		_quad(st, -out_n, [pt.call(r_in, a0, top), pt.call(r_in, a0, bottom), pt.call(r_in, a1, bottom), pt.call(r_in, a1, top)])
	for a: float in [a_from, a_to]:
		var r := deg_to_rad(a)
		var n := Vector3(cos(r), 0, sin(r)) * (-1.0 if a == a_from else 1.0)
		_quad(st, n, [pt.call(r_in, r, top), pt.call(r_out, r, top), pt.call(r_out, r, bottom), pt.call(r_in, r, bottom)])
	var mesh := st.commit()
	var mat := _material(color).duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	var body := StaticBody3D.new()
	body.add_child(mi)
	var col := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	col.shape = shape
	body.add_child(col)
	add_child(body)


func _quad(st: SurfaceTool, normal: Vector3, p: Array) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(normal)
		st.add_vertex(p[i])


## Keeps trees off a building or site: half size in the node's local x/z, plus a margin.
func _keep_clear(node: Node3D, size: Vector2, margin: float = 3.0) -> void:
	_keep_boxes.append([node, size * 0.5 + Vector2(margin, margin)])


func _blocked(p: Vector2) -> bool:
	for s: Array in _keep_segs:
		if Geometry2D.get_closest_point_to_segment(p, s[0], s[1]).distance_to(p) < s[2]:
			return true
	for c: Array in _keep_circles:
		if p.distance_to(c[0]) < c[1]:
			return true
	for b: Array in _keep_boxes:
		var l: Vector3 = (b[0] as Node3D).to_local(Vector3(p.x, 0, p.y))
		if absf(l.x) < b[1].x and absf(l.z) < b[1].y:
			return true
	return false


## A table with four stools.
func _table(at: Vector3, parent: Node3D = null, color: Color = WOOD) -> void:
	_box(at + Vector3(0, 0.375, 0), Vector3(1.2, 0.75, 1.2), color, parent)
	for o: Vector3 in [Vector3(1.05, 0, 0), Vector3(-1.05, 0, 0), Vector3(0, 0, 1.05), Vector3(0, 0, -1.05)]:
		_box(at + o + Vector3(0, 0.22, 0), Vector3(0.45, 0.45, 0.45), color.darkened(0.2), parent)


## A park bench facing local +Z of the given turn.
func _bench(at: Vector3, rot_y: float = 0.0) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = rot_y
	add_child(n)
	_box(Vector3(0, 0.45, 0), Vector3(1.8, 0.1, 0.5), WOOD, n)
	_deco(Vector3(0, 0.8, -0.22), Vector3(1.8, 0.5, 0.08), WOOD, n)
	for x: float in [-0.75, 0.75]:
		_deco(Vector3(x, 0.2, 0), Vector3(0.1, 0.4, 0.45), Color(0.2, 0.2, 0.22), n)


## A shut door that opens when the venue opens (see VenueDoor).
func _venue_door(b: Node3D, venue: String, size: Vector2, door_x: float, width: float = 1.8) -> VenueDoor:
	var door := VenueDoor.new()
	door.name = "Door"
	door.venue = venue
	door.building = b
	door.building_size = size
	door.position = Vector3(door_x, WALK_TOP + 1.3, size.y * 0.5 - 0.15)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width, 2.6, 0.12)
	mesh.mesh = box
	mesh.material_override = _material(WOOD.darkened(0.2))
	door.add_child(mesh)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	col.shape = shape
	door.add_child(col)
	b.add_child(door)
	return door


## A "Road closed" barrier across a road at compass angle a, radius r.
func _barrier(a: float, r: float, width: float, origin: Vector3 = Vector3.ZERO) -> void:
	var at := origin + dir(a) * r
	var rot := -deg_to_rad(a)
	var n := Node3D.new()
	n.name = "RoadClosed%d" % get_child_count()
	n.position = at
	n.rotation.y = rot
	add_child(n)
	for x: float in [-width * 0.5 + 0.3, 0.0, width * 0.5 - 0.3]:
		_box(Vector3(x, 0.6, 0), Vector3(0.2, 1.2, 0.2), Color(0.9, 0.9, 0.9), n)
	_box(Vector3(0, 1.0, 0), Vector3(width, 0.35, 0.15), Color(0.85, 0.2, 0.15), n)
	# An invisible wall so you can't hop it.
	var wall := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width + 30.0, 8.0, 0.5)
	col.shape = shape
	col.position = Vector3(0, 4, -1)
	wall.add_child(col)
	n.add_child(wall)
	_sign("Road closed", Vector3(0, 1.7, 0.1), n, 64)


# --- The town --------------------------------------------------------------------------------

func _ground() -> void:
	var c := BOUNDS.get_center()
	_box(Vector3(c.x, -0.5, c.y), Vector3(BOUNDS.size.x, 1, BOUNDS.size.y), GRASS).get_child(0).set("visible", false)  # TownLook draws it
	# Invisible walls at the map edge (the forest hides them).
	for side: Array in [
		[Vector3(BOUNDS.position.x, 10, c.y), Vector3(1, 20, BOUNDS.size.y)],
		[Vector3(BOUNDS.end.x, 10, c.y), Vector3(1, 20, BOUNDS.size.y)],
		# North, with a gap where the road to the City leaves (x -100 to -28).
		[Vector3((NORTH_GAP_END + BOUNDS.end.x) * 0.5, 10, BOUNDS.position.y), Vector3(BOUNDS.end.x - NORTH_GAP_END, 20, 1)],
		[Vector3(c.x, 10, BOUNDS.end.y), Vector3(BOUNDS.size.x, 20, 1)],
	]:
		var wall := StaticBody3D.new()
		wall.name = "MapEdge%d" % get_child_count()
		wall.position = side[0]
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = side[1]
		col.shape = shape
		wall.add_child(col)
		add_child(wall)


func _roundabout() -> void:
	_draw(_disc(Vector3.ZERO, RING_R, ROAD_TOP, 0.3, ASPHALT), Vector2.ZERO, Vector2.ZERO, RING_R * 2.0 + 1.0)
	_keep_circles.append([Vector2.ZERO, WALK_R + 3.0])
	# Pavement around it, with gaps where the roads and the forest path leave.
	for seg: Array in [[63.0, 172.0], [188.0, 207.0], [243.0, 297.0], [333.0, 387.0]]:
		_ring(RING_R, WALK_R, WALK_TOP, seg[0], seg[1], PAVEMENT)
	# The island: grass, a kerb, the fountain and the wizard statue.
	_disc(Vector3.ZERO, ISLAND_R, 0.3, 0.6, GRASS.lightened(0.05))
	_ring(ISLAND_R - 0.4, ISLAND_R, 0.35, 0.0, 360.0, STONE)
	# Fountain (west half of the island).
	var f := Vector3(-2.5, 0, -1.0)
	_cyl(f + Vector3(0, 0.65, 0), 3.0, 3.1, 0.7, STONE, null, true, 24)
	_cyl(f + Vector3(0, 0.98, 0), 2.75, 2.75, 0.05, Color(0.3, 0.55, 0.85), null, false, 24)
	_cyl(f + Vector3(0, 1.6, 0), 0.35, 0.45, 1.3, STONE)
	_cyl(f + Vector3(0, 2.3, 0), 1.0, 0.2, 0.25, STONE)
	_cyl(f + Vector3(0, 2.6, 0), 0.08, 0.08, 0.6, Color(0.55, 0.75, 1.0))
	# The wizard statue (east half), on a pedestal, staff raised.
	var s := Node3D.new()
	s.name = "WizardStatue"
	s.position = Vector3(3.2, 0.3, 2.0)
	s.rotation.y = deg_to_rad(-30)  # Faces the forest path, where you arrive.
	add_child(s)
	_box(Vector3(0, 0.8, 0), Vector3(1.8, 1.6, 1.8), STONE.darkened(0.15), s)
	var stone := STONE
	_cyl(Vector3(0, 2.7, 0), 0.3, 0.8, 2.2, stone, s)  # robe
	_cyl(Vector3(0, 4.0, 0), 0.22, 0.28, 0.45, stone, s)  # head
	_cyl(Vector3(0, 4.25, 0), 0.65, 0.65, 0.06, stone, s, false, 16)  # hat brim
	_cyl(Vector3(0, 4.75, 0), 0.0, 0.4, 1.0, stone, s)  # hat
	_cyl(Vector3(0, 3.55, 0.25), 0.05, 0.25, 0.7, stone, s)  # beard
	_cyl(Vector3(0.7, 3.4, 0.1), 0.05, 0.05, 2.8, stone, s)  # staff
	_cyl(Vector3(0.7, 4.9, 0.1), 0.2, 0.2, 0.3, Color(0.5, 0.75, 1.0), s)  # orb on the staff
	_place("Roundabout", Vector3(0, 0.25, 16.5), 0.0)


func _roads() -> void:
	# North-west: past Globby's and the gas station, then out of town as the road to the City
	# (RoadPath; the road regions carry it on from here).
	_road(315, 12, 108, ROAD_W, ASPHALT, ROAD_TOP)
	var s := 0.0
	while RoadRegion.in_town(RoadPath.centre(s)):
		var a := RoadPath.centre(s)
		var b := RoadPath.centre(s + 10.0)
		_keep_segs.append([Vector2(a.x, a.z), Vector2(b.x, b.z), ROAD_W * 0.5 + 2.5])
		_drawn.append([Vector2(a.x, a.z), Vector2(b.x, b.z), ROAD_W, false])
		s += 10.0
	# North-east: short road to the Job Center square.
	_road(45, 12, 38, ROAD_W, ASPHALT, ROAD_TOP)
	_flat(22, 38, -38, -22, ROAD_TOP, ASPHALT)
	_streets.append([[Vector2(26.9, -26.9), Vector2(37, -30)], 14.0, ASPHALT])
	# East from the square: dirt path to the horse breeder and the forest.
	_road(90, 0, 97, 3.0, DIRT, PATH_TOP, Vector3(37, 0, -30))
	_deco(Vector3(134, 0.4, -30), Vector3(0.9, 0.8, 7.0), WOOD.darkened(0.25))  # fallen log
	_barrier(90, 96, 4.0, Vector3(37, 0, -30))
	# South-west: the main road out, closed for now.
	_road(225, 12, 112, ROAD_W, ASPHALT, ROAD_TOP)
	_barrier(225, 100, ROAD_W + 2.0)
	# South: the forest path to the starting hill.
	_road(180, RING_R, 92, 3.0, DIRT, PATH_TOP)



func _magicburger() -> void:
	var size := Vector2(14, 10)
	var b := _building("MagicBurger", Vector3(0, 0, -30), size, 4.5, Color(0.85, 0.75, 0.35), Color(0.75, 0.2, 0.12))
	_keep_clear(b, size + Vector2(10, 12))
	_sign("MagicBurger", Vector3(0, 3.7, 5.24), b, 150, Color(1.0, 0.85, 0.3))
	_counter("res://data/shops/magicburger.tres", Vector3(0, WALK_TOP, -2.5), Color(0.75, 0.3, 0.15), b)
	_table(Vector3(-4.5, WALK_TOP, 1.5), b, Color(0.8, 0.25, 0.2))
	_table(Vector3(4.5, WALK_TOP, 1.5), b, Color(0.8, 0.25, 0.2))
	# Terrace with tables and chairs, between the shop and the roundabout.
	_flat(-8.5, 8.5, -25, -17, WALK_TOP, PAVEMENT)
	for x: float in [-5.5, 0.0, 5.5]:
		_table(Vector3(x, WALK_TOP, -21), null, Color(0.85, 0.85, 0.85))
		_cyl(Vector3(x, WALK_TOP + 2.2, -21), 0.0, 1.6, 0.6, Color(0.9, 0.3, 0.2))  # parasol
		_cyl(Vector3(x, WALK_TOP + 1.2, -21), 0.04, 0.04, 1.6, Color(0.9, 0.9, 0.9))
	# Drive-through: a lane around the back, in from the north-west road, out onto the north-east road.
	_draw(_box(Vector3(-10.25, ROAD_TOP - 0.15, -27.5), Vector3(3.5, 0.3, 27), ASPHALT), Vector2(-10.25, -15), Vector2(-10.25, -39.25), 3.5)
	_draw(_box(Vector3(10.25, ROAD_TOP - 0.15, -27.5), Vector3(3.5, 0.3, 27), ASPHALT), Vector2(10.25, -15), Vector2(10.25, -39.25), 3.5)
	_draw(_box(Vector3(0, ROAD_TOP - 0.15, -39.25), Vector3(24, 0.3, 3.5), ASPHALT), Vector2(-10.25, -39.25), Vector2(10.25, -39.25), 3.5)
	# Arrows: in from the north-east road, round the back, past the window (driver's side), out north-west.
	for arrow: Array in [[Vector3(10.25, 0, -20), PI], [Vector3(10.25, 0, -33), PI], [Vector3(4, 0, -39.25), -PI * 0.5], [Vector3(-4, 0, -39.25), -PI * 0.5], [Vector3(-10.25, 0, -35), 0.0], [Vector3(-10.25, 0, -20), 0.0]]:
		_lane_arrow(arrow[0], arrow[1])
	# The window on the west wall.
	_deco(Vector3(-7.05, 1.6, -30), Vector3(0.1, 1.2, 1.8), Color(0.55, 0.75, 0.9), null, false)
	_box(Vector3(-7.4, 1.0, -30), Vector3(0.5, 0.1, 1.8), Color(0.75, 0.3, 0.15))
	_sign("Drive-through", Vector3(-7.2, 2.6, -30), null, 64, Color(1.0, 0.85, 0.3), -PI * 0.5)
	var window := Marker3D.new()
	window.name = "DriveThroughWindow"
	window.position = Vector3(-10.25, 1.2, -30)
	window.add_to_group("drive_through")
	window.set_meta("shop", load("res://data/shops/magicburger.tres"))
	add_child(window)
	_place("MagicBurger", Vector3(0, WALK_TOP + 0.1, -18.5), 0.0)


func _mysticaleast() -> void:
	var size := Vector2(10, 8)
	var b := _building("MysticalEast", Vector3(-30, 0, 0), size, 3.8, Color(0.35, 0.25, 0.5), Color(0.2, 0.15, 0.3), PI * 0.5)
	_keep_clear(b, size + Vector2(4, 4))
	_sign("MysticalEast", Vector3(0, 3.3, 4.24), b, 110, Color(0.75, 0.6, 1.0))
	_sign("24/7", Vector3(3.5, 2.2, 4.24), b, 90, Color(0.4, 1.0, 0.6))
	_counter("res://data/shops/mysticaleast.tres", Vector3(0, WALK_TOP, -1.2), Color(0.35, 0.2, 0.55), b)
	for x: float in [-3.8, 3.8]:  # shelves
		_box(Vector3(x, WALK_TOP + 0.9, 0), Vector3(1.0, 1.8, 5.0), Color(0.5, 0.4, 0.3), b)
	_flat(-26, -17, -4, 4, WALK_TOP, PAVEMENT)
	_place("MysticalEast", Vector3(-21, WALK_TOP + 0.1, 0), 270.0)


func _tavern() -> void:
	var size := Vector2(16, 14)  # 16 wide along the front (north-south), 14 deep
	var b := _building("Tavern", Vector3(34, 0, 4), size, 7.0, Color(0.55, 0.4, 0.28), ROOF, -PI * 0.5)
	_keep_clear(b, size + Vector2(4, 4))
	_sign("Tavern", Vector3(0, 3.32, 7.24), b, 160, Color(1.0, 0.85, 0.6))
	_flat(17, 27, 0, 8, WALK_TOP, PAVEMENT)
	var up := WALK_TOP + 3.5  # upstairs floor
	# Downstairs: the bar, tables, and a lamp.
	_counter("res://data/shops/tavern_bar.tres", Vector3(3, WALK_TOP, -4.8), WOOD, b)
	_box(Vector3(3, WALK_TOP + 1.2, -6.6), Vector3(5, 2.4, 0.5), WOOD.darkened(0.3), b)  # bottle shelf
	for t: Vector3 in [Vector3(-2.5, 0, 2.5), Vector3(2.5, 0, 2.5), Vector3(4.5, 0, -1.0)]:
		_table(t + Vector3(0, WALK_TOP, 0), b)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, WALK_TOP + 3.0, 0)
	lamp.omni_range = 12.0
	lamp.light_energy = 1.2
	lamp.light_color = Color(1.0, 0.8, 0.55)
	b.add_child(lamp)
	# Stairs along the north wall (local -x), climbing toward the back. 14 steps, 25 cm up and 40 cm deep.
	for i in 14:
		var h := 0.25 * (i + 1)
		_box(Vector3(-6.95, WALK_TOP + h * 0.5, 4.6 - 0.4 * i - 0.2), Vector3(1.5, h, 0.4), WOOD, b)
	# Upstairs floor, with the stairwell left open.
	var slab_y := up - 0.1
	_box(Vector3(0.75, slab_y, 0), Vector3(13.9, 0.2, 13.4), WOOD.lightened(0.1), b)
	_box(Vector3(-6.95, slab_y, -3.85), Vector3(1.5, 0.2, 5.7), WOOD.lightened(0.1), b)
	_box(Vector3(-6.95, slab_y, 5.75), Vector3(1.5, 0.2, 1.9), WOOD.lightened(0.1), b)
	_box(Vector3(-6.1, up + 0.5, 1.9), Vector3(0.1, 1.0, 5.8), WOOD.darkened(0.2), b)  # railing
	_box(Vector3(-6.95, up + 0.5, 4.8), Vector3(1.5, 1.0, 0.1), WOOD.darkened(0.2), b)
	# Upstairs: two rooms at the back behind a wall; the first is yours to rent.
	var wy := up + 1.75
	var wall := Color(0.6, 0.48, 0.35)
	_box(Vector3(-6.85, wy, -3.0), Vector3(1.7, 3.5, 0.2), wall, b)
	_box(Vector3(-0.85, wy, -3.0), Vector3(5.7, 3.5, 0.2), wall, b)
	_box(Vector3(4.85, wy, -3.0), Vector3(5.7, 3.5, 0.2), wall, b)
	_box(Vector3(0, wy, -4.85), Vector3(0.2, 3.5, 3.7), wall, b)  # between the rooms
	var bed := _bed(Vector3(-3.0, up, -5.4), b)
	bed.name = "TavernBed"
	_box(Vector3(-5.6, up + 0.4, -6.2), Vector3(0.8, 0.8, 0.6), WOOD, b)  # bedside table
	_sign("Room 1", Vector3(-4.85, up + 2.8, -2.88), b, 48)
	for t: Vector3 in [Vector3(2.0, 0, 3.0)]:  # a table on the landing
		_table(t + Vector3(0, up, 0), b)
	_place("Tavern", Vector3(21, WALK_TOP + 0.1, 4), 90.0)
	_place("Tavern room", b.to_global(Vector3(-3.0, up + 0.1, -3.8)), 0.0)


func _job_center() -> void:
	var size := Vector2(14, 10)
	var b := _building("JobCenter", Vector3(30, 0, -46), size, 4.0, Color(0.6, 0.65, 0.7), Color(0.3, 0.35, 0.4))
	_keep_clear(b, size + Vector2(4, 4))
	_sign("Job Center", Vector3(0, 3.35, 5.24), b, 130, Color(0.85, 0.95, 1.0))
	_flat(23, 37, -41, -38, WALK_TOP, PAVEMENT)
	_venue_door(b, "job_center", size, 0.0)
	var desk := JobDesk.new()
	desk.name = "JobDesk"
	desk.position = Vector3(0, WALK_TOP, -2.5)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.0, 1.1, 0.8)
	col.shape = shape
	col.position.y = 0.55
	desk.add_child(col)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = shape.size
	mesh.mesh = box
	mesh.position.y = 0.55
	mesh.material_override = _material(Color(0.45, 0.5, 0.6))
	desk.add_child(mesh)
	b.add_child(desk)
	# The queue: rope posts, and chairs along the wall.
	for z: float in [0.0, 1.5, 3.0]:
		_cyl(Vector3(-1.5, WALK_TOP + 0.5, z), 0.06, 0.1, 1.0, Color(0.8, 0.7, 0.2), b, true, 8)
	_deco(Vector3(-1.5, WALK_TOP + 0.9, 1.5), Vector3(0.05, 0.05, 3.0), Color(0.7, 0.15, 0.2), b, false)
	for z: float in [-1.0, 0.5, 2.0, 3.5]:
		_box(Vector3(6.2, WALK_TOP + 0.22, z), Vector3(0.45, 0.45, 0.45), Color(0.3, 0.35, 0.45), b)
	_place("Job Center", Vector3(30, ROAD_TOP + 0.1, -34), 0.0)


func _park() -> void:
	# A small park between the main road and the forest path. Hedges, a path, benches, trees.
	_keep_circles.append([Vector2(-9, 31), 12.0])
	_draw(null, Vector2(-9, 20), Vector2(-9, 41), 1.8, true)  # path through the middle
	var hedge := Color(0.22, 0.4, 0.2)
	_box(Vector3(-14.7, 0.35, 31), Vector3(0.6, 0.7, 20), hedge)
	_box(Vector3(-3.3, 0.35, 31), Vector3(0.6, 0.7, 20), hedge)
	_box(Vector3(-12.25, 0.35, 40.7), Vector3(4.9, 0.7, 0.6), hedge)
	_box(Vector3(-5.75, 0.35, 40.7), Vector3(4.9, 0.7, 0.6), hedge)
	_bench(Vector3(-11.5, 0, 26), PI * 0.5)
	_bench(Vector3(-11.5, 0, 32), PI * 0.5)
	_bench(Vector3(-6.5, 0, 29), -PI * 0.5)
	for t: Vector2 in [Vector2(-13, 23), Vector2(-5, 24), Vector2(-13, 37), Vector2(-5, 36), Vector2(-5, 31.5)]:
		_oaks.append(Transform3D(Basis().scaled(Vector3.ONE * _rng.randf_range(0.9, 1.2)), Vector3(t.x, 0, t.y)))
	# A flower bed.
	look.flower_bed(Vector3(-11.6, 0, 38.6), Vector2(2.6, 1.2))
	_place("Park", Vector3(-9, 0.15, 22), 180.0)


## Rosie's cottage, just south of the park, its door facing the park.
func _rosie_cottage() -> void:
	var size := Vector2(8, 7)
	var b := _building("RosieCottage", Vector3(-10, 0, 50), size, 3.2, Color(0.95, 0.85, 0.8), Color(0.7, 0.3, 0.35), PI)
	_keep_clear(b, size + Vector2(6, 6))
	var bed := _bed(Vector3(-2.2, WALK_TOP, -1.8), b)
	bed.name = "RosieBed"
	_table(Vector3(2.0, WALK_TOP, -1.5), b, Color(0.9, 0.8, 0.75))
	_deco(Vector3(0, WALK_TOP + 0.02, 0.5), Vector3(3.0, 0.03, 2.0), Color(0.85, 0.5, 0.65), b)  # rug
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, WALK_TOP + 2.6, 0)
	lamp.omni_range = 7.0
	lamp.light_energy = 0.9
	lamp.light_color = Color(1.0, 0.85, 0.7)
	b.add_child(lamp)
	# A path from the door to the park.
	_draw(null, Vector2(-10, 41), Vector2(-10, 46.5), 1.6, true)
	_place("Rosie's cottage", b.to_global(Vector3(0, WALK_TOP + 0.1, 5.5)), 0.0)


## Dates with Rosie: where she meets you, and the director that runs them.
func _dates(rosie: NPC) -> void:
	var tavern: Node3D = get_node("Tavern")
	var cottage: Node3D = get_node("RosieCottage")
	var dd := DateDirector.new()
	dd.name = "Dates"
	dd.girl = rosie
	dd.player = get_node("Player")
	dd.spots = {
		"home": [Vector3(-8, 0.05, 27), 0.3],
		"park": [Vector3(-7.6, 0.05, 30.4), -PI * 0.5],
		"joust": [Vector3(108, 0.05, -29), 0.0],  # by the paddock gate, watching (Knight dates)
		"terrace": [Vector3(-5.5, WALK_TOP, -22.3), 0.0],
		"tavern": [tavern.to_global(Vector3(-2.5, WALK_TOP, 4.0)), tavern.global_rotation.y],
		"cottage": [cottage.to_global(Vector3(0.5, WALK_TOP, 0.5)), cottage.global_rotation.y + PI],
		"cottage_you": [cottage.to_global(Vector3(-0.8, WALK_TOP + 0.1, -1.0)), cottage.global_rotation.y],
	}
	add_child(dd)


## Globby's workshop (right side) and the gas station (left side) along the north-west road.
func _nw_road_sites() -> void:
	var site := Node3D.new()
	site.name = "NorthWestRoad"
	site.position = dir(315) * 55.0
	site.rotation.y = -deg_to_rad(315)  # local -Z runs out of town, +X is the right-hand side
	add_child(site)
	# Gas station: forecourt, canopy, pumps, a small shop (closed until Phase 10).
	var gas := Node3D.new()
	gas.name = "GasStation"
	gas.position = Vector3(-11, 0, 0)
	site.add_child(gas)
	# Wide enough to drive a car through either side of the pumps (widened 2026-12-11).
	var yard := _flat_point(gas, Vector3.ZERO)
	_draw(_box(Vector3(0, ROAD_TOP - 0.15, 0), Vector3(20, 0.3, 20), ASPHALT, gas), yard, yard, 23.0)
	_keep_clear(gas, Vector2(36, 26))
	for p: Vector3 in [Vector3(-6, 0, -6.5), Vector3(6, 0, -6.5), Vector3(-6, 0, 6.5), Vector3(6, 0, 6.5)]:
		_box(p + Vector3(0, 2.3, 0), Vector3(0.4, 4.6, 0.4), Color(0.85, 0.85, 0.85), gas)
	_box(Vector3(0, 4.75, 0), Vector3(13, 0.3, 15), Color(0.85, 0.25, 0.2), gas)
	_sign("Gas", Vector3(6.55, 4.75, 0), gas, 120, Color(1, 1, 1), PI * 0.5)
	for z: float in [-2.5, 2.5]:
		_pump(Vector3(0, 0, z), gas)
		_box(Vector3(0, 0.1, z), Vector3(1.2, 0.2, 2.2), STONE, gas)
	var shop := _building("GasShop", Vector3.ZERO, Vector2(10, 7), 3.5, Color(0.85, 0.85, 0.8), Color(0.85, 0.25, 0.2), 0.0, 0.0, 1.8)
	remove_child(shop)
	gas.add_child(shop)
	shop.position = Vector3(-15, 0, 0)
	shop.rotation.y = PI * 0.5  # front faces the road
	_sign("Shop", Vector3(0, 3.2, 3.74), shop, 90)
	_counter("res://data/shops/gas_station.tres", Vector3(0, WALK_TOP, -1.8), Color(0.85, 0.25, 0.2), shop)
	for x: float in [-3.6, 3.6]:  # shelves
		_box(Vector3(x, WALK_TOP + 0.8, 0.3), Vector3(1.0, 1.6, 3.0), Color(0.6, 0.6, 0.62), shop)
	_place("Gas station", site.to_global(Vector3(-4, 0.15, 0)), 315.0 - 90.0)
	# Globby's workshop: a yard and a garage with a wide door.
	var size := Vector2(12, 10)
	var g := _building("Globbys", Vector3.ZERO, size, 5.0, Color(0.45, 0.5, 0.4), Color(0.3, 0.32, 0.3), 0.0, 0.0, 6.4)
	remove_child(g)
	site.add_child(g)
	g.position = Vector3(16, 0, 0)
	g.rotation.y = -PI * 0.5  # front faces the road
	_draw(_box(Vector3(7.5, ROAD_TOP - 0.15, 0), Vector3(7, 0.3, 14), ASPHALT, site), _flat_point(site, Vector3(7.5, 0, -3.5)), _flat_point(site, Vector3(7.5, 0, 3.5)), 7.6)
	_keep_clear(g, size + Vector2(14, 6))
	_sign("Globby's", Vector3(0, 3.8, 5.24), g, 130, Color(0.6, 1.0, 0.5))
	_venue_door(g, "globbys", size, 0.0, 6.4)
	var ramp := _box(Vector3(0, 0.0, 6.0), Vector3(8.0, 0.2, 2.2), ASPHALT, g)  # up over the doorstep
	ramp.rotation.x = atan2(0.13, 2.0)
	_box(Vector3(0, WALK_TOP + 0.5, -4.2), Vector3(6, 1.0, 1.0), WOOD, g)  # workbench
	_box(Vector3(-5.2, WALK_TOP + 1.2, -1), Vector3(1.0, 2.4, 4), Color(0.4, 0.45, 0.5), g)  # potion shelf
	for i in 5:
		_cyl(Vector3(-4.6, WALK_TOP + 1.95, -2.6 + i * 0.8), 0.12, 0.12, 0.3, Color.from_hsv(i * 0.18, 0.7, 0.9), g)
	_deco(Vector3(0, WALK_TOP + 0.01, 0.5), Vector3(3.4, 0.02, 6), Color(0.7, 0.6, 0.2), g, false)  # car bay
	var bay := RepairBay.new()
	bay.name = "RepairBay"
	bay.position = Vector3(5.2, WALK_TOP, 3.2)
	bay.rotation.y = -PI * 0.5
	_solid_box(bay, Vector3(1.6, 1.1, 0.7), Color(0.85, 0.7, 0.2))
	g.add_child(bay)
	_sign("Repairs", Vector3(5.2, 2.0, 3.2), g, 60, Color.WHITE, -PI * 0.5)
	var bench := WorkshopBench.new()
	bench.name = "WorkshopBench"
	bench.position = Vector3(5.2, WALK_TOP, 0.8)
	bench.rotation.y = -PI * 0.5
	bench.bring_spot = Vector3(-0.3, 0.3, 5.2)
	bench.bring_yaw = PI * 0.5  # nose to the door
	bench.bring_step = Vector3(6.5, 0, 0)  # out in the yard
	_solid_box(bench, Vector3(1.6, 1.1, 0.7), Color(0.3, 0.5, 0.75))
	g.add_child(bench)
	_sign("Workshop", Vector3(5.2, 2.0, 0.8), g, 60, Color.WHITE, -PI * 0.5)
	_place("Globby's", site.to_global(Vector3(5, 0.15, 0)), 315.0 + 90.0)


func _horse_breeder() -> void:
	# Paddock south of the dirt path, barn and a house to the north.
	var fence := Color(0.6, 0.45, 0.3)
	var x0 := 96.0
	var x1 := 120.0
	var z0 := -26.0
	var z1 := -8.0
	var posts: Array[Vector2] = []
	var x := x0
	while x <= x1 + 0.01:
		posts.append(Vector2(x, z0))
		posts.append(Vector2(x, z1))
		x += 3.0
	var z := z0 + 3.0
	while z < z1:
		posts.append(Vector2(x0, z))
		posts.append(Vector2(x1, z))
		z += 3.0
	for p in posts:
		if p.y == z0 and p.x > 105.0 and p.x < 111.0:
			continue  # the gate
		_box(Vector3(p.x, 0.65, p.y), Vector3(0.2, 1.3, 0.2), fence)
	# The empty paddock's jousting lane (Phase 24, Knight dates): no horses, so cars.
	for i in 3:
		var jd := JoustDummy.new()
		jd.name = "PaddockJoustDummy%d" % i
		jd.position = Vector3(101.0 + i * 8.0, 0, -16.0)
		add_child(jd)
	for rail_y: float in [0.6, 1.1]:
		_deco(Vector3((x0 + 105.0) * 0.5, rail_y, z0), Vector3(105.0 - x0, 0.12, 0.08), fence)
		_deco(Vector3((111.0 + x1) * 0.5, rail_y, z0), Vector3(x1 - 111.0, 0.12, 0.08), fence)
		_deco(Vector3((x0 + x1) * 0.5, rail_y, z1), Vector3(x1 - x0, 0.12, 0.08), fence)
		_deco(Vector3(x0, rail_y, (z0 + z1) * 0.5), Vector3(0.08, 0.12, z1 - z0), fence)
		_deco(Vector3(x1, rail_y, (z0 + z1) * 0.5), Vector3(0.08, 0.12, z1 - z0), fence)
	# Invisible rails so you can't slip between the posts (jumpable, like a real fence).
	for wall: Array in [
		[Vector3((x0 + 105.0) * 0.5, 0.6, z0), Vector3(105.0 - x0, 1.2, 0.2)],
		[Vector3((111.0 + x1) * 0.5, 0.6, z0), Vector3(x1 - 111.0, 1.2, 0.2)],
		[Vector3((x0 + x1) * 0.5, 0.6, z1), Vector3(x1 - x0, 1.2, 0.2)],
		[Vector3(x0, 0.6, (z0 + z1) * 0.5), Vector3(0.2, 1.2, z1 - z0)],
		[Vector3(x1, 0.6, (z0 + z1) * 0.5), Vector3(0.2, 1.2, z1 - z0)],
	]:
		var body := StaticBody3D.new()
		body.position = wall[0]
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = wall[1]
		col.shape = shape
		body.add_child(col)
		add_child(body)
	_keep_circles.append([Vector2(108, -17), 16.0])
	_box(Vector3(115, 0.3, -12), Vector3(3, 0.6, 0.8), WOOD.darkened(0.2))  # water trough
	_deco(Vector3(115, 0.58, -12), Vector3(2.7, 0.04, 0.6), Color(0.3, 0.55, 0.85), null, false)
	# The barn (open) and the breeder's house (shut).
	var barn := _building("Barn", Vector3(106, 0, -44), Vector2(14, 10), 5.5, Color(0.6, 0.2, 0.15), Color(0.3, 0.25, 0.22), 0.0, 0.0, 4.0)
	_keep_clear(barn, Vector2(18, 14))
	for zz: float in [-3.0, 0.0]:
		_box(Vector3(-4, WALK_TOP + 0.4, zz), Vector3(1.5, 0.8, 1.5), Color(0.85, 0.75, 0.35), barn)  # hay
	var house := _building("BreederHouse", Vector3(124, 0, -43), Vector2(8, 7), 3.5, Color(0.75, 0.7, 0.55), ROOF, 0.0, 0.0, 0.0)
	_keep_clear(house, Vector2(12, 11))
	_box(Vector3(98, 0.9, -32.5), Vector3(0.15, 1.8, 0.15), WOOD)
	_sign("Horse Breeder", Vector3(98, 1.7, -32.4), null, 70, Color(1, 0.95, 0.8))
	_place("Horse breeder", Vector3(100, PATH_TOP + 0.1, -30), 90.0)


func _starting_hill() -> void:
	var c := Vector3(0, 0, 112)
	var body := StaticBody3D.new()
	body.name = "StartingHill"
	body.position = c + Vector3(0, 2.5, 0)
	add_child(body)
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 7.0
	cyl.bottom_radius = 21.0
	cyl.height = 5.0
	cyl.radial_segments = 14
	cyl.rings = 1
	mesh.mesh = cyl
	mesh.material_override = _material(GRASS.lightened(0.08))
	body.add_child(mesh)
	var col := CollisionShape3D.new()
	col.shape = cyl.create_convex_shape()
	body.add_child(col)
	_keep_circles.append([Vector2(c.x, c.z), 24.0])
	# A big rock and a lone tree on top.
	_box(c + Vector3(3, 5.6, -2), Vector3(2.2, 1.4, 1.8), STONE.darkened(0.3))
	_oaks.append(Transform3D(Basis().scaled(Vector3.ONE * 1.3), c + Vector3(-3, 5.0, 2)))
	_place("Starting hill", c + Vector3(0, 5.2, -4), 0.0)


func _lamps() -> void:
	var spots: Array[Vector3] = []
	for a: float in [90.0, 120.0, 150.0, 200.0, 260.0, 285.0, 345.0, 15.0]:
		spots.append(dir(a) * (WALK_R - 1.2))
	for road: Array in [[315.0, 30.0, 100.0], [225.0, 30.0, 96.0]]:
		var r: float = road[1]
		var side := dir(road[0] + 90.0) * (ROAD_W * 0.5 + 1.2)
		var flip := 1.0
		while r < road[2]:
			spots.append(dir(road[0]) * r + side * flip)
			flip = -flip
			r += 16.0
	spots.append(Vector3(30, 0, -23))
	spots.append(Vector3(-3.5, 0, 26))
	spots.append(Vector3(-3.5, 0, 36))
	spots.append(Vector3(22, WALK_TOP, 0.5))
	spots.append(Vector3(-24, WALK_TOP, 3.5))
	for i in spots.size():
		var lamp := StreetLamp.new()
		lamp.name = "Lamp%d" % i
		lamp.style = StreetLamp.Style.LANTERN
		lamp.rotation.y = i * 2.4
		lamp.position = Vector3(spots[i].x, maxf(spots[i].y, 0.0), spots[i].z)
		add_child(lamp)


func _people() -> void:
	# Tessa and Pym live in the Knight hall in the City: you first meet them there (not in Smalltowne).
	# Until the City is built, they can be tried out in the test room.
	var rosie := _npc("rosie", "Rosie", Vector3(-8, 0.05, 27), Color(0.85, 0.5, 0.65),
		["Hi there! Lovely day, isn't it?", "Have you tried the Magic Burger? It's SO good.", "I love a good wizard story."],
		"res://data/dialogue/rosie.dialogue", "res://data/girl_types/rosie.tres", NPC.Resolve.COWARDLY, 0.3)
	_dates(rosie)
	_npc("gerald", "Old Gerald", Vector3(-10.6, 0.05, 32), Color(0.4, 0.4, 0.35),
		["Back in my day, we walked to the tavern. Both ways.", "Eh? Speak up, sonny.", "Don't trust the Witches. Or the pigeons."], "", "", NPC.Resolve.ASSERTIVE, -PI * 0.5)
	# Girls on the street you can flirt with.
	_npc("vex", "Vex", Vector3(-22.5, WALK_TOP, 3.0), Color(0.12, 0.1, 0.14),
		["What are you looking at?", "Nice rags. Really.", "The nightshop is the only place open when it matters."],
		"", "res://data/girl_types/goth.tres", NPC.Resolve.DEFENSIVE, -PI * 0.5)
	_npc("daisy", "Daisy", Vector3(5.5, WALK_TOP, -18.2), Color(0.95, 0.8, 0.3),
		["Hiii!", "The fries here are basically a food group.", "Do you think the wizard statue gets lonely?"],
		"", "res://data/girl_types/sweetheart.tres", NPC.Resolve.COWARDLY, PI)
	# Townsfolk, spread around town. [position, facing]
	var spots: Array = [
		[Vector3(-3.0, WALK_TOP, -21.5), PI],  # terrace
		[Vector3(-16.5, WALK_TOP, -9.0), -PI * 0.6],  # pavement by the NW road
		[Vector3(12.0, WALK_TOP, 12.5), -PI * 0.25],  # pavement, south-east
		[Vector3(28.0, ROAD_TOP, -36.0), 0.0],  # queuing outside the Job Center
		[Vector3(-14.0, WALK_TOP, 9.5), -PI * 0.3],  # pavement, south-west
		[Vector3(19.0, WALK_TOP, 2.0), PI * 0.5],  # outside the Tavern
		[site_point(Vector3(-21.5, 0.05, 3)), 0.0],  # at the gas station, by the shop
	]
	for i in spots.size():
		var n := People.townsperson(i)
		n.position = spots[i][0]
		n.rotation.y = spots[i][1]
		add_child(n)


## A point near the north-west road sites, in world space.
func site_point(local: Vector3) -> Vector3:
	var site: Node3D = get_node("NorthWestRoad")
	return site.to_global(local)


## Fills the map with trees: thick at the edges, thinner inside, never on roads or buildings.
func _forest() -> void:
	var step := 6.0
	var x := BOUNDS.position.x + 2.0
	while x < BOUNDS.end.x - 1.0:
		var z := BOUNDS.position.y + 2.0
		while z < BOUNDS.end.y - 1.0:
			var p := Vector2(x + _rng.randf_range(-2.5, 2.5), z + _rng.randf_range(-2.5, 2.5))
			var edge := minf(minf(p.x - BOUNDS.position.x, BOUNDS.end.x - p.x), minf(p.y - BOUNDS.position.y, BOUNDS.end.y - p.y))
			var chance := 1.0 if edge < 16.0 else 0.45
			if p.length() > 48.0 and _rng.randf() < chance and not _blocked(p):
				var s := _rng.randf_range(0.8, 1.5)
				var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s)
				_pines.append(Transform3D(basis, Vector3(p.x, 0, p.y)))
			z += step
		x += step
	# The park and the lone tree on the hill are in blossom, and a bit smaller.
	look.forest(_pines.map(func(t: Transform3D) -> Transform3D: return t.scaled_local(Vector3.ONE * 0.95)),
		_oaks.map(func(t: Transform3D) -> Transform3D: return t.scaled_local(Vector3.ONE * 0.62)))


## Parked cars: yours by the Tavern (locked until you have the keys) and three to steal.
func _cars() -> void:
	_flat(17, 27, 8.5, 16, ROAD_TOP, ASPHALT)  # Tavern car park
	var gas: Node3D = get_node("NorthWestRoad/GasStation")
	var site: Node3D = get_node("NorthWestRoad")
	var spots: Array = [
		# [name, position, facing (radians), paint, keys flag]
		["StarterCar", Vector3(22, 0.1, 12.25), -PI * 0.5, Color(0.46, 0.54, 0.48), "has_car_keys"],
		["RedCar", Vector3(34, 0.1, -27), PI, Color(0.55, 0.12, 0.1), ""],
		["BlueCar", gas.to_global(Vector3(2.4, 0.1, -2.5)), site.rotation.y, Color(0.15, 0.2, 0.45), ""],
		["BrownCar", Vector3(92, 0.1, -35), PI * 0.5, Color(0.42, 0.3, 0.2), ""],
	]
	for s: Array in spots:
		var c := Car.new()
		c.name = s[0]
		c.display_name = "Your car" if s[4] != "" else "Car"
		c.paint = s[3]
		c.keys_flag = s[4]
		c.position = s[1]
		c.rotation.y = s[2]
		add_child(c)
	_keep_circles.append([Vector2(22, 12), 6.0])


## A white arrow painted on the road, pointing along local +Z after turning by rot_y.
func _lane_arrow(at: Vector3, rot_y: float) -> void:
	var n := Node3D.new()
	n.position = Vector3(at.x, ROAD_TOP + 0.006, at.z)
	n.rotation.y = rot_y
	add_child(n)
	var white := Color(0.92, 0.92, 0.88)
	_deco(Vector3(0, 0, -0.4), Vector3(0.25, 0.01, 1.4), white, n, false)
	for side: float in [-1.0, 1.0]:
		_deco(Vector3(side * 0.22, 0, 0.35), Vector3(0.18, 0.01, 0.8), white, n, false).rotation.y = side * deg_to_rad(40)


# --- Story people and job places (Phase 11) ---------------------------------------------------

## People the story and the jobs need, who live here: Greta at the Tavern bar, the Job Center
## clerk, the horse breeder and his horses, and Globby at his workshop.
func _story_people() -> void:
	var tavern: Node3D = get_node("Tavern")
	var greta := People.bar_wench()
	add_child(greta)
	greta.place_at(tavern.to_global(Vector3(3.0, WALK_TOP, -5.8)), tavern.global_rotation.y + PI)
	var jc: Node3D = get_node("JobCenter")
	var clerk := People.clerk()
	add_child(clerk)
	clerk.place_at(jc.to_global(Vector3(0, WALK_TOP, -3.4)), PI)
	var breeder := People.breeder()
	add_child(breeder)
	breeder.place_at(Vector3(104, 0.05, -29.0), PI)
	if not GameState.get_flag("horses_dead"):
		for spot: Vector3 in [Vector3(101, 0.1, -20), Vector3(106, 0.1, -14), Vector3(112, 0.1, -21), Vector3(116, 0.1, -16), Vector3(109, 0.1, -11)]:
			var h := Horse.new()
			h.position = spot
			h.rotation.y = randf() * TAU
			add_child(h)
	var globby := People.globby()
	var g: Node3D = get_node("NorthWestRoad/Globbys")
	add_child(globby)
	globby.place_at(g.to_global(Vector3(4.2, WALK_TOP, -2.8)), g.global_rotation.y + PI)


## Where Job Center jobs happen: a goblin camp in the east woods, mushrooms in the south woods,
## and two drop-off points. Clearings are kept free of trees.
func _job_places() -> void:
	var camp := Vector3(70, 0, 34)
	_keep_circles.append([Vector2(camp.x, camp.z), 9.0])
	_place("Job goblin camp", camp + Vector3(0, 0.1, 0))
	get_node("Jobgoblincamp").name = "JobGoblinCamp"
	_cyl(camp + Vector3(0, 0.15, 0), 0.6, 0.7, 0.3, Color(0.3, 0.25, 0.2), null, false, 8)  # fire pit
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		var tent := _box(camp + Vector3(cos(a) * 5.0, 0.7, sin(a) * 5.0), Vector3(2.2, 1.4, 2.6), Color(0.5, 0.45, 0.3).darkened(i * 0.1))
		tent.rotation.y = -a
	var shrooms := Vector3(-34, 0, 74)
	_keep_circles.append([Vector2(shrooms.x, shrooms.z), 10.0])
	_place("Job mushrooms", shrooms + Vector3(0, 0.1, 0))
	get_node("Jobmushrooms").name = "JobMushrooms"
	_drop_point("JobDropGasStation", "Gas station drop-off", site_point(Vector3(-20.5, WALK_TOP, 3.0)))
	_drop_point("JobDropBreeder", "Breeder drop-off", Vector3(124, WALK_TOP, -38.8))


## A crate by a door where a delivery job's parcel goes (see DeliveryPoint).
func _drop_point(point_name: String, label: String, at: Vector3) -> void:
	var d := DeliveryPoint.new()
	d.name = point_name
	d.position = at
	d.add_to_group("places")
	d.set_meta("label", label)
	_solid_box(d, Vector3(0.8, 0.6, 0.8), Color(0.6, 0.45, 0.25))
	add_child(d)


## A spot in a node's own space, as town x/z.
func _flat_point(node: Node3D, local: Vector3) -> Vector2:
	var p := node.global_transform * local
	return Vector2(p.x, p.z)
