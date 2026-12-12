extends Node
## Renders the first-person view: guard, a punch, the block, the sword, a drink, and looking down.
##   godot --path . res://scenes/tests/fp_shots.tscn -- <output folder>

var _out: String
var _player: CharacterBody3D
var _room: Node3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_out = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	GameState.set_flag("made_character")
	_room = load("res://scenes/levels/test_room.tscn").instantiate()
	add_child(_room)
	_player = _room.get_node("Player")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Clock.set_stage(Clock.Stage.AFTERNOON)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	_player.global_position = Vector3(20, 0.05, 27)
	_player.rotation.y = 0.0
	await _seconds(1.0)
	await _shot("fp_guard")
	var arms: FirstPersonArms = _player.fp_arms
	arms.strike("jab_right", 0.1, 0.2)
	await _seconds(0.1)
	await _shot("fp_jab_right")
	await _seconds(0.5)
	arms.strike("jab_left", 0.1, 0.2)
	await _seconds(0.1)
	await _shot("fp_jab_left")
	await _seconds(0.5)
	arms.set_blocking(true)
	_player.combat.set_process(false)
	await _seconds(0.4)
	await _shot("fp_block")
	arms.set_blocking(false)
	_player.combat.set_process(true)
	Inventory.add("debug_sword")
	Equipment.equip("debug_sword")
	_player.combat.set_weapon("sword")
	await _seconds(0.5)
	await _shot("fp_sword")
	arms.strike("slash", 0.16, 0.25)
	await _seconds(0.16)
	await _shot("fp_slash")
	await _seconds(0.6)
	_player.combat.set_weapon("fireball")
	GameState.set_flag("spell_fireball")
	_player.combat.set_weapon("fireball")
	await _seconds(0.4)
	await _shot("fp_fireball_hand")
	Inventory.add("revolver")
	GameState.set_flag("spell_magic_bullets")
	_player.combat.set_weapon("gun")
	await _seconds(0.4)
	await _shot("fp_revolver")
	_player.combat.attack()
	await _seconds(0.03)
	await _shot("fp_revolver_shot")
	await _seconds(0.4)
	_player.combat.set_weapon("fists")
	var beer := ""
	for id in ["beer", "ale", "cheap_beer"]:
		if Database.get_item(id) != null:
			beer = id
			break
	if beer != "":
		Inventory.add(beer)
		var item := Database.get_item(beer)
		var held: Node3D = _player._make_held_item(item)
		arms.left_hand.add_child(held)
		arms.act("drink", 3.0)
		await _seconds(1.0)
		await _shot("fp_drink")
		await _seconds(0.8)
		await _shot("fp_drink_b")
		held.queue_free()
	await _seconds(2.0)
	_player.get_node("Head").rotation.x = deg_to_rad(-80)
	await _seconds(0.3)
	await _shot("fp_look_down")
	# The named people: Tessa, Pym, Rosie, Gerald.
	_player.get_node("Head").rotation.x = deg_to_rad(-5)
	_player.global_position = Vector3(-4, 0.05, 13.2)
	_player.rotation.y = 0.0
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.npc_id in ["tessa", "pym", "rosie", "gerald"]:
			n.rotation.y = PI
	await _seconds(1.0)
	await _shot("fp_named_people")
	print("saved fp shots")
	get_tree().quit()


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out + "/" + file + ".png")
