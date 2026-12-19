extends Node
## Pictures of the gloves (GDD §44): close on both bodies' hands, and your own in first person.
##   godot --screen 1 --path . res://scenes/tests/glove_shots.tscn -- <folder>
func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0] + "/"
	MouseGrab.quiet_window(get_window())
	GameState.set_flag("made_character")
	GameState.set_player_class(GameState.PlayerClass.KNIGHT)
	var room: Node3D = load("res://scenes/levels/test_room.tscn").instantiate()
	add_child(room)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	var p: Player = room.get_node("Player")
	p.global_position = Vector3(20, 0.05, 27)
	p.rotation.y = 0.0
	var ms: Array[CharacterModel] = []
	for i in 4:
		var h := CharacterBody3D.new()
		room.add_child(h)
		h.global_position = p.global_position + Vector3(-1.5 + 1.0 * i, 0, -3.2)
		var m := CharacterModel.new(["male", "female", "male", "female"][i])
		h.add_child(m)
		m.wear({ItemData.Slot.HANDS: "knight_gauntlets" if i < 2 else "leather_gloves", ItemData.Slot.HEAD: "knight_helmet"})
		m.play("combat_idle")
		ms.append(m)
	var cam := Camera3D.new()
	add_child(cam)
	var mid := p.global_position + Vector3(0, 0, -3.2)
	await get_tree().create_timer(0.8).timeout
	cam.look_at_from_position(mid + Vector3(0, 1.4, -2.2), mid + Vector3(0, 1.1, 0))
	cam.make_current()
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "gloves_front.png")
	cam.look_at_from_position(mid + Vector3(-1.0, 1.3, -1.5), mid + Vector3(-1.0, 1.05, 0))
	await get_tree().create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "gloves_close.png")
	cam.look_at_from_position(mid + Vector3(1.0, 1.3, -1.5), mid + Vector3(1.0, 1.05, 0))
	await get_tree().create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "gloves_close2.png")
	# Close on one hand each, like the design pictures.
	for k in [0, 2]:
		var m := ms[k]
		var hand := m.skeleton.global_transform * m.skeleton.get_bone_global_pose(m.skeleton.find_bone("mixamorig_RightHand")).origin
		var fist := m.skeleton.global_transform * m.skeleton.get_bone_global_pose(m.skeleton.find_bone("mixamorig_RightHandMiddle1")).origin
		var look := hand.lerp(fist, 0.2)
		var side := (fist - hand).cross(Vector3.UP).normalized()
		var away := (look - m.global_position)
		away.y = 0
		cam.look_at_from_position(look + away.normalized() * 0.3 + side * 0.12 + Vector3(0, 0.12, 0), look)
		cam.make_current()
		await get_tree().create_timer(0.2).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "gloves_hand_%d.png" % k)
	for id: String in ["knight_gauntlets", "leather_gloves"]:
		Inventory.add(id)
		Equipment.equip(id)
		print(id, " equipped ", Equipment.slots.get(ItemData.Slot.HANDS), " fp ", p.fp_arms.model._garments.keys(), " vis ", p.fp_arms.model.garments().map(func(g: Node3D) -> bool: return g.visible))
		p.get_node("Head/Camera3D").make_current()
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "gloves_fp_%s.png" % id)
	get_tree().quit()
