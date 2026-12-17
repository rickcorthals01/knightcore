extends Node
## Hitting walls (GDD §43.1): every surface with every weapon gives a mark and a sound, the same spot gets
## worse, and real places know what they're made of. Run it in a window (it looks at what's drawn):
##   godot --screen 1 --path . --fixed-fps 60 res://scenes/tests/walls_test.tscn -- <folder for pictures>

var _fails := 0
var _town: Node3D
var _player: Player
var _combat: PlayerCombat
var _room: FightRoom
var _dir := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_cmdline_user_args().size() > 0:
		_dir = OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	GameState.set_flag("made_character", true)
	GameState.set_flag("has_car_keys", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	Traffic.enabled = false
	RoadEvents.enabled = false
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	_combat = _player.combat
	Player.pretend_captured = true
	await _frames(30)
	_sounds()
	await _real_places()
	await _car()
	await _wall_room()
	await _enemies()
	await _many()
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _sounds() -> void:
	var missing: Array[String] = []
	for type: String in Walls.COLORS:
		for kind: String in ["fist", "sword", "gun"]:
			if type != "cloth" and Sfx._find("%s_%s" % [type, kind]).size() < 3:
				missing.append(type + " " + kind)
	_check("three sounds for every surface and weapon %s" % [missing], missing.is_empty())


## What real things turn out to be.
func _real_places() -> void:
	var seen := {}
	var slowest := 0.0
	var ghosts := 0
	var hits := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 260:  # all over town, at eye height, in every direction
		var a := rng.randf() * TAU
		var from := Vector3(cos(a), 0, sin(a)) * rng.randf_range(4.0, 60.0) + Vector3.UP * 1.6
		var dir := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
		var t := Time.get_ticks_usec()
		var hit := Walls.find(_player, from, dir, 40.0)
		slowest = maxf(slowest, (Time.get_ticks_usec() - t) / 1000.0)
		if hit.is_empty():
			continue
		hits += 1
		seen[hit.type] = int(seen.get(hit.type, 0)) + 1
		if not hit.on is GeometryInstance3D:
			ghosts += 1
	print("  town: ", seen, "  slowest ", "%.1f ms" % slowest, "  no picture found: ", ghosts, " of ", hits)
	_check("the town is made of several things", seen.size() >= 3 and seen.has("wood"))
	_check("nearly always the thing you see", ghosts < hits * 0.12)
	_check("quick enough (%.1f ms at worst)" % slowest, slowest < 25.0)
	# Down at the ground, and a tree by the road.
	_check("the road's stones are stone", Walls.find(_player, Vector3(0, 1.6, 14.0), Vector3.DOWN, 3.0).get("type", "") == "stone")
	var s := 700.0
	_player.global_position = RoadPath.point(s, 0.0) + Vector3.UP * 0.5
	_town.get_node("Regions").update_now()
	await _frames(40)
	var found := {}
	var pic := Vector3.ZERO
	var pic_n := Vector3.ZERO
	for i in 120:
		var at := RoadPath.point(s + i - 60.0, 3.0) + Vector3.UP * 1.5
		var hit := Walls.find(_player, at, RoadPath.right(s + i - 60.0), 25.0)
		if hit:
			found[hit.type] = int(found.get(hit.type, 0)) + 1
			if hit.tree:
				pic = hit.at
				pic_n = hit.normal
	print("  forest: ", found)
	_check("the forest has trees of wood", found.has("wood") and pic != Vector3.ZERO)
	_check("  and the ground there is earth", Walls.find(_player, RoadPath.point(s, 8.0) + Vector3.UP * 2.0, Vector3.DOWN, 5.0).get("type", "") in ["earth", "leaves"])
	var stand := pic + pic_n * Vector3(1, 0, 1).normalized() * 2.2
	var floor_hit := Walls.find(_player, stand + Vector3.UP * 2.0, Vector3.DOWN, 8.0)
	_player.global_position = (floor_hit.at if floor_hit else stand) + Vector3.UP * 0.2
	await _frames(30)
	_look(pic - pic_n * Vector3(1, 0, 1).normalized() * 0.7 - Vector3.UP * 0.2)
	await _frames(2)
	_combat.set_weapon("sword")
	for i in 3:
		Walls.strike(_player, _player._camera.global_position, -_player._camera.global_basis.z, 2.4, "sword", false, 1.0 if i % 2 == 0 else -1.0)
	_check("chopping a tree: cuts and leaves", Walls.last.get("type", "") == "wood" and is_instance_valid(Walls.last.mark))
	await _frames(12)
	await _shot("walls_tree")


func _car() -> void:
	var car := _town.get_node("StarterCar") as Car
	_player.global_position = car.global_position - car.global_basis.z * 2.9 + Vector3.UP * 0.2
	_look(car.global_position + Vector3.UP * 0.75)
	await _frames(20)
	_look(car.global_position + Vector3.UP * 0.75)
	var health := car.health
	Sfx.last.clear()
	_combat.set_weapon("fists")
	await _combat._punch()
	_check("punching a car: metal, and a dent", Walls.last.get("type", "") in ["metal", "glass"] and Sfx.last.any(func(x: String) -> bool: return x in ["metal_fist", "glass_fist"]) and not Sfx.last.has("punch"))
	_check("  it still hurts the car", car.health < health)
	await _frames(5)
	await _shot("walls_car")
	car.repair()
	await _frames(3)
	_check("  a repair takes the dents out", not is_instance_valid(Walls.last.mark))


func _wall_room() -> void:
	var key := InputEventAction.new()
	key.action = "debug_menu"
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(5)
	for b: Node in _player.find_children("*", "Button", true, false):
		if (b as Button).text == "Wall room" and (b as Button).is_visible_in_tree():
			(b as Button).pressed.emit()
			break
	_room = FightRoom.here
	_check("F1 > Wall room takes you there", is_instance_valid(_room) and _player.global_position.distance_to(_room.global_position) < 40.0 and not UIManager.is_menu_open())
	await _frames(20)
	var want := {"Stone": "stone", "Plaster": "plaster", "Wood": "wood", "Tree": "wood", "Metal": "metal", "Earth": "earth", "Cloth": "cloth", "Bush": "leaves", "Glass": "glass", "Water": "water"}
	var wrong: Array[String] = []
	var no_mark: Array[String] = []
	for wall: String in want:
		var body := _room.get_node("Wall" + wall) as Node3D
		for kind: String in ["fist", "sword", "gun", "fire"]:
			Sfx.last.clear()
			var water := wall == "Water"
			var off := {"fist": -1.2, "sword": -0.5, "gun": 0.1, "fire": 1.1}[kind] as float
			var from := body.global_position + (Vector3(off, 1.5, 0) if water else Vector3(off, 0.0, -1.6))
			var type := Walls.strike(_player, from, Vector3.DOWN if water else Vector3.BACK, 2.4, kind)
			if type != want[wall] or (kind != "fire" and Sfx.last.is_empty()):
				wrong.append("%s %s: %s" % [wall, kind, type])
			if not want[wall] in ["water", "leaves"] and not is_instance_valid(Walls.last.mark):
				no_mark.append(wall + " " + kind)
	_check("every wall, every weapon: the right sound %s" % [wrong], wrong.is_empty())
	_check("  and a mark %s" % [no_mark], no_mark.is_empty())
	# The same spot.
	var stone := _room.get_node("WallStone") as Node3D
	var sizes: Array[float] = []
	for i in 5:
		Walls.strike(_player, stone.global_position + Vector3(1.2, 0.7, -1.6), Vector3.BACK, 2.4, "fist")
		sizes.append((Walls.last.mark as Decal).size.x)
	_check("the same spot gets worse, and then stops %s" % [sizes], sizes[0] < sizes[1] and sizes[1] < sizes[2] and sizes[2] < sizes[3] and sizes[4] == sizes[3])
	await _frames(8)
	for shot: Array in [["walls_1", -18.4, 3], ["walls_2", -4.6, 3], ["walls_3", 9.2, 3]]:
		_player.global_position = _room.to_global(Vector3(shot[1], 0.1, FightRoom.HALF - 5.4))
		_player.rotation = Vector3(0, PI, 0)
		_player._camera.rotation = Vector3.ZERO
		_player._head.rotation = Vector3.ZERO
		_combat.set_weapon("fists")
		await _frames(30)
		await _shot(shot[0])
	# For real, with your own hands.
	_player.global_position = _room.to_global(Vector3(-11.5, 0.1, FightRoom.HALF - 2.3))
	await _frames(10)
	Sfx.last.clear()
	await _combat._punch()
	_check("a real punch against the wooden wall", Sfx.last.has("wood_fist"))
	await _shot("walls_punch")
	_combat._cast_fireball()
	for i in 50:
		await get_tree().physics_frame
	_check("a real Fireball: a burn mark", Walls.last.get("kind", "") == "fire" and is_instance_valid(Walls.last.mark))
	await _shot("walls_fire")
	Walls.last = {}
	_player.rotation = Vector3.ZERO
	_player.global_position = _room.to_global(Vector3(0, 0.1, 10))
	await _frames(5)
	await _combat._punch()
	_check("in thin air: nothing", Walls.last.is_empty())


func _enemies() -> void:
	var n := FightRoom.make("templar")
	n.aggressive = false
	_room.add_child(n)
	n.global_position = _room.to_global(Vector3(-20.7, 0.1, FightRoom.HALF - 2.1))
	n.global_rotation.y = PI
	await _frames(10)
	n.target = _player
	Walls.last = {}
	n._land_attack(1.0, "quick")
	_check("an enemy who misses you hits the wall", Walls.last.get("type", "") == "stone")
	n.queue_free()


func _many() -> void:
	var wall := _room.get_node("WallPlaster") as Node3D
	var t := Time.get_ticks_usec()
	for i in 130:
		Walls.strike(_player, wall.global_position + Vector3(randf_range(-1.7, 1.7), randf_range(-1.4, 1.4), -1.6), Vector3.BACK, 2.4, "gun")
	var each := (Time.get_ticks_usec() - t) / 130000.0
	_check("never more than %d marks, %.2f ms a hit" % [Walls.MOST, each], Walls.marks.size() <= Walls.MOST and each < 4.0)
	await _frames(120)
	_room.leave()
	await _frames(5)


func _look(at: Vector3) -> void:
	var d := at - _player._camera.global_position
	_player.rotation.y = atan2(-d.x, -d.z)
	_player._head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
	_player._pitch = _player._head.rotation.x


func _shot(file: String) -> void:
	if _dir == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir + file + ".png")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1
