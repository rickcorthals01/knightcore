extends Node
## Automated test for Phase 30: the workshops' upgrades and paint (and that saves keep them), and
## traffic on the road and in the City.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/traffic_test.tscn
## Windowed with "-- <folder>" it takes pictures too.

var _fails := 0
var _town: Node3D
var _player: Player
var _streamer: RegionStreamer
var _car: Car
var _dir := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_cmdline_user_args().size() > 0:
		_dir = OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	GameState.set_flag("made_character", true)
	GameState.set_flag("has_car_keys", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	RoadEvents.enabled = false
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	_streamer = _town.get_node("Regions")
	_car = _town.get_node("StarterCar")
	Player.pretend_captured = true
	await _frames(30)
	await _workshop()
	await _road()
	await _city()
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _workshop() -> void:
	var bench: WorkshopBench = _town.get_node("NorthWestRoad/Globbys/WorkshopBench")
	var red: Car = _town.get_node("RedCar")
	var spot := bench.global_position + bench.global_basis.z * 5.0 + Vector3.UP * 0.3
	_player.global_position = spot + bench.global_basis.x * -4.0
	red.place(spot, bench.global_rotation.y)
	await _frames(20)
	GameState.set_flag("has_car_keys", false)
	bench.interact(_player)
	_check("someone else's car can't be upgraded", _player.get_node_or_null("WorkshopUI") == null)
	GameState.set_flag("has_car_keys")
	red.place(Vector3(0, 0.5, 60), 0.0)
	_car.place(spot, bench.global_rotation.y)
	await _frames(20)
	Clock.set_stage(Clock.Stage.MIDNIGHT)
	bench.interact(_player)
	_check("closed at night", _player.get_node_or_null("WorkshopUI") == null)
	Clock.set_stage(Clock.Stage.MIDDAY)
	bench.interact(_player)
	var ui := _player.get_node_or_null("WorkshopUI") as WorkshopUI
	_check("your own car: the menu opens and the game pauses", ui != null and ui.visible and get_tree().paused)
	PlayerStats.money = 50
	_check("no money, no upgrade", not ui.buy_upgrade("engine") and _car.upgrade("engine") == 0)
	PlayerStats.money = 1000
	_check("three engine levels cost 60 + 120 + 180", ui.buy_upgrade("engine") and ui.buy_upgrade("engine") and ui.buy_upgrade("engine") and PlayerStats.money == 640)
	_check("  and that's the most", not ui.buy_upgrade("engine") and PlayerStats.money == 640)
	ui.buy_upgrade("armour")
	ui.buy_upgrade("tank")
	_check("paint costs 20", ui.buy_paint("Red") and PlayerStats.money == 500 and _car.paint.is_equal_approx(WorkshopUI.PAINTS["Red"]))
	_check("  the same paint twice isn't sold", not ui.buy_paint("Red") and PlayerStats.money == 500)
	await _shot("traffic_1_menu")
	ui.close()
	_check("closing it carries on", not get_tree().paused)
	_car.take_damage(50.0)
	_check("armour: less damage (health %.0f)" % _car.health, is_equal_approx(_car.health, 60.0))
	_car.repair()
	# Faster, and the rest of the cars aren't.
	_check("the engine lifts the top speed (%.1f)" % _car.top_speed(), _car.top_speed() > Car.MAX_SPEED * 1.3 and is_equal_approx(red.top_speed(), Car.MAX_SPEED))
	# A save and back.
	var world: Dictionary = JSON.parse_string(JSON.stringify(SaveSystem._world_data(_player)))
	_car.upgrades = {}
	_car.repaint(Car.STOCK_PAINT)
	SaveSystem.pending_world = world
	SaveSystem.just_loaded = true
	SaveSystem.apply_world(_town)
	SaveSystem.just_loaded = false
	await _frames(3)
	_check("a save keeps the upgrades and the paint", _car.upgrade("engine") == 3 and _car.upgrade("tank") == 1 and _car.paint.to_html(false) == (WorkshopUI.PAINTS["Red"] as Color).to_html(false))
	await _shot("traffic_2_red")


func _road() -> void:
	var s := RoadPath.length() * 0.5
	_player.global_position = RoadPath.point(s, 7.0) + Vector3(0, 0.6, 0)
	_player.velocity = Vector3.ZERO
	_streamer.update_now()
	await _frames(600)
	var cars := _cars(false)
	_check("traffic on the road (%d)" % cars.size(), cars.size() >= 2 and cars.size() <= Traffic.ROAD_CARS)
	var wrong := 0
	var off := 0
	for c: TrafficCar in cars:
		var l := RoadPath.local_of(c.global_position)
		if l.y * c.way < 0.5 or absf(l.y) > RoadPath.ROAD_HALF:
			wrong += 1
		if c.global_basis.z.dot(RoadPath.forward(l.x) * c.way) < 0.95 or absf(c.global_position.y - RoadPath.centre(l.x).y) > 0.3:
			off += 1
	_check("  they keep right (%d don't)" % wrong, wrong == 0)
	_check("  nose first, on the road (%d aren't)" % off, off == 0)
	# One comes at you: it stops.
	for c: TrafficCar in cars:
		c.free()
	_town.get_node("Traffic").set_physics_process(false)
	await _frames(40)
	var t := TrafficCar.new()
	t.curve = RoadPath.curve()
	t.at = s - 60.0
	t.to = RoadPath.length()
	_town.add_child(t)
	_player.global_position = RoadPath.point(s, 2.0) + Vector3(0, 0.3, 0)
	var start := _player.global_position
	await _frames(60)
	_player.rotation.y = atan2(RoadPath.forward(s).x, RoadPath.forward(s).z)
	await _frames(420)
	var gap := t.global_position.distance_to(_player.global_position) - Car.LENGTH * 0.5
	_check("a car stops for you (%.1f m away, %.1f m/s)" % [gap, t.speed], t.speed < 0.1 and gap > 0.4 and gap < 9.0 and _player.global_position.distance_to(start) < 0.5)
	await _shot("traffic_3_road")
	_player.global_position = RoadPath.point(s, 8.0) + Vector3(0, 0.6, 0)
	await _frames(120)
	_check("  and drives on when you step aside (%.1f m/s)" % t.speed, t.speed > 5.0)
	# At the end of its stretch it turns round.
	t.to = t.at + 30.0
	await _frames(360)
	_check("  at the end it turns back", t.way == -1 and t.global_basis.z.dot(RoadPath.forward(t.at)) < -0.9)
	t.free()


func _city() -> void:
	_player.global_position = City.to_world(City.place("City") + Vector3(0, 0.7, 0))
	_player.velocity = Vector3.ZERO
	_streamer.update_now()
	await _until(func() -> bool: return _streamer.city != null and _streamer.city.ready_to_use, 40.0)
	await _frames(30)
	# Drive a car-sized box round every loop: nothing solid in the way.
	var space := _player.get_world_3d().direct_space_state
	var people: Array[RID] = []  # they walk on by themselves
	for n: Node in get_tree().get_nodes_in_group("npcs"):
		people.append((n as CollisionObject3D).get_rid())
	var loops := Traffic.city_loops()
	for i in loops.size():
		var c := loops[i]
		var l := c.get_baked_length()
		var hits: Array[String] = []
		var sharp := 0.0
		var s := 0.0
		while s < l:
			var d := c.sample_baked(fposmod(s + 4.0, l), true) - c.sample_baked(fposmod(s - 4.0, l), true)
			var d2 := c.sample_baked(fposmod(s + 7.0, l), true) - c.sample_baked(fposmod(s - 1.0, l), true)
			sharp = maxf(sharp, d.angle_to(d2))
			d.y = 0
			d = d.normalized()
			var p := c.sample_baked(s, true) + Vector3(-d.z, 0, d.x) * 1.8
			var down := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.5, p + Vector3.DOWN * 4.0, 1)
			down.exclude = people
			var g := space.intersect_ray(down)
			if g.is_empty() or absf(g.position.y - p.y) > 1.6:
				hits.append("no ground at %s" % City.to_city(p).round())
			else:
				var box := BoxShape3D.new()
				box.size = Vector3(1.7, 0.8, 4.2)
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = box
				q.transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), g.position + Vector3.UP * 1.1)
				for r: Dictionary in space.intersect_shape(q, 4):
					if r.collider is StaticBody3D:
						hits.append("%s at %s" % [r.collider.get_parent().name + "/" + r.collider.name, City.to_city(p).round()])
						break
			s += 3.0
		_check("City loop %d is clear: %.0f m, %d blocked, sharpest turn %.0f deg" % [i + 1, l, hits.size(), rad_to_deg(sharp)], hits.is_empty())
		for h in hits.slice(0, 12):
			print("      ", h)
	_town.get_node("Traffic").set_physics_process(true)
	var before := {}
	await _frames(900)
	for c: TrafficCar in _cars(true):
		before[c] = c.at
	_check("traffic in the City (%d)" % before.size(), before.size() >= 4 and before.size() <= Traffic.CITY_CARS)
	_check("  none left over from the road", _cars(false).is_empty())
	await _frames(600)
	var moved := 0
	var left := 0
	for c: Variant in before:
		if is_instance_valid(c):
			left += 1
			if absf((c as TrafficCar).at - float(before[c])) > 5.0:
				moved += 1
	_check("  it keeps moving (%d of %d)" % [moved, left], left == 0 or moved * 2 >= left)
	if _dir != "":
		var near: TrafficCar = _cars(true)[0]
		for c: TrafficCar in _cars(true):
			if c.global_position.distance_to(_player.global_position) < near.global_position.distance_to(_player.global_position):
				near = c
		_player.global_position = near.global_transform * Vector3(5.0, 0.5, 10.0)
		var to := near.global_position - _player.global_position
		_player.rotation.y = atan2(-to.x, -to.z)
		await _frames(20)
		await _shot("traffic_4_city")
	Clock.set_stage(Clock.Stage.NIGHT)
	for c: TrafficCar in _cars(true):
		c.free()
	await _frames(900)
	_check("fewer at night (%d)" % _cars(true).size(), _cars(true).size() <= Traffic.CITY_CARS / 2)
	_player.global_position = Vector3(0, 1.0, 30)
	_streamer.update_now()
	await _frames(90)
	_check("gone once you leave", _cars(true).is_empty())


func _cars(loops: bool) -> Array:
	return get_tree().get_nodes_in_group("traffic").filter(func(c: TrafficCar) -> bool: return c.loops == loops and not c.is_queued_for_deletion())


func _shot(label: String) -> void:
	if _dir == "":
		return
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir + label + ".png")


func _until(done: Callable, seconds: float) -> void:
	for i in int(seconds * 60.0):
		if done.call():
			return
		await get_tree().physics_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_fails += 1
