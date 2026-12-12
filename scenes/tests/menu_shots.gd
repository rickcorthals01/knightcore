extends Node
## Screenshots of the main menu, the pause menu, the save list and the options.
## Run windowed: godot --path . res://scenes/tests/menu_shots.tscn -- <output folder>

var _out: String = "user://shots/"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0].trim_suffix("/") + "/"
	_go.call_deferred()


func _shot(file: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out + file)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _go() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	SaveSystem.save_dir = "user://test_saves/"
	for f: String in DirAccess.get_files_at(SaveSystem.save_dir):
		DirAccess.remove_absolute(SaveSystem.save_dir + f)
	tree.change_scene_to_file(SaveSystem.MAIN_MENU)
	await _frames(10)
	await _shot("menu_01_main.png")
	# Into the game, make two saves in different places.
	SaveSystem.new_game()
	GameState.set_flag("made_character", true)
	await _frames(120)
	var p := get_tree().get_first_node_in_group("player") as Node3D
	SaveSystem.save_to("", "manual")
	p.global_position = Vector3(20, 0.3, 9)
	p.rotation.y = PI * 0.5
	Clock.day = 2
	await _frames(30)
	SaveSystem.save_to("", "manual")
	SaveSystem.autosave_now()
	var pm: PauseMenu = p.pause_menu
	pm.open()
	await _frames(5)
	await _shot("menu_02_pause.png")
	(pm.find_child("Load", true, false) as Button).pressed.emit()
	await _frames(5)
	await _shot("menu_03_load.png")
	(pm.find_child("Options", true, false) as Button).pressed.emit()
	await _frames(5)
	await _shot("menu_04_options.png")
	pm.close()
	tree.change_scene_to_file(SaveSystem.MAIN_MENU)
	await _frames(10)
	(get_tree().current_scene.find_child("Load", true, false) as Button).pressed.emit()
	await _frames(5)
	await _shot("menu_05_main_load.png")
	for f: String in DirAccess.get_files_at(SaveSystem.save_dir):
		DirAccess.remove_absolute(SaveSystem.save_dir + f)
	print("saved menu shots")
	get_tree().quit()
