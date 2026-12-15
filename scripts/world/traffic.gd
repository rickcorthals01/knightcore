class_name Traffic
extends Node
## Keeps some traffic round you (Phase 30): on the road to the City, and on three loops through the
## City's streets. Cars appear out of sight and go once you've left them behind. Fewer at night.

## Tests that drive can switch it off.
static var enabled := true

const ROAD_CARS := 6
const CITY_CARS := 8
const ROAD_NEAR := 150.0
const ROAD_FAR := 320.0
const CITY_NEAR := 60.0
const CITY_FAR := 240.0
const GAP := 22.0  # metres between two when one appears
## The City's loops: [road, from, to] (ROADS points, before K); each ends at the roundabout.
const LOOPS := [
	[["NorthEast", Vector2(22, -22), Vector2(185, -150)], ["Top", Vector2(185, -150), Vector2(-110, -185)], ["NorthWest", Vector2(-110, -185), Vector2(-22, -22)]],
	[["South", Vector2(0, 30), Vector2(0, 180)], ["Avenue", Vector2(0, 180), Vector2(230, 180)], ["Cross", Vector2(230, 180), Vector2(232, -85)],
		["East", Vector2(232, -85), Vector2(185, -150)], ["NorthEast", Vector2(185, -150), Vector2(22, -22)]],
	[["West", Vector2(-30, 6), Vector2(-290, 128)], ["WeaversLane", Vector2(-290, 128), Vector2(-292, 323)], ["SouthWest", Vector2(-292, 323), Vector2(0, 300)],
		["South", Vector2(0, 300), Vector2(0, 30)]],
]
static var _loop_cache: Array[Curve3D] = []

var streamer: RegionStreamer
var _timer := 0.0
var _road_from := -1.0


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.5
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var you := player.global_position
	var road := 0
	var city := 0
	for c: TrafficCar in get_tree().get_nodes_in_group("traffic"):
		var far := c.global_position.distance_to(you)
		var limit := CITY_FAR + 60.0 if c.loops else ROAD_FAR + 80.0
		if not enabled or far > limit or not streamer.ground_ready_at(c.global_position) or (c.blocked_time > 30.0 and far > 50.0):
			c.queue_free()
		elif c.loops:
			city += 1
		else:
			road += 1
	for d: Node3D in get_tree().get_nodes_in_group("thrown_out"):
		if d.global_position.distance_to(you) > 80.0:
			d.queue_free()
	if not enabled:
		return
	var share := 0.5 if Clock.is_night() else 1.0
	if City.distance_to(you) < 40.0:
		if streamer.city and streamer.city.ready_to_use and city < int(CITY_CARS * share):
			_add_city(you)
	elif road < int(ROAD_CARS * share):
		_add_road(you)


func _add_road(you: Vector3) -> void:
	if _road_from < 0.0:  # where the road has left Smalltowne
		_road_from = 0.0
		while RoadRegion.in_town(RoadPath.centre(_road_from)):
			_road_from += 5.0
		_road_from += 15.0
	var here := RoadPath.local_of(you)
	if absf(here.y) > 150.0:
		return
	var s := here.x + randf_range(ROAD_NEAR, ROAD_FAR) * (1.0 if randf() < 0.5 else -1.0)
	var end := RoadPath.length() - 25.0
	if s < _road_from or s > end:
		return
	_add(RoadPath.curve(), s, 1 if randf() < 0.5 else -1, false, you, ROAD_NEAR * 0.6)
	if _last:
		_last.from = _road_from
		_last.to = end
		_last.top_speed = randf_range(12.0, 16.0)


func _add_city(you: Vector3) -> void:
	var loop: Curve3D = city_loops().pick_random()
	var s := randf() * loop.get_baked_length()
	if loop.sample_baked(s).distance_to(you) > CITY_FAR:
		return
	_add(loop, s, 1, true, you, CITY_NEAR)
	if _last:
		_last.top_speed = randf_range(6.0, 8.0)
		_last.lane = 1.8


var _last: TrafficCar


func _add(curve: Curve3D, s: float, way: int, loops: bool, you: Vector3, near: float) -> void:
	_last = null
	var p := curve.sample_baked(s)
	if p.distance_to(you) < near or not streamer.ground_ready_at(p):
		return
	for c in get_tree().get_nodes_in_group("traffic") + get_tree().get_nodes_in_group("cars"):
		if (c as Node3D).global_position.distance_to(p) < GAP:
			return
	var t := TrafficCar.new()
	t.curve = curve
	t.at = s
	t.way = way
	t.loops = loops
	t.to = curve.get_baked_length()
	get_parent().add_child(t)
	_last = t


## The City's loops as curves in the world, closed by going round the roundabout anticlockwise.
static func city_loops() -> Array[Curve3D]:
	if not _loop_cache.is_empty():
		return _loop_cache
	for parts: Array in LOOPS:
		var pts: Array[Vector2] = []
		for part: Array in parts:
			for p: Vector2 in _stretch(part[0], part[1] * City.K, part[2] * City.K):
				if p.length() > City.RING_R + 3.0 and (pts.is_empty() or pts[-1].distance_to(p) > 2.0):
					pts.append(p)
		var a := pts[-1].angle()
		var b := pts[0].angle()
		var turn := fposmod(a - b, TAU)
		var n := maxi(2, ceili(turn * City.RING_R / 5.0))
		for i in n + 1:
			pts.append(Vector2.from_angle(a - turn * i / n) * City.RING_R)
		pts.append(pts[0])
		var curve := Curve3D.new()
		curve.bake_interval = 2.0
		for p: Vector2 in pts:
			curve.add_point(City.to_world(Vector3(p.x, 0.1, p.y)))
		_loop_cache.append(curve)
	return _loop_cache


## The points of a City road between two places on it, in that order.
static func _stretch(road: String, a: Vector2, b: Vector2) -> Array:
	for r: Array in City.roads():
		if r[0] != road:
			continue
		var line: Array = r[1]
		var i := _nearest(line, a)
		var j := _nearest(line, b)
		var out := line.slice(mini(i, j), maxi(i, j) + 1)
		if i > j:
			out.reverse()
		return out
	return []


static func _nearest(line: Array, p: Vector2) -> int:
	var best := 0
	for i in line.size():
		if (line[i] as Vector2).distance_to(p) < (line[best] as Vector2).distance_to(p):
			best = i
	return best
