extends Node
## Renders the 5 drunk levels (plus sober) and a vomit moment, for review.
##   godot --path . res://scenes/tests/drunk_shots.tscn -- <output folder>

func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	var room: Node3D = load("res://scenes/levels/test_room.tscn").instantiate()
	add_child(room)
	var player: CharacterBody3D = room.get_node("Player")
	player.global_position = Vector3(3, 0.05, 20.5)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE  # Ignore the real mouse while rendering.
	Clock.set_stage(Clock.Stage.AFTERNOON)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	for id: String in ["beer", "magic_burger", "silk_road_smokes", "energy_drink"]:
		Inventory.add(id, 6)
	var shots: Array[Image] = []
	for beers: int in [0, 1, 3, 5, 7, 10]:
		Buffs.clear()
		for i in beers:
			Buffs.add("beer")
		player._drunk_amount = player.DRUNK_STRENGTH[Consumption.drunk_level]
		player._drunk_time = 2.3  # A moment mid-sway.
		await _frames(8)
		shots.append(get_viewport().get_texture().get_image())
	var w := shots[0].get_width() / 2
	var h := shots[0].get_height() / 2
	var sheet := Image.create(w * 3, h * 2, false, shots[0].get_format())
	for i in shots.size():
		var small := shots[i].duplicate() as Image
		small.resize(w, h, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(small, Rect2i(0, 0, w, h), Vector2i((i % 3) * w, (i / 3) * h))
	sheet.save_png(out + "/drunk_sheet.png")
	# Vomit, mid-spray.
	Buffs.clear()
	player._drunk_amount = 0.0
	player._head.rotation.x = deg_to_rad(-8.0)
	player._spray_vomit({"damage": 20.0, "mana": 10.0, "energy": 15.0, "size": 3})
	await get_tree().create_timer(0.45).timeout
	get_viewport().get_texture().get_image().save_png(out + "/vomit.png")
	print("saved drunk shots")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
