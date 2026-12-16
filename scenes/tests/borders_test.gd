extends Node
## Walks round the border of every zone that's built and checks that something solid stops you
## everywhere, except where zones are meant to join (GDD §31). With a folder it also saves the
## real shapes (world x, z) as world.json, for the world map.
##   godot --headless --path . res://scenes/tests/borders_test.tscn -- <output folder>

const STEP := 2.0
var _town: Node3D
var _player: Node3D
var _fails := 0
var _dump := {}


func _ready() -> void:
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(10)
	await _smalltowne()
	await _road()
	await _coven()
	await _deep()
	await _city()
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		var f := FileAccess.open(args[0] + "/world.json", FileAccess.WRITE)
		f.store_string(JSON.stringify(_dump))
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(mini(_fails, 1))


## Is there something solid between a and b, both at chest height and well above a jump?
func _shut(a: Vector3, b: Vector3) -> bool:
	var space := (_town as Node3D).get_world_3d().direct_space_state
	for up: float in [1.5, 4.5]:
		var q := PhysicsRayQueryParameters3D.create(a + Vector3.UP * up, b + Vector3.UP * up)
		q.exclude = [(_player as CollisionObject3D).get_rid()]
		if space.intersect_ray(q).is_empty():
			return false
	return true


## Is one of the invisible "Edges" walls between a and b (looking through trees and hills)?
func _walled(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b)
	var seen: Array[RID] = [(_player as CollisionObject3D).get_rid()]
	for i in 30:
		q.exclude = seen
		var hit := _town.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return false
		if String((hit.collider as Node).name).begins_with("Edges"):
			return true
		seen.append(hit.rid)
	return false


## Prints where the border is open, from a list of [label, point, open?].
func _report(zone: String, probes: Array, allowed: Callable) -> void:
	var open := 0
	var bad: Array = []
	for p: Array in probes:
		if p[2]:
			open += 1
			if not allowed.call(p[1]):
				bad.append(p)
	print("%s: %d spots checked, %d open" % [zone, probes.size(), open])
	for p: Array in bad.slice(0, 12):
		print("   open at ", p[0], " ", (p[1] as Vector3).round())
	_check("%s is shut everywhere it should be" % zone, bad.is_empty())


func _check(what: String, ok: bool) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _go(at: Vector3) -> void:
	_player.global_position = at
	var streamer: RegionStreamer = _town.get_node("Regions")
	streamer.update_now()
	for i in 900:
		if streamer.ground_ready_at(at):
			break
		await get_tree().physics_frame
	await _frames(10)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _rect_probes(r: Rect2, to_world: Callable) -> Array:
	var out: Array = []
	for side: Array in [["north", r.position, Vector2(r.end.x, r.position.y), Vector2(0, -1)],
			["east", Vector2(r.end.x, r.position.y), r.end, Vector2(1, 0)],
			["south", Vector2(r.position.x, r.end.y), r.end, Vector2(0, 1)],
			["west", r.position, Vector2(r.position.x, r.end.y), Vector2(-1, 0)]]:
		var a: Vector2 = side[1]
		var b: Vector2 = side[2]
		var n: Vector2 = side[3]
		var t := 2.0
		while t < a.distance_to(b) - 1.0:
			var p := a.move_toward(b, t)
			var inside: Vector3 = to_world.call(p - n * 3.0)
			var outside: Vector3 = to_world.call(p + n * 3.0)
			out.append([side[0], to_world.call(p), not _shut(inside, outside)])
			t += STEP
	return out


func _smalltowne() -> void:
	await _go(Vector3(0, 1, 20))
	var flat := func(p: Vector2) -> Vector3: return Vector3(p.x, 0, p.y)
	var r := Smalltowne.BOUNDS
	# Open only along the north edge, up to where the road leaves.
	_report("Smalltowne", _rect_probes(r, flat), func(p: Vector3) -> bool: return p.z < r.position.y + 1.0 and p.x < Smalltowne.NORTH_GAP_END + 1.0)
	_dump["town"] = _corners(r, flat)


func _road() -> void:
	var fe := RoadPath.forest_end()
	var me := RoadPath.mountain_start_end()
	var line: Array = []
	var s := 0.0
	while s < RoadPath.length():
		var c := RoadPath.centre(s)
		line.append([c.x, c.z, c.y])
		s += 20.0
	_dump["road"] = line
	_dump["length"] = RoadPath.length()
	for zone: Array in [["Black Forest", 0.0, fe], ["Mountain Start", fe, me], ["Mountain Drive", me, RoadPath.length()]]:
		var from: float = zone[1]
		var to: float = zone[2]
		await _go(RoadPath.centre(clampf((from + to) * 0.5, from + 30.0, to)) + Vector3.UP)
		var probes: Array = []
		var left: Array = []
		var right: Array = []
		s = from
		while s < to:
			for side: float in [-1.0, 1.0]:
				var u := RoadRegion.reach(s, side) * side
				var p := RoadPath.point(s, u)
				(left if side < 0.0 else right).append([p.x, p.z])
				if RoadRegion.in_town(p) or City.contains(p):
					continue
				# Walk from near the road outwards, along the ground (on the inside of a bend the wall
				# stands a good way in, and the mountain is steep).
				if RoadRegion.in_town(RoadPath.point(s, 7.0 * side)):
					continue  # the town's own border
				var stopped := false
				var at := 7.0
				while at < absf(u) + 8.0 and not stopped:
					var a := RoadPath.point(s, at * side)
					var b := RoadPath.point(s, (at + 2.0) * side)
					a.y = RoadRegion.height(s, at * side) + 1.2
					b.y = RoadRegion.height(s, (at + 2.0) * side) + 1.2
					stopped = _walled(a, b)
					at += 2.0
				probes.append(["s %d, %s" % [s, "left" if side < 0.0 else "right"], p, not stopped])
			s += STEP
		_report(zone[0], probes, func(p: Vector3) -> bool: return RoadPath.local_of(p).y < 0.0 and minf(absf(RoadPath.local_of(p).x - Coven.path_s()), absf(RoadPath.local_of(p).x - DeepForest.entry_s())) < 8.0)
		right.reverse()
		_dump[zone[0]] = left + right


func _coven() -> void:
	await _go(Coven.path_start() + Vector3.UP)
	var r := Rect2(-Coven.AREA_X, 0, Coven.AREA_X * 2.0, Coven.AREA_Z)
	var flat := func(p: Vector2) -> Vector3: return Coven.to_world(Vector3(p.x, 0, p.y))
	_report("The Creepy Path and the Coven", _rect_probes(r, flat), func(p: Vector3) -> bool: return p.distance_to(Coven.to_world(Vector3.ZERO)) < 8.0)
	_dump["coven"] = _corners(r, flat)
	_dump["coven_places"] = {"Witch cottage": _xz(Coven.door_step()), "Coven": _xz(Coven.to_world(Coven.HOUSE)), "Dancing Hill": _xz(Coven.to_world(Coven.HILL)), "Cave": _xz(Coven.cave_mouth())}


func _deep() -> void:
	await _go(DeepForest.spot(Vector2(0, 30), 1.0))
	var r := DeepForest.BOUNDS
	var flat := func(p: Vector2) -> Vector3: return DeepForest.frame() * Vector3(p.x, DeepForest.RIDGE, p.y)
	var probes: Array = []
	for q: Array in _rect_probes(r, flat):
		var l := DeepForest.to_local_xz(q[1])
		var n := (l - l.clamp(r.position + Vector2.ONE, r.end - Vector2.ONE)).normalized()
		var shut := true
		for up: float in [2.0, 14.0]:  # over the hilltops, and well above a jump
			var a: Vector3 = flat.call(l - n * 3.0) + Vector3.UP * up
			var b: Vector3 = flat.call(l + n * 3.0) + Vector3.UP * up
			shut = shut and _walled(a, b)
		probes.append([q[0], q[1], not shut])
	_report("The Deep Black Forest", probes, func(p: Vector3) -> bool: return DeepForest.to_local_xz(p).length() < 8.0)
	_dump["deep"] = _corners(r, flat)
	_dump["deep_gate"] = _xz(DeepForest.spot(Vector2.ZERO))
	_dump["deep_track"] = (DeepForest.TRACKS[0] as Array).slice(1).map(func(q: Vector2) -> Variant: return _xz(DeepForest.spot(q)))
	_dump["deep_places"] = {"Great Oak": _xz(DeepForest.spot(DeepForest.OAK)), "Glowing Pond": _xz(DeepForest.spot(DeepForest.POND)), "Wolf den": _xz(DeepForest.spot(DeepForest.DEN)), "Druid Rave": _xz(DeepForest.spot(DeepForest.RAVE)), "Goblin Camp": _xz(DeepForest.spot(DeepForest.GOBLINS))}


func _city() -> void:
	await _go(City.to_world(Vector3(0, 1, 40)))
	var r := City.BOUNDS
	var flat := func(p: Vector2) -> Vector3: return City.to_world(Vector3(p.x, 0, p.y))
	_report("The City", _rect_probes(r, flat), func(p: Vector3) -> bool: return City.to_city(p).distance_to(City.ENTRY) < 12.0)
	_dump["city"] = _corners(r, flat)
	var wall: Array = []
	for p: Vector2 in City.wall_line(0.0, 60):
		wall.append(_xz(City.to_world(Vector3(p.x, 0, p.y))))
	_dump["city_wall"] = wall
	var roads := {}
	for road: Array in City.roads():
		var pts: Array = []
		for p: Vector2 in road[1]:
			pts.append(_xz(City.to_world(Vector3(p.x, 0, p.y))))
		roads[road[0]] = pts
	_dump["city_roads"] = roads
	_dump["places"] = {}
	for m: Node3D in get_tree().get_nodes_in_group("places"):
		_dump["places"][m.get_meta("label", m.name)] = _xz(m.global_position)
	for q: Array in [["Tower of Bazel", RoadRegion.tower_s(), RoadRegion.TOWER_U], ["Thunder Monks", RoadRegion.monks_s(), RoadRegion.MONKS_U], ["Nedward", RoadRegion.nedward_s(), RoadRegion.NEDWARD_U], ["Gas station", RoadPath.s_at(RoadPath.stretched(RoadPath.GAS_STATION_AT)), 22.0]]:
		_dump["places"][q[0]] = _xz(RoadPath.point(q[1], q[2]))


func _corners(r: Rect2, to_world: Callable) -> Array:
	return [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)].map(func(p: Vector2) -> Array: return _xz(to_world.call(p)))


func _xz(p: Vector3) -> Array:
	return [snappedf(p.x, 0.1), snappedf(p.z, 0.1)]
