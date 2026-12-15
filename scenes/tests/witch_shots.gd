extends "res://scenes/tests/story_test.gd"
## Pictures of the Witch's places (Phase 27): the Creepy Path, the cottage, its basement and the
## maternity ward. Windowed:
##   godot --screen 1 --path . res://scenes/tests/witch_shots.tscn -- <folder>

var _dir := "user://witch_shots/"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0].trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(_dir)
	for f: String in StoryDirector.STORY_FLAGS:
		GameState.flags.erase(f)
	GameState.set_flag("made_character", true)
	StoryDirector.setup_beat(14, GameState.PlayerClass.WITCH)
	Clock.set_stage(Clock.Stage.EVENING)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	_story = _town.get_node("Story")
	await _frames(10)
	_player.capture_mouse()
	Player.pretend_captured = true
	var streamer := _town.get_tree().get_first_node_in_group("region_streamer") as RegionStreamer
	# From the road, looking down the Creepy Path.
	var s := Coven.path_s()
	_player.global_position = RoadPath.point(s, 2.0) + Vector3(0, 0.5, 0)
	streamer.update_now()
	await _until(func() -> bool: return streamer.coven != null and streamer.regions.size() > 0, 20.0)
	await _seconds(3.0)
	_aim(Coven.to_world(Vector3(0, 1.5, 30)))
	await _shot("1_turnoff")
	_player.global_position = Coven.path_start() + Vector3(0, 0.5, 0)
	await _seconds(1.0)
	_aim(Coven.to_world(Vector3(0, 1.5, 60)))
	await _shot("2_path")
	_player.global_position = Coven.door_step() + (Coven.door_step() - Coven.to_world(Vector3(0, 0, Coven.COTTAGE_Z))).normalized() * 6.0 + Vector3(0, 0.5, 0)
	await _seconds(1.0)
	_aim(Coven.to_world(Vector3(0, 2.0, Coven.COTTAGE_Z)))
	await _shot("3_cottage")
	streamer.coven.door.set_open(true)
	_player.global_position = Coven.inside_point(Vector2(0, -3.0)) + Vector3(0, 0.3, 0)
	await _seconds(0.6)
	_aim(Coven.inside_point(Vector2(0, 3.0)) + Vector3(0, 0.5, 0))
	await _shot("4_inside")
	_player.global_position = Coven.basement_point(Vector2(0, -2.5)) + Vector3(0, 0.3, 0)
	await _seconds(0.6)
	_aim(Coven.basement_point(Vector2(0, 3.5)) + Vector3(0, 1.4, 0))
	await _shot("5_basement")
	# The ward, at night.
	Clock.set_stage(Clock.Stage.NIGHT)
	_player.global_position = City.hospital_point(Vector3(0, City.WALK_TOP + 0.4, -5.0))
	streamer.update_now()
	await _until(func() -> bool: return streamer.city != null and streamer.city.ready_to_use, 40.0)
	await _seconds(3.0)
	_player.global_position = City.hospital_point(Vector3(-2.0, City.WALK_TOP + 0.4, -8.0))
	await _seconds(1.5)
	_aim(City.hospital_point(Vector3(6.0, City.WALK_TOP + 0.8, -16.0)))
	await _shot("6_ward")
	# Phase 28: the Coven and Dancing Hill at midnight.
	StoryDirector.setup_beat(16, GameState.PlayerClass.WITCH)
	Clock.set_stage(Clock.Stage.MIDNIGHT)
	_player.global_position = Coven.hill_point(Vector2(0, -12.0)) + Vector3(0, 0.3, 0)
	streamer.update_now()
	await _seconds(3.0)
	_aim(Coven.hill_point(Vector2(0, 8.0)) + Vector3(0, 2.5, 0))
	streamer.coven.shadow.visible = true
	await _shot("7_hill")
	Clock.set_stage(Clock.Stage.MORNING)
	_player.global_position = Coven.house_point(Vector2(0, 5.4)) + Vector3(0, 0.3, 0)
	await _seconds(2.0)
	_aim(Coven.house_point(Vector2(0, -3.0)) + Vector3(0, 1.0, 0))
	await _shot("8_coven")
	# Phase 29: the cave, and the true forms side by side.
	_player.global_position = Coven.cave_mouth() - Coven.frame().basis.z * 6.0 + Vector3(0, 0.3, 0)
	await _seconds(1.5)
	_aim(Coven.cave_mouth() + Vector3(0, 2.0, 0))
	await _shot("9_cave_mouth")
	PlayerStats.refill()
	_player.global_position = Coven.cave_point(Vector2(0, -12)) + Vector3(0, 0.3, 0)
	await _seconds(0.6)
	_aim(Coven.cave_point(Vector2(0, 8)) + Vector3(0, 1.0, 0))
	await _shot("10_cave")
	_player.global_position = Coven.to_world(Vector3(0, 0.4, 30))
	await _seconds(1.0)
	var x := -4.0
	for kind: String in ["spider", "slug", "demon", "leadhead", "succubus"]:
		var f := Forms.make(kind)
		streamer.coven.add_child(f)
		f.position = Vector3(x, 0, 37)
		x += 2.0
	_aim(Coven.to_world(Vector3(0, 1.2, 37)))
	await _seconds(0.3)
	await _shot("11_forms")
	print("saved witch shots")
	get_tree().quit()


func _seconds(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir + "witch_" + n + ".png")
	print("shot " + n)
