extends "res://scenes/tests/creepy_shots.gd"
## Pictures of MysticalEast by day and night (GDD §30.4), with the speed at each spot. Windowed:
##   godot --screen 1 --path . res://scenes/tests/night_shop_shots.tscn -- <folder>

const VIEWS := [
	["1_front", Vector3(-15, 0.3, 1.5), Vector3(-26, 2.4, 0)],
	["2_far", Vector3(10, 0.3, 9), Vector3(-26, 3.0, 0)],
	["3_side", Vector3(-19.5, 0.3, -8.5), Vector3(-27, 2.4, -1.5)],
	["4_aisle", Vector3(-26.9, 0.4, 0), Vector3(-33, 1.7, 0)],
	["5_side_aisle", Vector3(-26.8, 0.4, -3.1), Vector3(-32, 1.4, -2.9)],
	["6_counter", Vector3(-30.3, 0.4, 0.4), Vector3(-33.5, 1.8, 0)],
	["7_machine", Vector3(-23.0, 0.4, 2.6), Vector3(-25.8, 1.3, 4.0)],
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
