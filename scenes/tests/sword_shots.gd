extends Node
## Renders the two-handed sword in first person: the guard, then each swing a few moments apart.
##   godot --path . res://scenes/tests/sword_shots.tscn -- <output folder> [female]
## Add "play" to really attack a few times (with --write-movie file.avi for a video).

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if not args.is_empty() else "user://"
	GameState.set_flag("made_character")
	GameState.set_player_class(GameState.PlayerClass.KNIGHT)
	if "female" in args:
		GameState.appearance["body"] = 1
	var room: Node3D = load("res://scenes/levels/test_room.tscn").instantiate()
	add_child(room)
	var player: CharacterBody3D = room.get_node("Player")
	MouseGrab.free_mouse()
	Clock.set_stage(Clock.Stage.AFTERNOON)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = Vector3(20, 0.05, 27)
	player.rotation.y = 0.0
	Inventory.add("debug_sword")
	Equipment.equip("debug_sword")
	player.combat.set_weapon("sword")
	var arms: FirstPersonArms = player.fp_arms
	arms.refresh()
	player.combat.set_weapon("sword")
	print("holding: ", player.combat.weapon)
	await get_tree().create_timer(1.0).timeout
	if "play" in args:
		for i in 6:
			player.combat._swing()
			await get_tree().create_timer(0.75).timeout
		get_tree().quit()
		return
	await _shot(out + "/guard.png")
	arms.set_process(false)
	player.combat.set_process(false)
	arms.set_blocking(true)
	await get_tree().create_timer(0.4).timeout
	await _shot(out + "/block.png")
	arms.set_blocking(false)
	for clip: String in ["sword_charge", "sword_heavy"] if "heavy" in args else ["sword_right", "sword_left"]:
		for i in 7:
			arms.model.play(clip, 0.0)
			arms.model.anim.seek(arms.model.clip_length(clip) * i / 6.0, true)
			arms.model.anim.pause()
			await get_tree().process_frame
			await _shot("%s/%s_%d.png" % [out, clip, i])
	print("saved sword shots")
	get_tree().quit()


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(file)
