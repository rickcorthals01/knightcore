extends Node
## Renders the talk window for review: a one-liner, Tessa's conversation, and the flirt menu.
##   godot --path . res://scenes/tests/talk_shots.tscn -- <output folder>

var _talk: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	var room: Node3D = load("res://scenes/levels/test_room.tscn").instantiate()
	room.process_mode = Node.PROCESS_MODE_PAUSABLE  # This node runs while paused; the world shouldn't.
	add_child(room)
	var player: CharacterBody3D = room.get_node("Player")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Clock.set_stage(Clock.Stage.AFTERNOON)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	_talk = player.get_node("TalkUI")
	# One-liner from Old Gerald.
	player.global_position = Vector3(-7, 0.05, 12)
	await _frames(5)
	room.get_node("OldGerald").interact(player)
	await _seconds(1.6)
	await _shot(out + "/talk_oneliner.png")
	_talk._hide_bubble()
	# Tessa.
	player.global_position = Vector3(-1, 0.05, 12)
	Inventory.add("silk_road_smokes", 1)
	await _frames(3)
	room.get_node("Tessa").interact(player)
	await _until(func() -> bool: return _talk._choosing)
	await _shot(out + "/talk_tessa.png")
	_talk._chosen.emit(0)
	await _until(func() -> bool: return _talk._choosing)
	_talk._chosen.emit(1)  # Flirt
	await _until(func() -> bool: return _talk._choosing)
	await _shot(out + "/talk_flirt_menu.png")
	_talk._chosen.emit(1)  # Flex
	await _until(func() -> bool: return _talk._waiting_to_advance)
	_talk._advance.emit()
	await _until(func() -> bool: return _talk._choosing)
	_talk._chosen.emit(1)  # Flirt again: shows what you learned... but it's the same day.
	await _until(func() -> bool: return _talk._waiting_to_advance)
	_talk._advance.emit()
	Clock.day += 1
	await _until(func() -> bool: return _talk._choosing)
	_talk._chosen.emit(1)
	await _until(func() -> bool: return _talk._choosing)
	await _shot(out + "/talk_flirt_hints.png")
	print("saved talk shots")
	get_tree().quit()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func _until(condition: Callable) -> void:
	var give_up := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < give_up and not condition.call():
		await get_tree().process_frame
	await _frames(4)


func _seconds(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
