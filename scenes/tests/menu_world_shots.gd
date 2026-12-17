extends Node
## Pictures of the live main menu from several spots (MenuWorld), by day and at night.
##   godot --screen 1 --path . res://scenes/tests/menu_world_shots.tscn -- <output folder>

const SPOTS := {
	"g": [Vector3(22, 6.5, 22), Vector3(-7, 2.5, -2), 65.0],
	"h": [Vector3(23, 9, 23), Vector3(-7, 1.5, -2), 62.0],
	"i": [Vector3(25, 7, 18), Vector3(-6, 2.5, 1), 65.0],
	"j": [Vector3(20, 8, -22), Vector3(-2, 1.5, 6), 65.0],
}


func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	MouseGrab.quiet_window(get_window())
	SaveSystem.save_dir = "user://test_menu_none/"
	get_window().size = Vector2i(1280, 720)
	var t := Time.get_ticks_msec()
	var menu := (load(SaveSystem.MAIN_MENU) as PackedScene).instantiate()
	add_child(menu)
	var world: MenuWorld = menu.get_node("World")
	await world.ready_to_show
	print("ready after ", Time.get_ticks_msec() - t, " ms")
	await get_tree().create_timer(2.5).timeout
	for s: String in SPOTS:
		var spot: Array = SPOTS[s]
		world.level.get_node("Player").global_position = spot[0]
		world.camera.look_at_from_position(spot[0], spot[1])
		world.camera.fov = spot[2]
		for stage: int in [Clock.Stage.MIDDAY, Clock.Stage.EVENING, Clock.Stage.NIGHT]:
			Clock.set_stage(stage)
			await get_tree().create_timer(1.0).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out + "mw_%s_%d.png" % [s, stage])
	print("fps ", Engine.get_frames_per_second())
	get_tree().quit()
