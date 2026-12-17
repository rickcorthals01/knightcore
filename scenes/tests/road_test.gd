extends Node
## Automated test for the road to the City (Phase 14): regions loading in the background and at
## once, far ones being freed, parked cars waiting frozen, the fall rescue, the Mountain Start
## gas station, and a full drive from Smalltowne to the City gate on autopilot.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/road_test.tscn
## Prints PASS/FAIL per check and exits with the number of failures.

var _fails := 0
var _town: Node3D
var _player: CharacterBody3D
var _streamer: RegionStreamer


func _ready() -> void:
	Traffic.enabled = false  # the autopilot only follows the road
	RoadEvents.enabled = false
	GameState.set_flag("made_character", true)
	GameState.set_flag("has_car_keys", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	_streamer = _town.get_node("Regions")
	await _frames(5)
	await _loading()
	await _rescue()
	await _gas_station()
	await _pretty_places()
	await _drive()
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _loading() -> void:
	var road_len := RoadPath.length()
	_check("the road to the City is 4.5-6.5 km (%.0f m)" % road_len, road_len > 4500.0 and road_len < 6500.0)
	_check("in town, the Black Forest starts loading in the background", _streamer.regions.has("black_forest"))
	_check("...and Mountain Start doesn't", not _streamer.regions.has("mountain_start"))
	await _until(func() -> bool: return (_streamer.regions["black_forest"] as RoadRegion).ready_to_use, 20.0)
	_check("the Black Forest finishes loading", (_streamer.regions["black_forest"] as RoadRegion).ready_to_use)
	# A parked car up the mountain waits, frozen, while there's no ground under it.
	var car: Car = _town.get_node("RedCar")
	var spot := RoadPath.point(RoadPath.mountain_start_end() + 300.0, 2.0) + Vector3(0, 0.5, 0)
	car.place(spot, 0.0)
	await _frames(20)
	_check("a parked car with no ground under it is frozen", car.freeze)
	# Appear in the middle of Mountain Drive: built at once, the forest freed.
	var at := RoadPath.point(RoadPath.mountain_start_end() + 1000.0, 1.0) + Vector3(0, 1.0, 0)
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	_streamer.update_now()
	_check("appearing on Mountain Drive builds it at once", _streamer.ground_ready_at(at))
	await _frames(30)
	_check("...and you stand on it (y %.1f, road %.1f)" % [_player.global_position.y, RoadPath.centre(RoadPath.s_at(at)).y], _player.global_position.y > RoadPath.centre(RoadPath.s_at(at)).y - 1.0)
	_check("the far-off Black Forest is freed", not _streamer.regions.has("black_forest"))
	_check("the parked car's ground is there now: it's free to move", not car.freeze)


func _rescue() -> void:
	var s := RoadPath.mountain_start_end() + 1000.0
	_player.global_position = RoadPath.point(s, 0) + Vector3(0, -70, 0)
	await _frames(30)
	var l := RoadPath.local_of(_player.global_position)
	_check("fall below the world: put back on the road", _player.global_position.y > RoadPath.centre(s).y - 2.0 and absf(l.y) < 6.0)


func _gas_station() -> void:
	var gs := RoadPath.s_at(RoadPath.stretched(RoadPath.GAS_STATION_AT))
	_player.global_position = RoadPath.point(gs, 2.0) + Vector3(0, 1.0, 0)
	_streamer.update_now()
	await _frames(10)
	var region: RoadRegion = _streamer.regions.get("mountain_start")
	_check("Mountain Start is loaded at the gas station", region != null and region.ready_to_use)
	if region == null:
		return
	var gas := region.get_node_or_null("GasStation") as Node3D
	_check("Mountain Start has a gas station", gas != null)
	if gas:
		var pumps := gas.find_children("*", "FuelPump", true, false)
		_check("...with 2 pumps and a shop counter", pumps.size() == 2 and gas.find_children("*", "ShopCounter", true, false).size() == 1)
		var l := RoadPath.local_of(gas.global_position)
		_check("...on the right-hand side of the road", l.y > 8.0)
	var labels := get_tree().get_nodes_in_group("places").map(func(m: Node) -> String: return str(m.get_meta("label", "")))
	_check("the Beach turn-off and the gas station are debug-menu places", "Beach" in labels and "Mountain Start gas station" in labels)


## Walks the paths of the six pretty places in the Black Forest (under the fallen giants), and out of
## the ponds on both sides.
func _pretty_places() -> void:
	for q: Dictionary in RoadRegion.spots():
		var name_: String = "%s at %.0f m" % [q.what, q.s]
		var path: Array = [Vector2(-34, 3), Vector2(-21, 14), Vector2(-8, 19.5), Vector2(8, 19.5), Vector2(21, 14), Vector2(34, 3)]
		_check("walk the path of the " + name_, await _walk(q, path))
		if q.r > 0.0:
			for way: float in [-1.0, 1.0]:
				var out: Array = [Vector2(0, RoadRegion.SPOT_U + way * 2.5), Vector2(0, RoadRegion.SPOT_U + way * (q.r + 2.5))]
				_check("wade out of the pond (%s, %s side)" % [name_, "road" if way < 0.0 else "far"], await _walk(q, out))


func _walk(q: Dictionary, stops: Array) -> bool:
	var put := func(v: Vector2) -> Vector3:
		var p := RoadPath.point(q.s + v.x, v.y * q.side)
		p.y = RoadRegion.height(q.s + v.x, v.y * q.side)
		return p
	_player.global_position = put.call(stops[0]) + Vector3(0, 0.5, 0)
	_player.velocity = Vector3.ZERO
	_streamer.update_now()
	await _frames(20)
	for i in range(1, stops.size()):
		var to: Vector3 = put.call(stops[i])
		var there := false
		Input.action_press("move_forward")
		for f in 900:
			var d := to - _player.global_position
			if Vector2(d.x, d.z).length() < 1.0:
				there = true
				break
			_player.rotation.y = atan2(-d.x, -d.z)
			await get_tree().physics_frame
		Input.action_release("move_forward")
		if not there:
			var l := RoadPath.local_of(_player.global_position)
			print("  stuck at ", Vector2(l.x - q.s, l.y * q.side).snapped(Vector2.ONE * 0.1), " on the way to ", stops[i])
			return false
	return true


## Drives from the edge of town to the City gate, steering along the road.
func _drive() -> void:
	var car: Car = _town.get_node("StarterCar")
	var s0 := 40.0
	var f := RoadPath.forward(s0)
	_player.global_position = RoadPath.point(s0, 0) + Vector3(0, 1, 0)
	_streamer.update_now()
	await _frames(5)
	car.place(RoadPath.point(s0, 1.8) + Vector3(0, 0.6, 0), atan2(f.x, f.z))
	await _frames(10)
	car.interact(_player)
	await _frames(5)
	_check("in the car at the start of the road", _player.car == car)
	var fuel_before := car.fuel
	var t := 0.0
	var worst_u := 0.0
	var worst_drop := 0.0
	var no_ground := 0
	var end_s := RoadPath.length() - 25.0
	while t < 600.0:
		var l := RoadPath.local_of(car.global_position)
		if l.x >= end_s:
			break
		# Steer towards a point ahead on the right-hand lane; keep about 20 m/s.
		var ahead := RoadPath.point(l.x + 14.0, 2.0)
		var to := ahead - car.global_position
		var heading := car.global_basis.z
		var turn := atan2(heading.cross(to).y, heading.dot(to))
		Input.action_release("move_left")
		Input.action_release("move_right")
		var steer := clampf(turn * 2.5, -1.0, 1.0)
		if steer > 0.02:
			Input.action_press("move_left", steer)
		elif steer < -0.02:
			Input.action_press("move_right", -steer)
		var speed := car.linear_velocity.length()
		if speed < 20.0:
			Input.action_press("move_forward", 1.0)
		else:
			Input.action_release("move_forward")
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if l.x > 60.0:
			worst_u = maxf(worst_u, absf(l.y))
			worst_drop = maxf(worst_drop, RoadPath.centre(l.x).y - car.global_position.y)
			if not _streamer.ground_ready_at(car.global_position):
				no_ground += 1
		if fmod(t, 60.0) < 1.0 / 60.0:
			print("  drive: %.0f s, s=%.0f of %.0f, regions %s" % [t, l.x, RoadPath.length(), _streamer.regions.keys()])
	for a in ["move_forward", "move_left", "move_right"]:
		Input.action_release(a)
	var made_it := RoadPath.local_of(car.global_position).x >= end_s
	_check("drove all the way to the City gate (%.1f min)" % (t / 60.0), made_it)
	_check("the drive takes 3.5-7 minutes", t > 210.0 and t < 420.0)
	_check("stayed on the road the whole way (widest %.1f m off centre)" % worst_u, worst_u < RoadPath.ROAD_HALF + 1.5)
	_check("never sank below the road (worst %.2f m)" % worst_drop, worst_drop < 1.0)
	_check("the ground ahead was always loaded in time", no_ground == 0)
	_check("used under a tank of fuel (%.0f%%)" % ((fuel_before - car.fuel) * 100.0), car.fuel > 0.0)
	_check("by the City gate, only Mountain Drive and the City are loaded", _streamer.regions.keys() == ["mountain_drive"] and _streamer.city != null)


func _until(cond: Callable, seconds: float) -> void:
	var n := int(seconds * 60.0)
	for i in n:
		if cond.call():
			return
		await get_tree().physics_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_fails += 1
