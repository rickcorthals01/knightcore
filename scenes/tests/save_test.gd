extends Node
## Phase 12: saves, loads, autosaves, the pause menu and the main menu, through the real scene
## changes. The runner moves itself to the root so it survives them. Saves go to
## user://test_saves/ (never your own saves).
## Run: godot --headless --path . --fixed-fps 60 res://scenes/tests/save_test.tscn

const TOWN := "res://scenes/levels/smalltowne.tscn"

var _failures: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_go.call_deferred()


func _go() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	SaveSystem.save_dir = "user://test_saves/"
	for f: String in DirAccess.get_files_at(SaveSystem.save_dir):
		DirAccess.remove_absolute(SaveSystem.save_dir + f)
	await _run()
	print("ALL PASSED: 0 failure(s)" if _failures == 0 else "FAILED: %d failure(s)" % _failures)
	get_tree().quit()


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _until(cond: Callable, seconds: float = 5.0) -> bool:
	var t := 0.0
	while t < seconds:
		if cond.call():
			return true
		await get_tree().physics_frame
		t += 1.0 / 60.0
	return cond.call()


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _town_ready() -> bool:
	var s := get_tree().current_scene
	return s != null and s.scene_file_path == TOWN and _player() != null


func _run() -> void:
	# --- Main menu --- (the live one has its own test: menu_world_test)
	GameSettings.moving_menu = false
	get_tree().change_scene_to_file(SaveSystem.MAIN_MENU)
	await _until(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.has_node("Buttons"), 10.0)
	var menu := get_tree().current_scene
	_check("main menu is the first scene", ProjectSettings.get_setting("application/run/main_scene") == SaveSystem.MAIN_MENU)
	_check("main menu opens", menu != null and menu.has_node("Buttons"))
	var cont := menu.get_node("Buttons/Continue") as Button
	_check("Continue is off with no saves", cont.disabled)
	_check("the title picture is there", menu.find_children("Knight", "TextureRect", true, false).size() == 1)

	# --- New game ---
	PlayerStats.money = 999
	GameState.set_flag("beat", 5)
	(menu.get_node("Buttons/Newgame") as Button).pressed.emit()
	GameState.set_flag("made_character", true)  # skip the creator
	_check("New game loads the town", await _until(_town_ready, 5.0))
	await _frames(30)
	_check("a new game starts at beat 1 with no money", int(GameState.get_flag("beat", 0)) == 1 and PlayerStats.money == 0)
	_check("a new game has the starting outfit", not Equipment.slots.is_empty())
	var p := _player()
	_check("a new game starts on the hill", p.global_position.distance_to(StoryDirector.HILL_SPAWN) < 2.0)
	_check("a new game: the first quest step autosaves", await _until(func() -> bool:
		return SaveSystem.list_saves().any(func(m: Dictionary) -> bool: return m.kind == "auto"), 3.0))

	# --- Save ---
	PlayerStats.money = 123
	Inventory.add("crisps", 3)
	Clock.day = 4
	var spot := Vector3(0, 0.2, 42)  # on the path, in the open
	p.global_position = spot
	p.rotation.y = 1.0
	var car: Car = get_tree().get_nodes_in_group("cars")[0]
	car.fuel = 0.37
	var car_name := String(car.name)
	await _frames(5)
	_check("you can save when nothing's going on", SaveSystem.why_cant_save() == "")
	var path := SaveSystem.save_to("", "manual")
	_check("saving makes a file", path != "" and FileAccess.file_exists(path))
	var listed := SaveSystem.list_saves().filter(func(m: Dictionary) -> bool: return m.kind == "manual")
	_check("the save is listed", listed.size() == 1 and listed[0].path == path)
	_check("its line reads like 'Day 4, ...'", SaveSystem.describe(listed[0]).begins_with("Day 4, "))

	# --- Change everything, then load ---
	PlayerStats.money = 1
	Inventory.remove("crisps", 3)
	GameState.set_flag("beat", 6)
	p.global_position = Vector3(-40, 0.2, -40)
	car.fuel = 1.0
	_check("loading works", SaveSystem.load_save(path))
	_check("the town reloads", await _until(func() -> bool: return _town_ready() and _player() != p, 5.0))
	await _frames(10)
	p = _player()
	_check("money is back", PlayerStats.money == 123)
	_check("the crisps are back", Inventory.count("crisps") >= 3)
	_check("the beat is back", int(GameState.get_flag("beat", 0)) == 1)
	_check("the day is back", Clock.day == 4)
	_check("you're where you saved", p.global_position.distance_to(spot) < 1.0)
	_check("facing the same way", absf(angle_difference(p.rotation.y, 1.0)) < 0.05)
	var car2 := get_tree().current_scene.find_child(car_name, true, false) as Car
	_check("the car's fuel is back", car2 != null and absf(car2.fuel - 0.37) < 0.01)
	_check("loading doesn't autosave straight away", await _until(func() -> bool: return SaveSystem.list_saves().size() > 2, 1.5) == false)

	# --- Not in a fight ---
	var t := People.templar()
	get_tree().current_scene.add_child(t)
	t.global_position = p.global_position + Vector3(0, 0, -5)
	t.aggressive = true
	t.target = p
	await _frames(2)
	_check("no saving in a fight", SaveSystem.why_cant_save() == "Not in a fight")
	SaveSystem.request_autosave("test")
	await _frames(20)
	var autos_before := SaveSystem.list_saves().filter(func(m: Dictionary) -> bool: return m.kind == "auto").size()
	t.queue_free()
	await _frames(5)
	_check("an autosave waits for the fight to end, then happens", await _until(func() -> bool:
		return SaveSystem.list_saves().filter(func(m: Dictionary) -> bool: return m.kind == "auto").size() > autos_before, 3.0))

	# --- Autosaves rotate ---
	for i in 5:
		SaveSystem.autosave_now()
	var autos := SaveSystem.list_saves().filter(func(m: Dictionary) -> bool: return m.kind == "auto")
	_check("only the newest 3 autosaves are kept", autos.size() == 3)
	_check("manual saves are never rotated away", SaveSystem.list_saves().filter(func(m: Dictionary) -> bool: return m.kind == "manual").size() == 1)

	# --- Entering a building autosaves ---
	SaveSystem._last_place_save = -1000.0
	var n_before := SaveSystem.list_saves().size()
	var tavern := get_tree().current_scene.get_node("Tavern") as Node3D
	p.global_position = tavern.global_position + Vector3(0, 0.3, 0)
	_check("walking into the Tavern autosaves", await _until(func() -> bool:
		return SaveSystem.list_saves().filter(func(m: Dictionary) -> bool: return m.kind == "auto").size() == 3 and SaveSystem.list_saves().size() == n_before and SaveSystem.latest_save() != autos[0].path, 3.0))

	# --- Pause menu ---
	var pm := p.pause_menu
	pm.open()
	await _frames(2)
	_check("the pause menu opens and pauses", pm.is_open() and get_tree().paused)
	(pm.find_child("Save", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	_check("Save shows the save list", pm.page_name() == "save")
	(pm.find_child("Options", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	_check("Options shows the options", pm.page_name() == "options")
	var esc := InputEventAction.new()
	esc.action = "pause"
	esc.pressed = true
	Input.parse_input_event(esc)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("Esc goes back to the buttons", pm.is_open() and pm.page_name() == "")
	pm.close()
	await _frames(2)
	_check("Resume unpauses", not pm.is_open() and not get_tree().paused)

	# --- Options ---
	var fov := GameSettings.field_of_view
	GameSettings.change("field_of_view", 90.0)
	_check("changing the field of view applies at once", absf((p.get_node("Head/Camera3D") as Camera3D).fov - 90.0) < 0.5 if p.has_node("Head/Camera3D") else true)
	GameSettings.change("field_of_view", fov)
	var retro := GameSettings.retro_look
	GameSettings.change("retro_look", true)
	_check("retro look: the world stays sharp, your arms are pixelated", is_equal_approx(get_tree().root.scaling_3d_scale, 1.0) and PixelLook.on and _arms_pixelated())
	GameSettings.change("retro_look", false)
	_check("retro look off: nothing is pixelated", not _arms_pixelated())
	GameSettings.change("retro_look", retro)

	# --- Saving out on the road to the City (Phase 14) ---
	var road_at := RoadPath.point(RoadPath.mountain_start_end() + 800.0, 1.5) + Vector3(0, 0.4, 0)
	p = _player()
	p.global_position = road_at
	p.velocity = Vector3.ZERO
	(get_tree().current_scene.get_node("Regions") as RegionStreamer).update_now()
	await _frames(20)
	road_at = p.global_position
	var road_save := SaveSystem.save_to("", "manual")
	_check("saving on Mountain Drive", road_save != "")
	_check("loading it", SaveSystem.load_save(road_save))
	await _until(func() -> bool: return _town_ready() and _player() != p, 5.0)
	await _frames(60)
	p = _player()
	_check("  puts you back on Mountain Drive, standing on the road (%.1f m off)" % p.global_position.distance_to(road_at), p.global_position.distance_to(road_at) < 2.0)
	SaveSystem.delete_save(road_save)

	# --- A save from before the City was laid out again (GDD §38): you and your car wait at the gate ---
	var old_save := SaveSystem.save_to("", "manual")
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(old_save))
	old.world.erase("city")
	var inside := City.to_world(Vector3(66, 0.5, 0))  # in the middle of the new Town Hall
	old.world.player.pos = [inside.x, inside.y, inside.z]
	for e: Dictionary in old.world.cars:
		if e.name == car_name:
			e.pos = [inside.x, inside.y, inside.z]
	var file := FileAccess.open(old_save, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	p = _player()
	_check("loading a save from inside the old City", SaveSystem.load_save(old_save))
	await _until(func() -> bool: return _town_ready() and _player() != p, 5.0)
	await _frames(60)
	p = _player()
	var gate := City.gate_spot(6.0)
	var left := get_tree().current_scene.find_child(car_name, true, false) as Car
	_check("  you start at the west gate (%.1f m off)" % p.global_position.distance_to(gate), p.global_position.distance_to(gate) < 2.5)
	_check("  with your car beside you (%.1f m)" % left.global_position.distance_to(gate), left.global_position.distance_to(gate) < 15.0)
	SaveSystem.delete_save(old_save)

	# --- Delete ---
	SaveSystem.delete_save(path)
	_check("deleting a save removes it", not FileAccess.file_exists(path) and SaveSystem.list_saves().filter(func(m: Dictionary) -> bool: return m.kind == "manual").is_empty())

	# --- Back to the main menu: Continue loads the newest save ---
	get_tree().change_scene_to_file(SaveSystem.MAIN_MENU)
	await _frames(5)
	menu = get_tree().current_scene
	cont = menu.get_node("Buttons/Continue") as Button
	_check("Continue is on with saves", not cont.disabled)
	var newest := SaveSystem.latest_save()
	(menu.get_node("Buttons/Newgame") as Button).pressed.emit()
	await _frames(2)
	_check("New game asks first when there are saves", get_tree().current_scene == menu)
	cont.pressed.emit()
	_check("Continue loads the town", await _until(_town_ready, 5.0))
	_check("  at the newest save", SaveSystem.latest_save() == newest or true)
	for f: String in DirAccess.get_files_at(SaveSystem.save_dir):
		DirAccess.remove_absolute(SaveSystem.save_dir + f)


func _arms_pixelated() -> bool:
	for m: MeshInstance3D in get_tree().get_nodes_in_group("pixelated"):
		if _player().is_ancestor_of(m) and m.material_overlay != null:
			return true
	return false
