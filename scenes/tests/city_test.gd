extends Node
## Automated test for the City (Phase 15): it loads near you and goes away when you leave, you
## stand on it, the walk-in buildings and their counters, the shady district's wall with its one
## gate, people walking about, parked cars, the fall rescue, and driving in from Mountain Drive to
## the roundabout.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/city_test.tscn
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
	_plan()
	await _buildings()
	await _shady()
	await _people()
	await _rescue()
	await _drive_in()
	await _leaving()
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _city() -> City:
	return _streamer.city


func _go(local: Vector3) -> void:
	_player.global_position = City.to_world(local)
	_player.velocity = Vector3.ZERO
	_streamer.update_now()
	await _frames(20)


func _loading() -> void:
	_check("in Smalltowne, the City isn't loaded", _city() == null)
	var labels := get_tree().get_nodes_in_group("places").map(func(m: Node) -> String: return str(m.get_meta("label", "")))
	var missing := City.PLACES.filter(func(p: Array) -> bool: return not (p[0] in labels))
	_check("every City place is in the debug menu, even before it's loaded (%d missing)" % missing.size(), missing.is_empty())
	var car: Car = _town.get_node("CityCarA")
	_check("the City's parked cars wait, frozen, while it isn't loaded", car.freeze)
	await _go(City.place("City") + Vector3(0, 0.7, 0))
	await _frames(30)
	_check("appearing in the City builds it at once", _city() != null and _city().ready_to_use)
	_check("...and you stand on it", _player.is_on_floor() and absf(City.to_city(_player.global_position).y) < 1.0)
	_check("the parked cars are free to move now", not car.freeze)
	_check("the streets are lined with buildings (%d)" % _city().find_children("Building*", "", false, false).size(), _city().find_children("Building*", "", false, false).size() > 250)
	_check("the Statue of the King stands on the market square", _city().get_node_or_null("StatueOfTheKing") != null)
	_check("...with the market hall and its belfry", _city().get_node_or_null("MarketHall") != null and _city().get_node_or_null("Belfry") != null)
	var gates := _city().find_children("Gate*", "", false, false)
	_check("the wall has a gate for every road out (%d)" % gates.size(), gates.size() == 7 and _city().get_node_or_null("GateWest") != null)
	# Every landmark stands inside the wall and on dry ground, and so does every place you can go to.
	var wet: Array = []
	for b: Node in _city().find_children("*", "Node3D", true, false):
		if not b.has_meta("size"):
			continue
		var size: Vector2 = b.get_meta("size")
		for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
			var p := City.to_city((b as Node3D).to_global(corner * Vector3(size.x, 0, size.y) * 0.5))
			if not City.inside_wall(Vector2(p.x, p.z)) or City.water_distance(Vector2(p.x, p.z)) < 0.5:
				wet.append(b.name)
				break
	for p: Array in City.PLACES + City.CARS:
		var at := City.at3(p[1])
		if not City.inside_wall(Vector2(at.x, at.z)) or City.water_distance(Vector2(at.x, at.z)) < 1.0:
			wet.append(p[0])
	for s: Vector3 in StoryDirector.STREET:
		var at := City.at3(s)
		if City.water_distance(Vector2(at.x, at.z)) < 1.0:
			wet.append("a street-fight spot")
	_check("every landmark and place is inside the wall and dry %s" % str(wet), wet.is_empty())


## The plan, checked again in the game as it was built: no house or building overlaps another, none
## stands on a street, in the water, in the wall or on a place that should be open, and every house
## has a street at its door.
func _plan() -> void:
	var boxes: Array = []  # [name, corners, middle, reach]
	for b: Node in _city().find_children("*", "Node3D", true, false):
		var size := Vector2.ZERO
		if b.has_meta("plot"):
			size = b.get_meta("plot")
		elif b.has_meta("size"):
			size = b.get_meta("size")
		else:
			continue
		var c: Array = []
		for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var l := City.to_city((b as Node3D).to_global(Vector3(k.x * size.x, 0, k.y * size.y) * 0.5))
			c.append(Vector2(l.x, l.z))
		boxes.append([String(b.name), c, (c[0] + c[2]) * 0.5, size.length() * 0.5, b.has_meta("plot")])
	var over: Array = []
	for i in boxes.size():
		for j in range(i + 1, boxes.size()):
			if (boxes[i][2] as Vector2).distance_to(boxes[j][2]) < boxes[i][3] + boxes[j][3] and _overlap(boxes[i][1], boxes[j][1], 0.05):
				over.append("%s and %s" % [boxes[i][0], boxes[j][0]])
	_check("no building overlaps another (%d buildings checked) %s" % [boxes.size(), str(over.slice(0, 8))], over.is_empty() and boxes.size() > 450)
	var bad: Array = []
	var lost: Array = []
	for b: Array in boxes:
		var c: Array = b[1]
		for i in 25:
			var p: Vector2 = (c[0] as Vector2).lerp(c[1], (i % 5) / 4.0).lerp((c[3] as Vector2).lerp(c[2], (i % 5) / 4.0), floorf(i / 5.0) / 4.0)
			if City._in_a_road(p.move_toward(b[2], 0.7)) or City.water_distance(p) < 0.3 or not City.inside_wall(p, 2.0) or City.SQUARE.has_point(p):
				bad.append("%s at %s" % [b[0], (b[2] as Vector2).round()])
				break
		if b[4]:  # a terrace house: from its front door to the nearest street
			var front: Vector2 = ((c[2] as Vector2) + c[3]) * 0.5
			var out := front + (front - (b[2] as Vector2)).normalized() * 2.4
			if not City._in_a_road(out) and not City.SQUARE.grow(1.0).has_point(out):
				lost.append("%s at %s" % [b[0], (b[2] as Vector2).round()])
	_check("none stands on a street, in the water, in the wall or on the square %s" % str(bad.slice(0, 8)), bad.is_empty())
	_check("every house has a street at its door %s" % str(lost.slice(0, 8)), lost.is_empty())
	var club := boxes.filter(func(b: Array) -> bool: return City.CLUB_GROUND.has_point(b[2]))
	_check("only the Nightclub stands on its own ground %s" % str(club.map(func(b: Array) -> String: return b[0])), club.size() == 1)
	_check("the market has its stalls (%d)" % _city().find_children("Stall*", "", false, false).size(), _city().find_children("Stall*", "", false, false).size() == CityPlan.STALLS.size())


## Do two turned boxes overlap by more than `slack` metres?
func _overlap(a: Array, b: Array, slack: float) -> bool:
	for e: Array in [[a[0], a[1]], [a[1], a[2]], [b[0], b[1]], [b[1], b[2]]]:
		var axis: Vector2 = ((e[1] as Vector2) - (e[0] as Vector2)).normalized()
		var pa: Array = a.map(func(p: Vector2) -> float: return p.dot(axis))
		var pb: Array = b.map(func(p: Vector2) -> float: return p.dot(axis))
		if minf(pa.max(), pb.max()) - maxf(pa.min(), pb.min()) < slack:
			return false
	return true


## Stop at MagicBurger's window and order; and the lane, the terrace's middle and the bays are free.
func _burger_lane() -> void:
	var b: Node3D = _city().get_node("Burgers")
	var car: Car = null
	for c: Node in get_tree().get_nodes_in_group("cars"):
		if c is Car and (c as Car).name == "CityCarA":
			car = c
	_check("a car to try the drive-through with", car != null)
	if car:
		await _go(City.place("Burgers") + Vector3(0, 0.3, 0))
		var home := car.global_transform
		car.place(b.to_global(Vector3(-10.25, 0.3, -0.5)), b.global_rotation.y)
		await _frames(30)
		_check("stopped at the City's drive-through: 'Order'", car.inside_prompt() == "Order")
		car.global_transform = home
		await _frames(5)
	var space := _player.get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	box.size = Vector3(2.2, 1.2, 2.2)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	var hit: Array = []
	var spots: Array = []
	for p: Vector2 in [Vector2(10.25, 19), Vector2(10.25, 8), Vector2(10.25, 0), Vector2(10.25, -9.25), Vector2(5, -9.25), Vector2(0, -9.25), Vector2(-5, -9.25), Vector2(-10.25, -9.25),
			Vector2(-10.25, -4), Vector2(-10.25, 4), Vector2(-10.25, 12), Vector2(0, 8), Vector2(0, 14)]:
		spots.append(b.to_global(Vector3(p.x, 1.0, p.y)))
	for shop: Array in [["NightShop", [10.5, 12.0]], ["NightShopEast", [11.0, 13.0]]]:
		for z: float in shop[1]:
			for x: float in [-7.5, -4.5, -1.5, 1.5, 4.5, 7.5]:
				spots.append((_city().get_node(shop[0]) as Node3D).to_global(Vector3(x, 1.0, z)))
	for at: Vector3 in spots:
		q.transform = Transform3D(b.global_basis, at)
		for h: Dictionary in space.intersect_shape(q):
			if h.collider != _player and not h.collider is NPC and not h.collider is Car:
				hit.append("%s at %s" % [h.collider.name, City.to_city(at).round()])
	for shop: String in ["Burgers", "NightShop", "NightShopEast", "ShadyNightShop"]:
		var n: Node3D = _city().get_node(shop)
		var on := _city()._taken.any(func(r: Rect2) -> bool: return r.has_point(Vector2(n.position.x, n.position.z)))
		_check("no trees or bushes grow in %s" % shop, on)
	_check("the lane, the terrace's middle and the parking spaces are free %s" % str(hit), hit.is_empty())


func _buildings() -> void:
	var c := _city()
	for walk_in: Array in [["Hospital", ""], ["Inn", "InnBar"], ["ArmsShop", ""], ["Burgers", "MagicBurger"], ["NightShop", "MysticalEast"], ["NightShopEast", "MysticalEast"], ["ShadyNightShop", "MysticalEast"],
			["KnightHall", ""], ["WizardGuild", ""], ["GentlemansClub", "ClubBar"], ["ShadyInn", "ShadyInnBar"], ["StrangePotions", "StrangePotions"], ["Squat", ""]]:
		var b := c.get_node_or_null(walk_in[0]) as Node3D
		var ok := b != null
		if ok and walk_in[1] != "":
			ok = b.get_node_or_null(walk_in[1]) is ShopCounter
		_check("walk in: %s%s" % [walk_in[0], " (with its counter)" if walk_in[1] != "" else ""], ok)
	_check("Knight Hall has 3 training dummies", c.get_node("KnightHall").find_children("TrainingDummy*", "", false, false).size() == 3)
	_check("the Inn has a room to rent", c.get_node("Inn").get_node_or_null("InnBed") != null)
	var pumps := c.find_children("*", "FuelPump", true, false)
	_check("two gas stations with working pumps (%d pumps)" % pumps.size(), pumps.size() == 4)
	for front: String in ["TownHall", "Nightclub", "GreedyGoblin", "CamelotCuts", "CityJobCenter", "PotionSeller", "ClothesShop", "ArmourShop", "Workshop", "IllegalJobs"]:
		_check("front: " + front, c.get_node_or_null(front) != null)
	await _burger_lane()
	# The canals: a road crosses on a bridge; fall in and you wade (slowly) and can walk out.
	await _go(Vector3(0, 1.0, 52))
	await _frames(30)
	var on_bridge := City.to_city(_player.global_position)
	_check("the South road crosses the Reie on a bridge (y %.2f)" % on_bridge.y, on_bridge.y > -0.1 and _player.wading == 0)
	await _go(Vector3(-66, 0.5, 18))
	await _frames(40)
	var wet_at := City.to_city(_player.global_position)
	_check("in the canal you're in the water (y %.2f), wading" % wet_at.y, wet_at.y < City.WATER_Y and _player.wading > 0)
	_player.rotation.y = City.yaw() + atan2(-1.0, 0.0)
	Input.action_press("move_forward")
	await _seconds(5.0)
	Input.action_release("move_forward")
	var out := City.to_city(_player.global_position)
	_check("...and you can walk out up the bank (y %.2f, %.1f m east)" % [out.y, out.x + 66.0], out.y > -0.05 and _player.wading == 0 and out.x > -59.5)
	# Walk into every walk-in building through its door (the Club at night; Knight Hall while it's open).
	Clock.set_stage(Clock.Stage.NIGHT)
	for walk_in: String in ["Hospital", "Inn", "ArmsShop", "Burgers", "NightShop", "NightShopEast", "KnightHall", "WizardGuild", "GentlemansClub", "ShadyInn", "ShadyNightShop", "StrangePotions", "Squat"]:
		var b: Node3D = c.get_node(walk_in)
		var size: Vector2 = b.get_meta("size")
		var door := b.get_node_or_null("Door") as VenueDoor
		if door:
			door.refresh()
			if door.is_shut:
				continue
		_player.global_position = b.to_global(Vector3(0, City.WALK_TOP + 0.6, size.y * 0.5 + 3.0))
		_player.velocity = Vector3.ZERO
		_player.rotation.y = b.global_rotation.y
		await _frames(5)
		Input.action_press("move_forward")
		await _seconds(2.5)
		Input.action_release("move_forward")
		var l := b.to_local(_player.global_position)
		_check("you can walk into %s (%.1f m in)" % [walk_in, size.y * 0.5 - l.z], l.z < size.y * 0.5 - 1.5)
	Clock.set_stage(Clock.Stage.MIDDAY)
	# Wizard Guild's stairs take you up to the Sanctum.
	var whq: Node3D = c.get_node("WizardGuild")
	_player.global_position = whq.to_global(Vector3(12.5, City.WALK_TOP + 0.6, 14.5))
	_player.velocity = Vector3.ZERO
	_player.rotation.y = whq.global_rotation.y
	await _frames(5)
	Input.action_press("move_forward")
	await _seconds(6.0)
	Input.action_release("move_forward")
	var upstairs := whq.to_local(_player.global_position)
	_check("you can walk up Wizard Guild's stairs to the Sanctum (y %.1f)" % upstairs.y, upstairs.y > City.SANCTUM_FLOOR - 0.3)
	# The Gentleman's Club only opens at night.
	var door: VenueDoor = c.get_node("GentlemansClub/Door")
	door.refresh()
	_check("the Gentleman's Club is shut at midday", door.is_shut)
	Clock.set_stage(Clock.Stage.NIGHT)
	door.refresh()
	_check("...and open at night", not door.is_shut)
	Clock.set_stage(Clock.Stage.MIDDAY)


func _shady() -> void:
	# Rays across the wall's west side every 10 m: only the gate lets you through.
	var space := _city().get_world_3d().direct_space_state
	var open_at: Array = []
	var z := City.SHADY.position.y + 5.0
	while z < City.SHADY.end.y - 4.0:
		var q := PhysicsRayQueryParameters3D.create(City.to_world(Vector3(City.SHADY.position.x - 9.0, 1.5, z)), City.to_world(Vector3(City.SHADY.position.x + 9.0, 1.5, z)))
		if space.intersect_ray(q).is_empty():
			open_at.append(z)
		z += 10.0
	_check("the shady district's wall has one way in, the gate (open at %s)" % str(open_at), not open_at.is_empty() and open_at.all(func(z: float) -> bool: return absf(z - City.GATE_Z) <= City.GATE_W * 0.5))
	for z2: float in [City.SHADY.position.y, City.SHADY.end.y]:
		var q := PhysicsRayQueryParameters3D.create(City.to_world(Vector3(City.SHADY.get_center().x, 1.5, z2 - 8.0)), City.to_world(Vector3(City.SHADY.get_center().x, 1.5, z2 + 8.0)))
		q.collide_with_areas = false
		_check("...and walls on the %s side" % ("north" if z2 < 0.0 else "south"), not space.intersect_ray(q).is_empty())


func _people() -> void:
	var npcs := _city().find_children("*", "NPC", false, false)
	var shady := npcs.filter(func(n: NPC) -> bool: return n.npc_id.begins_with("shady_"))
	_check("people in the City (%d)" % npcs.size(), npcs.size() >= 28)
	var inside := shady.filter(func(n: NPC) -> bool:
		var l := City.to_city(n.global_position)
		return City.SHADY.has_point(Vector2(l.x, l.z)))
	_check("%d shady types, all behind the wall" % shady.size(), shady.size() == City.SHADY_TYPES and inside.size() == shady.size())
	# The walkers near you (far away they rest, hidden).
	_player.global_position = City.to_world(City.place("City") + Vector3(0, 0.5, 0))
	await _seconds(2.0)
	_check("people far away rest", npcs.any(func(n: NPC) -> bool: return not n.visible))
	var walkers: Array = _city()._strollers.map(func(s: Array) -> NPC: return s[0]).filter(func(n: Variant) -> bool: return is_instance_valid(n) and n.visible)
	var before := walkers.map(func(n: NPC) -> Vector3: return n.global_position)
	await _seconds(20.0)
	var moved := 0
	for i in walkers.size():
		if is_instance_valid(walkers[i]) and (walkers[i] as NPC).global_position.distance_to(before[i]) > 4.0:
			moved += 1
	_check("they walk about (%d of %d moved)" % [moved, walkers.size()], walkers.size() >= 8 and moved >= walkers.size() / 2)


func _rescue() -> void:
	_player.global_position = City.to_world(Vector3(0, -110, 100))  # under the plateau
	_player.velocity = Vector3.ZERO
	await _frames(30)
	var l := City.to_city(_player.global_position)
	_check("fall through the City: put back at its gate (%s)" % str(l.snapped(Vector3.ONE)), l.y > -2.0 and l.x < City.ENTRY.x + 40.0)


## From the end of Mountain Drive, in through the gate and along the west road to the roundabout.
func _drive_in() -> void:
	var car: Car = _town.get_node("StarterCar")
	var s0 := RoadPath.length() - 160.0
	var f := RoadPath.forward(s0)
	_player.global_position = RoadPath.point(s0, -3.0) + Vector3(0, 1, 0)
	_streamer.update_now()
	await _frames(5)
	car.place(RoadPath.point(s0, 2.0) + Vector3(0, 0.6, 0), atan2(f.x, f.z))
	await _frames(10)
	car.interact(_player)
	await _frames(5)
	var route: Array[Vector3] = []
	for i in 30:  # the last of the road, then the west road's centre line (right-hand lane)
		route.append(RoadPath.point(RoadPath.length() - 150.0 + i * 5.0, 2.0))
	var west: Array = City.street_line("West")
	for k in west.size() - 1:
		var a: Vector2 = west[k]
		var b: Vector2 = west[k + 1]
		var d := (b - a).normalized()
		var steps := int(a.distance_to(b) / 5.0)
		for j in steps:
			var p := a + d * j * 5.0 + Vector2(-d.y, d.x) * 2.0
			route.append(City.to_world(Vector3(p.x, 0, p.y)))
	var t := 0.0
	var next := 0
	var lowest := 0.0
	while t < 120.0 and next < route.size():
		while next < route.size() and car.global_position.distance_to(route[next]) < 12.0:
			next += 1
		if next >= route.size():
			break
		var to := route[next] - car.global_position
		var heading := car.global_basis.z
		var steer := clampf(atan2(heading.cross(to).y, heading.dot(to)) * 2.5, -1.0, 1.0)
		Input.action_release("move_left")
		Input.action_release("move_right")
		if steer > 0.02:
			Input.action_press("move_left", steer)
		elif steer < -0.02:
			Input.action_press("move_right", -steer)
		if car.linear_velocity.length() < 14.0:
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if City.contains(car.global_position):
			lowest = minf(lowest, City.to_city(car.global_position).y)
	for a in ["move_forward", "move_left", "move_right"]:
		Input.action_release(a)
	var l := City.to_city(car.global_position)
	_check("drove in from Mountain Drive to the roundabout (%.0f s, at %s)" % [t, str(Vector2(l.x, l.z).snapped(Vector2.ONE))], next >= route.size() and Vector2(l.x, l.z).length() < 60.0)
	_check("...without sinking into the City (lowest %.2f m)" % lowest, lowest > -0.5)
	car.interact(_player)
	await _frames(10)


func _leaving() -> void:
	_player.global_position = Vector3(0, 1, 20)
	_player.velocity = Vector3.ZERO
	_streamer.update_now()
	await _frames(5)
	_check("back in Smalltowne, the City is freed", _city() == null and _town.get_node_or_null("City") == null)


func _seconds(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().physics_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_fails += 1
