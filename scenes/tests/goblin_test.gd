extends Node
## Automated test for the Goblin Forest (GDD §33): it loads when you come near, you can walk in from
## Smalltowne and on to the Orc Camps, every path and all three river crossings work, you can climb the
## watchtower, and the goblins, boars and knights are where they should be.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/goblin_test.tscn

var _fails := 0
var _town: Node3D
var _player: CharacterBody3D
var _streamer: RegionStreamer


func _ready() -> void:
	Wildlife.enabled = false
	Traffic.enabled = false
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	_streamer = _town.get_node("Regions")
	await _frames(5)
	await _loading()
	await _paths()
	await _river()
	await _tower()
	await _treasure()
	await _people()
	await _joins()
	_player.global_position = RoadPath.point(330.0, 0.0) + Vector3.UP
	_streamer.update_now()
	await _frames(10)
	_check("far away, the forest is gone again", _streamer.goblins == null)
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _loading() -> void:
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_player.global_position = Vector3(60, 1, -10)
	_streamer.update_now()
	await _frames(5)
	_check("far off in town it isn't loaded", _streamer.goblins == null)
	_player.global_position = Vector3(-50, 1, 50)
	_streamer.update_now()
	for i in 2500:
		if _streamer.goblins and _streamer.goblins.ready_to_use:
			break
		await get_tree().process_frame
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	_check("nearby it loads in the background", _streamer.goblins != null and _streamer.goblins.ready_to_use)
	var names: Array = []
	for m: Node in get_tree().get_nodes_in_group("places"):
		names.append(m.get_meta("label", ""))
	for n: String in ["Goblin Forest", "Knights' camp", "Robbed wagon", "Toll bridge", "Goblin Town", "Junk Tower", "Glowing mushrooms", "Fallen giant", "Old watchtower", "Waterfall cave", "Boar pens", "Stepping stones", "Woodcutters", "War camp", "The dump", "Way to the orcs"]:
		_check("there's a place marker: " + n, n in names)
	for m: Node3D in get_tree().get_nodes_in_group("places"):
		if not _streamer.goblins.is_ancestor_of(m):
			continue
		var p := GoblinLand.to_map(m.global_position)
		_player.global_position = m.global_position + Vector3(0, 0.4, 0)
		_player.velocity = Vector3.ZERO
		await _frames(50)
		var now := GoblinLand.to_map(_player.global_position)
		_check("you can stand at %s" % m.get_meta("label", ""), now.distance_to(p) < 1.0 and _player.is_on_floor())
	_player.global_position = GoblinLand.level(Vector2(200, 100), -40.0)
	await _frames(90)
	_check("you're rescued from under the land", _player.global_position.y > GoblinLand.ORIGIN.y - 12.0)
	_player.global_position = GoblinLand.spot(Vector2(330, 60), 1.0)
	await _frames(30)
	_check("the forest's haze is there", DayNight.forest > 0.8)


func _paths() -> void:
	var names := ["main road", "north loop", "west path", "south loop", "way to the swamps", "cave trail", "hole in the fence", "trail to the dump"]
	for i in GoblinLand.TRACKS.size():
		var stops: Array = []
		for p: Vector2 in GoblinLand.TRACKS[i][0]:
			if p.x > 4.0 and p.x < 436.0 and p.y < 338.0:
				stops.append(GoblinLand.spot(p))
		_check("the %s can be walked" % names[i], await _walk(stops))
		stops.reverse()
		_check("...and back", await _walk(stops))
	_check("the gate to the Mud Swamps is open", await _walk([GoblinLand.spot(Vector2(260, 292)), GoblinLand.spot(Vector2(261, 318)), GoblinLand.spot(Vector2(260, 338))]))


func _river() -> void:
	# You can wade through it, and get out again, anywhere but at the falls.
	for i in range(2, GoblinLand.RIVER.size() - 3):
		var mid: Vector2 = (GoblinLand.RIVER[i] + GoblinLand.RIVER[i + 1]) * 0.5
		var side: Vector2 = ((GoblinLand.RIVER[i + 1] as Vector2) - (GoblinLand.RIVER[i] as Vector2)).orthogonal().normalized()
		var out := 0
		for s: float in [-1.0, 1.0]:
			for shift: float in [0.0, 5.0, -5.0]:  # (a rock may be in the way)
				if await _walk([GoblinLand.spot(mid), GoblinLand.spot(mid + side * s * 9.5 + side.orthogonal() * shift)], 300, false):
					out += 1
					break
		_check("you can get out of the river at %s" % mid.round(), out == 2)
	var a: Vector2 = GoblinLand.GIANT[0]
	var b: Vector2 = GoblinLand.GIANT[1]
	_player.global_position = GoblinLand.level((a + b) * 0.5, 2.5)
	await _frames(60)
	_check("you stand on the fallen giant, above the water", _player.global_position.y > 0.9 and _player.is_on_floor())


func _tower() -> void:
	var top := GoblinLand.spot(GoblinLand.TOWER)
	var start := deg_to_rad(38.0)
	var stops: Array = [GoblinLand.spot(GoblinLand.TOWER + Vector2.from_angle(start - 0.35) * 5.4)]
	for i in range(1, 41):
		var a := start + TAU * 2.55 * i / 40.0
		stops.append(top + Vector3(cos(a), 0, sin(a)) * 5.25)
	_check("you can climb the watchtower", await _walk(stops))
	_check("...all the way to the top (%.1f m)" % (_player.global_position.y - top.y), _player.global_position.y - top.y > 22.0)
	_check("...and stand on it", await _walk([_player.global_position, top + Vector3(0, 23.0, 0)], 600))
	_check("...still up there", _player.global_position.y - top.y > 22.0)


func _treasure() -> void:
	var chests := _streamer.goblins.find_children("TreasureChest*", "", true, false)
	_check("there's one treasure chest", chests.size() == 1)
	var chest := chests[0] as TreasureChest
	_check("you can walk into the cave", await _walk([GoblinLand.spot(Vector2(100, 26)), GoblinLand.spot(Vector2(98.5, 14.5))], 900))
	_check("...and reach it", _player.global_position.distance_to(chest.global_position) < 5.0)
	var had := PlayerStats.money
	chest.interact(_player)
	_check("it has silver in it", PlayerStats.money == had + 150)
	chest.interact(_player)
	_check("...once", PlayerStats.money == had + 150 and not chest.can_interact(_player))


func _people() -> void:
	var forest := _streamer.goblins
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_put(GoblinLand.KNIGHTS + Vector2(4, 12), 0.5)
	await _frames(150)
	var knights: Array = forest.crowd.people.get("knights", [])
	_check("3 knights (%d)" % knights.size(), knights.size() == 3)
	_check("...who are friendly and have something to say", knights.all(func(n: NPC) -> bool: return n.team == "town" and not n.one_liners.is_empty()))
	_check("nobody else is here with wildlife off", forest.crowd.people.size() == 1)
	var free: Array = forest.find_children("*", "", true, false).filter(func(n: Node) -> bool: return "price" in n and n.get("price") == 0)
	_check("there's one free bed (%d)" % free.size(), free.size() == 1)
	Wildlife.enabled = true
	for g: Array in GoblinForest.GROUPS:
		_put(g[1], 60.0)
		await _frames(200)
		var list: Array = forest.crowd.people.get(g[0], [])
		_check("%s: %d (%d)" % [g[0], g[3], list.size()], list.size() == g[3])
		var off: Array = list.filter(func(n: Variant) -> bool: return not is_instance_valid(n) or absf((n as NPC).global_position.y - GoblinLand.spot(GoblinLand.to_map((n as NPC).global_position)).y) > 2.4)
		_check("...on the ground", off.is_empty())
	_put(GoblinLand.WAR + Vector2(2, -2), 0.3)
	await _frames(150)
	_check("the war camp comes for you", (forest.crowd.people.war as Array).any(func(n: Variant) -> bool: return is_instance_valid(n) and (n as NPC).state == NPC.State.FIGHT))
	Wildlife.enabled = false
	await _frames(90)
	_check("they go when wildlife is off", forest.crowd.people.keys().all(func(k: String) -> bool: return k == "knights"))
	_player.process_mode = Node.PROCESS_MODE_INHERIT


func _joins() -> void:
	var town := Vector3(-70, 0.1, 70)
	var gate := GoblinLand.spot(Vector2(415, 60))
	_check("you can walk in from Smalltowne", await _walk([town, Vector3(-96, 0.1, 96), gate]))
	_check("...and back out", await _walk([gate, Vector3(-96, 0.1, 96), town]))
	var near := GoblinLand.spot(Vector2(22, 318))
	_player.global_position = near + Vector3.UP
	_streamer.update_now()
	for i in 2500:
		if _streamer.orcs and _streamer.orcs.ready_to_use:
			break
		await get_tree().process_frame
	_check("the Orc Camps load when you come near", _streamer.orcs != null and _streamer.orcs.ready_to_use)
	var there := OrcLand.spot(Vector2(440, 46))
	_check("you can walk on to the Orc Camps", await _walk([near, OrcLand.level(Vector2(460, 38), 0.2), there]))
	_check("...and back", await _walk([there, OrcLand.level(Vector2(460, 38), 0.2), near]))


func _put(p: Vector2, up: float) -> void:
	_player.global_position = GoblinLand.spot(p, up)
	_streamer.update_now()


## Walks between points (world). False if you get stuck.
func _walk(stops: Array, most: int = 1800, tell: bool = true) -> bool:
	_player.global_position = (stops[0] as Vector3) + Vector3(0, 0.9, 0)
	_player.velocity = Vector3.ZERO
	_streamer.update_now()
	await _frames(20)
	for i in range(1, stops.size()):
		var to: Vector3 = stops[i]
		var there := false
		Input.action_press("move_forward")
		for f in most:
			var d := to - _player.global_position
			if Vector2(d.x, d.z).length() < 1.2:
				there = true
				break
			_player.rotation.y = atan2(-d.x, -d.z)
			await get_tree().physics_frame
		Input.action_release("move_forward")
		if not there:
			if tell:
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = SphereShape3D.new()
				q.shape.radius = 1.0
				q.exclude = [_player.get_rid()]
				for up: float in [0.6, 1.6]:
					q.transform.origin = _player.global_position + Vector3(0, up, 0)
					for hit: Dictionary in _town.get_world_3d().direct_space_state.intersect_shape(q, 6):
						print("    by ", hit.collider.name, " ", hit.collider.get_parent().name)
				print("  stuck at ", GoblinLand.to_map(_player.global_position).snapped(Vector2.ONE * 0.1), " on the way to ", GoblinLand.to_map(to).snapped(Vector2.ONE * 0.1))
			return false
	return true


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_fails += 1
