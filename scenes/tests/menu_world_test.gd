extends Node
## The live main menu: it shows your save's time, moves, saves nothing, and Continue and New game still work.
##   godot --headless --path . res://scenes/tests/menu_world_test.tscn
## With a folder after -- (and a window) it also takes two pictures of the menu with your own newest save.

var _fails := 0


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	_go.call_deferred()


func _menu() -> MenuWorld:
	get_tree().change_scene_to_file(SaveSystem.MAIN_MENU)
	await _wait(0.2)
	var w := get_tree().current_scene.get_node("World") as MenuWorld
	await w.ready_to_show
	return w


func _files() -> String:
	var out := ""
	for f: String in DirAccess.get_files_at(SaveSystem.save_dir):
		out += f + FileAccess.get_md5(SaveSystem.save_dir + f)
	return out


func _go() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	MouseGrab.quiet_window(get_window())
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		var before := _files()
		var mine := await _menu()
		for i in 2:
			await _wait(3.0)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(args[0].trim_suffix("/") + "/menu_mine_%d.png" % i)
		_check("your own saves are untouched", before == _files())
		print("INFO  shows ", Clock.day, " ", Clock.stage_name(Clock.stage), ", cam ", mine.camera.global_position)
	SaveSystem.save_dir = "user://test_menu_world/"
	DirAccess.make_dir_recursive_absolute(SaveSystem.save_dir)
	for f: String in DirAccess.get_files_at(SaveSystem.save_dir):
		DirAccess.remove_absolute(SaveSystem.save_dir + f)

	var w := await _menu()
	_check("no saves: an evening", Clock.stage == Clock.Stage.EVENING)
	_check("no character creator, no bars", w.level.find_children("*", "CanvasLayer", true, false).all(func(c: CanvasLayer) -> bool: return not c.visible) and not UIManager.is_menu_open())
	SaveSystem.new_game()
	await _wait(1.0)
	var p := get_tree().get_first_node_in_group("player") as Player
	_check("New game starts fresh: the creator opens, in the morning of day 1", not GameState.get_flag("made_character") and Clock.day == 1 and Clock.stage != Clock.Stage.EVENING and p.creator.visible)
	GameState.set_flag("made_character", true)
	UIManager.close_menu(p.creator)
	get_tree().paused = false
	for f: String in ["b1_talked", "b1_won_race", "b1_done"]:  # or the story puts you on the hill
		GameState.set_flag(f)
	Clock.day = 3
	Clock.set_stage(Clock.Stage.NIGHT)
	p.global_position = Vector3(20, 0.3, 9)
	await _wait(0.5)
	var path := SaveSystem.save_to("", "manual")
	var files := _files()

	w = await _menu()
	_check("the menu shows your save's time: day 3, night", Clock.day == 3 and Clock.stage == Clock.Stage.NIGHT)
	var left: float = Clock.get("time_in_stage") if Clock.get("time_in_stage") != null else 0.0
	var folk := w.level.find_children("*", "CharacterBody3D", true, false)
	var from := folk.map(func(n: Node3D) -> Vector3: return n.global_position)
	SaveSystem.request_autosave("test")
	var cam := w.camera.global_transform
	await _wait(6.0)
	var moved := 0
	for i in folk.size():
		if is_instance_valid(folk[i]) and (folk[i] as Node3D).global_position.distance_to(from[i]) > 0.5:
			moved += 1
	_check("people walk about (%d of %d)" % [moved, folk.size()], moved > 0)
	_check("the camera stands still and is the one you see", w.camera.global_transform == cam and w.camera.current)
	_check("time stands still", Clock.stage == Clock.Stage.NIGHT and (Clock.get("time_in_stage") == null or is_equal_approx(left, Clock.get("time_in_stage"))))
	_check("nothing is saved from the menu", files == _files())
	SaveSystem._autosave_wanted = false
	SaveSystem.load_save(path)
	await _wait(1.5)
	p = get_tree().get_first_node_in_group("player") as Player
	_check("Continue puts you back where you were (%s)" % p.global_position, p.global_position.distance_to(Vector3(20, 0.3, 9)) < 1.5 and p.visible and p.can_process() and Clock.can_process())
	_check("only one town is left", get_tree().root.find_children("*", "Smalltowne", true, false).size() == 1)
	GameSettings.moving_menu = false
	get_tree().change_scene_to_file(SaveSystem.MAIN_MENU)
	await _wait(0.5)
	_check("Moving menu off: the still picture", get_tree().current_scene.get_node_or_null("World") == null and not get_tree().current_scene.find_children("*", "TitleBackdrop", true, false).is_empty())
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(mini(_fails, 1))
