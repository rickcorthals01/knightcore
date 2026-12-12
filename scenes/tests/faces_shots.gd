extends Node
## A close-up of every person in Smalltowne (and the test room), to check hair and beards sit right.
##   godot --path . res://scenes/tests/faces_shots.tscn -- <output folder>

var _out := "user://"


func _ready() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_out = OS.get_cmdline_user_args()[0]
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	var cam := Camera3D.new()
	cam.fov = 35
	add_child(cam)
	for level in ["res://scenes/levels/smalltowne.tscn", "res://scenes/levels/test_room.tscn"]:
		var town: Node3D = load(level).instantiate()
		add_child(town)
		(town.get_node("Player/HUD") as CanvasLayer).visible = false
		cam.make_current()
		for i in 60:
			await get_tree().process_frame
		var tiles: Array[Image] = []
		for n: NPC in get_tree().get_nodes_in_group("npcs"):
			var head := n.global_position + Vector3.UP * 1.6 * n.size
			var front := -n.global_basis.z
			cam.global_position = head + front * 1.4 + Vector3.UP * 0.1
			cam.look_at(head, Vector3.UP)
			for f in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			img = img.get_region(Rect2i(400, 120, 480, 480))
			img.resize(240, 240)
			tiles.append(img)
			print("face %d: %s" % [tiles.size(), n.display_name if n.display_name != "" else n.npc_id])
		var cols := 6
		var sheet := Image.create(240 * cols, 240 * ceili(tiles.size() / float(cols)), false, Image.FORMAT_RGBA8)
		for t in tiles.size():
			sheet.blit_rect(tiles[t], Rect2i(0, 0, 240, 240), Vector2i((t % cols) * 240, (t / cols) * 240))
		sheet.save_png(_out + "/faces_%s.png" % level.get_file().get_basename())
		town.queue_free()
		await get_tree().process_frame
	print("saved faces")
	get_tree().quit()
