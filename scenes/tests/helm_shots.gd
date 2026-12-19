extends Node
func _ready() -> void:
	MouseGrab.quiet_window(get_window())
	var room: Node3D = load("res://scenes/levels/test_room.tscn").instantiate()
	add_child(room)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	var p: Player = room.get_node("Player")
	p.global_position = Vector3(20, 0.05, 27)
	var ms: Array[CharacterModel] = []
	for i in 2:
		var h := CharacterBody3D.new()
		room.add_child(h)
		h.global_position = p.global_position + Vector3(-0.5 + 1.0 * i, 0, -3.2)
		var m := CharacterModel.new(["male", "female"][i])
		m.set_look({"body": m.body, "hair": "long", "hair_color": Color(0.25, 0.15, 0.08)})
		h.add_child(m)
		m.wear({ItemData.Slot.CHEST: "rag_chestpiece", ItemData.Slot.BOOTS: "broken_boots", ItemData.Slot.HANDS: "leather_gloves"})
		ms.append(m)
	var cam := Camera3D.new()
	add_child(cam)
	var mid := p.global_position + Vector3(0, 0, -3.2)
	var shots := [["front", Vector3(0.3, 1.3, -2.4), 1.0], ["side", Vector3(2.0, 1.2, -0.4), 0.9], ["walk", Vector3(1.5, 1.4, 2.0), 1.0], ["boots", Vector3(0.6, 0.45, -1.4), 0.15]]
	for s: Array in shots:
		for m in ms:
			m.play("walk" if s[0] == "walk" else "idle")
		cam.look_at_from_position(mid + s[1], mid + Vector3(0, s[2], 0))
		cam.make_current()
		await get_tree().create_timer(0.7).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/helm_%s.png" % s[0])
	get_tree().quit()
