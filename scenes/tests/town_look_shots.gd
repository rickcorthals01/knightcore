extends "res://scenes/tests/creepy_shots.gd"
## Pictures of Smalltowne in the new art style (GDD §30), with the speed at each spot. Windowed:
##   godot --screen 1 --path . res://scenes/tests/town_look_shots.tscn -- <folder>

const VIEWS := [
	["1_arrive", Vector3(0, 0.3, 30), Vector3(0, 3.5, 0)],
	["2_tavern", Vector3(14, 0.4, -3), Vector3(30, 4.2, 5)],
	["3_burger", Vector3(-6, 0.4, -10), Vector3(0, 3.6, -28)],
	["4_mystical", Vector3(-13.5, 0.4, 5), Vector3(-30, 3.4, 0)],
	["5_rosie", Vector3(-6, 0.3, 36), Vector3(-10, 2.6, 48)],
	["6_path", Vector3(1, 0.3, 74), Vector3(0, 2.6, 40)],
	["7_globby", Vector3(-28, 0.4, -33), Vector3(-42, 3.0, -52)],
	["8_job", Vector3(24, 0.4, -27), Vector3(30, 3.4, -42)],
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0].trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(_dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	GameState.set_flag("made_character", true)
	Clock.set_stage(Clock.Stage.MIDNIGHT)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	var t0 := Time.get_ticks_msec()
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	print("built in ms: ", Time.get_ticks_msec() - t0)
	_player = _town.get_node("Player")
	await _frames(10)
	_player.capture_mouse()
	Player.pretend_captured = true
	await _seconds(4.0)
	for stage: Array in [["night", Clock.Stage.MIDNIGHT], ["day", Clock.Stage.AFTERNOON]]:
		Clock.set_stage(stage[1])
		for v: Array in VIEWS:
			if stage[0] == "day" and not v[0].left(1) in ["1", "2", "5", "6"]:
				continue
			_player.global_position = v[1]
			_player.velocity = Vector3.ZERO
			await _seconds(0.7)
			_aim(v[2])
			await _seconds(0.8)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_dir + "%s_%s.png" % [stage[0], v[0]])
			var n0 := Engine.get_frames_drawn()
			var m0 := Time.get_ticks_usec()
			await _seconds(0.7)
			print("%s %s fps %d" % [stage[0], v[0], roundi((Engine.get_frames_drawn() - n0) * 1000000.0 / (Time.get_ticks_usec() - m0))])
	get_tree().quit()
