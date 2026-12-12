extends Node
## Renders the test room at the middle of each time stage, plus a contact sheet of all 7.
##   godot --path . res://scenes/tests/stage_shots.tscn -- <output folder>

func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	var room: Node3D = load("res://scenes/levels/test_room.tscn").instantiate()
	add_child(room)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	var player: Node3D = room.get_node("Player")
	player.rotation.y = deg_to_rad(200.0)  # Look south-west, across the room toward the sun's path.
	var shots: Array[Image] = []
	for stage in Clock.STAGE_COUNT:
		Clock.stage = stage as Clock.Stage
		Clock.stage_time = Clock.STAGE_LENGTH * 0.5
		await _frames(12)
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/stage_%d_%s.png" % [out, stage, Clock.stage_name(stage)])
		shots.append(img)
	# Contact sheet: 4 + 3, each shot at half size.
	var w := shots[0].get_width() / 2
	var h := shots[0].get_height() / 2
	var sheet := Image.create(w * 4, h * 2, false, shots[0].get_format())
	for i in shots.size():
		var small := shots[i].duplicate() as Image
		small.resize(w, h, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(small, Rect2i(0, 0, w, h), Vector2i((i % 4) * w, (i / 4) * h))
	sheet.save_png(out + "/stages_sheet.png")
	print("saved stage shots")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
