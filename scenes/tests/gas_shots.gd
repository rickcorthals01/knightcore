extends "res://scenes/tests/creepy_shots.gd"
## Pictures of the gas station by day, evening and night (GDD §30.4), with the speed at each spot. Windowed:
##   godot --screen 1 --path . res://scenes/tests/gas_shots.tscn -- <folder>

## In the gas station's own directions: the road is at +x, the shop at -x.
const VIEWS := [
	["1_front", Vector3(8.5, 0.3, -4.5), Vector3(-6, 3.2, 1.0)],
	["2_road", Vector3(13, 0.3, 17), Vector3(-5, 2.6, 0)],
	["3_shop", Vector3(-5.5, 0.3, -1.5), Vector3(-12, 1.9, -1.2)],
	["4_pump", Vector3(2.6, 0.3, 0.6), Vector3(0, 1.1, 2.5)],
	["5_inside", Vector3(-12.2, 0.4, -2.6), Vector3(-17.5, 1.5, 0.3)],
	["6_counter", Vector3(-14.6, 0.4, 0.3), Vector3(-18, 1.7, 0)],
	["7_up", Vector3(4.5, 0.3, 4.5), Vector3(0, 5.4, 0)],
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
	var gas: Node3D = _town.get_node("NorthWestRoad/GasStation")
	_town.get_node("BlueCar").place(gas.to_global(Vector3(-5.5, 0.2, 8.5)), 0.6)
	for stage: Array in [["day", Clock.Stage.AFTERNOON], ["evening", Clock.Stage.EVENING], ["night", Clock.Stage.NIGHT]]:
		Clock.set_stage(stage[1])
		for v: Array in VIEWS:
			_player.global_position = gas.to_global(v[1])
			_player.velocity = Vector3.ZERO
			await _seconds(0.7)
			_aim(gas.to_global(v[2]))
			await _seconds(0.8)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_dir + "%s_%s.png" % [stage[0], v[0]])
			print("%s %s fps %d" % [stage[0], v[0], Engine.get_frames_per_second()])
	get_tree().quit()
