extends Node
## Renders combat for review: a punched mannequin ragdoll, the sword, blocking, a Fireball
## blast, and the Templar fight.
##   godot --path . res://scenes/tests/combat_shots.tscn -- <output folder>

var _out: String
var _player: CharacterBody3D
var _room: Node3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_out = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	_room = load("res://scenes/levels/test_room.tscn").instantiate()
	_room.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_room)
	_player = _room.get_node("Player")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Clock.set_stage(Clock.Stage.AFTERNOON)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(5)
	# 1. Ragdoll: knock out 3 townsfolk.
	_player.global_position = Vector3(20, 0.05, 27)
	_player.rotation.y = 0.0
	await _frames(3)
	People.spawn_townsfolk(_player, 3)
	await _frames(3)
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.npc_id.begins_with("townsperson"):
			n.take_hit(_knock(Vector3(randf_range(-1, 1), 0.5, -5)))
	await _seconds(1.2)
	await _shot("combat_ragdolls")
	# 2. Sword, and blocking with it.
	Inventory.add("debug_sword")
	Equipment.equip("debug_sword")
	_player.combat.set_weapon("sword")
	await _frames(10)
	await _shot("combat_sword")
	_player.combat.is_blocking = true
	_player.combat.set_process(false)
	for i in 30:
		_player.combat._pose_arms(1.0 / 60.0)
		await get_tree().process_frame
	await _shot("combat_block")
	_player.combat.set_process(true)
	# 3. The Templar fight.
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.npc_id.begins_with("townsperson"):
			if n._ragdoll:
				n._ragdoll.queue_free()
			n.queue_free()
	_player.global_position = Vector3(20, 0.05, 27)
	_player.combat.set_weapon("fists")
	await _frames(3)
	People.spawn_templar_fight(_player)
	await _seconds(2.6)
	await _shot("combat_fight")
	# 4. Fireball, just as it lands.
	GameState.set_flag("spell_fireball")
	_player.combat.set_weapon("fireball")
	await _frames(5)
	await _shot("combat_fireball_hand")
	PlayerStats.refill()
	await _player.combat.attack()
	await _seconds(0.12)
	await _shot("combat_fireball_blast")
	print("saved combat shots")
	get_tree().quit()


func _knock(push: Vector3) -> Hit:
	var h := Hit.make(5.0, push, _player, "fire")
	h.knockdown = true
	return h


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out + "/" + file + ".png")


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
