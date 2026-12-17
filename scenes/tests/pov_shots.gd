extends Node
## Renders the filmed first-person moves: fists, spell, the bird, drinking.
##   godot --path . res://scenes/tests/pov_shots.tscn -- <output folder> [female]
## Add "play" to really do them one after another (with --write-movie file.avi for a video).

const MOMENTS := {"fist_guard": [0.0], "fist_right": [0.14, 0.3, 0.6], "fist_left": [0.14, 0.3, 0.6],
	"cast_guard": [0.0], "cast": [0.16, 0.32, 0.8], "bird": [0.2, 0.6, 1.6], "drink_pov": [0.5, 0.95, 1.1, 1.5]}

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if not args.is_empty() else "user://"
	GameState.set_flag("made_character")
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
	var arms: FirstPersonArms = player.fp_arms
	arms.refresh()
	await get_tree().create_timer(1.0).timeout
	if "play" in args:
		for i in 4:
			player.combat._punch()
			await get_tree().create_timer(0.5).timeout
		await get_tree().create_timer(0.5).timeout
		player.combat.flip_bird()
		await get_tree().create_timer(2.3).timeout
		GameState.set_flag("spell_fireball")
		player.combat.set_weapon("fireball")
		await get_tree().create_timer(0.8).timeout
		for i in 2:
			player.combat._cast_fireball()
			await get_tree().create_timer(1.0).timeout
		player.combat.set_weapon("fists")
		player._play_use_motion(Database.get_item("beer"))
		await get_tree().create_timer(4.0).timeout
		get_tree().quit()
		return
	arms.set_process(false)
	player.combat.set_process(false)
	var n := 0
	for clip: String in MOMENTS:
		var held: Node3D = null
		if clip == "drink_pov":
			held = player._make_held_item(Database.get_item("beer"))
			arms.left_hand.add_child(held)
		for at: float in MOMENTS[clip]:
			arms.model.play(clip, 0.0)
			arms.model.anim.seek(at, true)
			arms.model.anim.pause()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/pov_%02d.png" % [out, n])
			n += 1
	print("saved ", n, " pov shots")
	get_tree().quit()
