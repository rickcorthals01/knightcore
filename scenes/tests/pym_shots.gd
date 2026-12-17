extends Node
## Pym sparring with a sword, seen from the side: godot --screen 1 --path . res://scenes/tests/pym_shots.tscn -- <output folder>

func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	MouseGrab.quiet_window(get_window())
	GameState.set_flag("made_character")
	GameState.set_player_class(GameState.PlayerClass.KNIGHT)
	var room: Node3D = load("res://scenes/levels/test_room.tscn").instantiate()
	add_child(room)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	var p: Player = room.get_node("Player")
	var pym: NPC = room.get_node("Pym")
	await get_tree().create_timer(0.5).timeout
	p.global_position = pym.global_position + Vector3(0, 0.05, 1.5)
	pym.start_spar()
	print("no sword worn: ", pym.sword == null)
	pym.stop_spar()
	Inventory.add("knight_sword")
	Equipment.equip("knight_sword")
	p.combat.set_weapon("sword")
	pym.start_spar()
	print("sword worn: ", pym.sword != null, ", counts as a weapon: ", pym._has_weapon())
	pym.set_physics_process(false)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 40
	var i := 0
	for side: float in [2.6, -2.6]:
		cam.look_at_from_position(pym.global_position + Vector3(side, 1.5, 2.2), pym.global_position + Vector3(0, 1.0, 0))
		cam.make_current()
		for pose: Array in [["combat_idle", 0.2], ["block", 0.6], ["slash", 0.4], ["slash", 0.84]]:
			pym.model.hold(pose[0], pose[1], 0.0)
			await get_tree().create_timer(0.15).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out + "pym_%d.png" % i)
			i += 1
	get_tree().quit()
