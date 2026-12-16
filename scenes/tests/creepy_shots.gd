extends "res://scenes/tests/story_test.gd"
## Pictures of the Creepy Path in the new art style (GDD §30). Windowed:
##   godot --screen 1 --path . res://scenes/tests/creepy_shots.tscn -- <folder>

var _dir := "user://creepy_shots/"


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
	Clock.set_stage(Clock.Stage.MIDNIGHT)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	_story = _town.get_node("Story")
	await _frames(10)
	_player.capture_mouse()
	Player.pretend_captured = true
	var streamer := get_tree().get_first_node_in_group("region_streamer") as RegionStreamer
	_player.global_position = RoadPath.point(Coven.path_s(), 2.0) + Vector3(0, 0.5, 0)
	streamer.update_now()
	await _until(func() -> bool: return streamer.coven != null and streamer.regions.size() > 0, 20.0)
	await _seconds(3.0)
	await _look("1_turnoff", Vector3.INF, Vector3(0, 2.5, 30))
	await _look("2_lane", Vector3(0, 0.3, 12), Vector3(0, 2.2, 40))
	await _look("3_lane_deep", Vector3(0.8, 0.3, 48), Vector3(0, 2.6, 80))
	print("fps in the lane: ", Engine.get_frames_per_second())
	await _look("4_graves", Vector3(0.5, 0.3, 80), Vector3(0, 2.2, 100))
	await _look("5_cottage", Vector3(-3.0, 0.3, 97), Vector3(0.5, 4.6, 120))
	var npc := People.coven_witch("esmerelda")
	streamer.coven.add_child(npc)
	npc.position = Vector3(1.0, 0.3, 60)
	npc.rotation.y = 0.2
	await _look("6_person", Vector3(0, 0.3, 57.2), Vector3(0.7, 1.4, 60))
	Clock.set_stage(Clock.Stage.MIDDAY)
	await _look("7_lane_day", Vector3(0, 0.3, 12), Vector3(0, 2.2, 40))
	await _look("8_person_day", Vector3(0, 0.3, 57.2), Vector3(0.7, 1.4, 60))
	# Smalltowne, to see the same rule there.
	_player.global_position = Vector3(0, 0.4, 24)
	streamer.update_now()
	await _seconds(4.0)
	var near: NPC = null
	for n: NPC in _town.find_children("*", "NPC", true, false):
		if n.creature == "" and (near == null or n.global_position.length() < near.global_position.length()) and n.global_position.y > -2.0:
			near = n
	var car := _town.find_children("*", "Car", true, false)
	for t: Array in [["9_town_person", near], ["91_town_car", car[0] if car.size() > 0 else null]]:
		if t[1] == null:
			continue
		var at: Vector3 = (t[1] as Node3D).global_position
		_player.global_position = at + (Vector3(1.0, 0.3, 3.0) if t[0] == "9_town_person" else Vector3(4.0, 0.3, 5.0))
		await _seconds(0.8)
		_aim((t[1] as Node3D).global_position + Vector3(0, 1.1, 0))
		await _seconds(0.3)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_dir + t[0] + ".png")
	get_tree().quit()


func _look(shot: String, from: Vector3, to: Vector3) -> void:
	if from != Vector3.INF:
		_player.global_position = Coven.to_world(from)
		_player.velocity = Vector3.ZERO
	await _seconds(1.0)
	_aim(Coven.to_world(to))
	await _seconds(0.3)
	await _frames(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir + shot + ".png")


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout
