extends Node
## Renders the shop window and the counters for review.
##   godot --path . res://scenes/tests/shop_shots.tscn -- <output folder>

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	var room: Node3D = load("res://scenes/levels/test_room.tscn").instantiate()
	room.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(room)
	var player: CharacterBody3D = room.get_node("Player")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Clock.set_stage(Clock.Stage.AFTERNOON)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = Vector3(-13, 0.05, 25)
	player.rotation.y = 0.0
	await _frames(10)
	await _shot(out + "/shop_counters.png")
	PlayerStats.earn(20)
	Inventory.add("beer", 2)
	room.get_node("MysticalEast").interact(player)
	await _frames(6)
	await _shot(out + "/shop_window.png")
	print("saved shop shots")
	get_tree().quit()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
