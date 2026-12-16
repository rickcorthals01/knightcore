extends "res://scenes/tests/creepy_shots.gd"
## Pictures of MagicBurger by day and night (GDD §30.4), with the speed at each spot. Windowed:
##   godot --screen 1 --path . res://scenes/tests/burger_shots.tscn -- <folder>

const VIEWS := [
	["1_front", Vector3(3.5, 0.3, -10), Vector3(0, 4.0, -28)],
	["2_far", Vector3(9, 0.3, 10), Vector3(0, 4.5, -28)],
	["3_door", Vector3(1.5, 0.4, -22.2), Vector3(-1.5, 2.2, -27)],
	["4_inside", Vector3(1.6, 0.4, -27.2), Vector3(-1.0, 2.0, -34)],
	["5_seats", Vector3(-2.2, 0.4, -31.2), Vector3(5, 1.0, -27.5)],
	["6_hatch", Vector3(-13.5, 0.3, -25.5), Vector3(-7, 2.2, -31)],
	["7_lane", Vector3(9.5, 0.3, -23), Vector3(12.5, 2.0, -32)],
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0].trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(_dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	GameState.set_flag("made_character", true)
	Clock.set_stage(Clock.Stage.AFTERNOON)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	await _frames(10)
	_player.capture_mouse()
	Player.pretend_captured = true
	await _seconds(4.0)
	for stage: Array in [["day", Clock.Stage.AFTERNOON], ["night", Clock.Stage.NIGHT]]:
		Clock.set_stage(stage[1])
		for v: Array in VIEWS:
			_player.global_position = v[1]
			_player.velocity = Vector3.ZERO
			await _seconds(0.7)
			_aim(v[2])
			await _seconds(0.8)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_dir + "%s_%s.png" % [stage[0], v[0]])
			print("%s %s fps %d" % [stage[0], v[0], Engine.get_frames_per_second()])
	get_tree().quit()
