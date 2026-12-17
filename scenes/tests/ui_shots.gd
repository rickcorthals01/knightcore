extends Node
## Renders screenshots of the HUD and character screen for review.
##   godot --path . res://scenes/tests/ui_shots.tscn -- <output folder>

func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	var room: Node3D = load("res://scenes/levels/test_room.tscn").instantiate()
	add_child(room)
	await _frames(10)
	GameState.set_player_class(GameState.PlayerClass.KNIGHT)
	for m: Dictionary in Training.mentors():
		Training.open(m.id)
	Training.complete("energyknight", "block")
	Clock.day += 1
	for item_id: String in ["debug_knight_helmet", "debug_leather_jacket", "debug_sword", "debug_wizard_hat", "debug_witch_nails"]:
		Inventory.add(item_id)
	Equipment.equip("debug_knight_helmet")
	Equipment.equip("debug_leather_jacket")
	for i in 3:
		Buffs.add("beer")
	Buffs.add("silk_road_smokes")
	Buffs.add("magic_burger")
	Buffs.add("energy_drink")
	Buffs.add("well_rested")
	Buffs.add("hangover")
	Buffs.advance(83.0)
	PlayerStats.take_damage(30.0, true)
	PlayerStats.use_energy(120.0)
	PlayerStats.use_mana(40.0)
	PlayerStats.money = 1234
	await _frames(20)
	_shot(out + "/hud.png")
	room.get_node("Player/CharacterScreen").open()
	await _frames(10)
	_shot(out + "/character_screen.png")
	room.get_node("Player/CharacterScreen").ask_wait()
	await _frames(5)
	_shot(out + "/character_wait.png")
	room.get_node("Player/CharacterScreen").answer_wait(false)
	room.get_node("Player/CharacterScreen").close()
	# The orb, with beat 13's texts (you've replied to the witch), and the Wizard Brew.
	GameState.set_player_class(GameState.PlayerClass.NONE)
	Inventory.add("personal_orb")
	GameState.set_flag("b12_done")
	GameState.set_flag("orb_replied_unknown")
	var orb: OrbUI = room.get_node("Player/OrbUI")
	orb._open_thread = "unknown"
	orb.open()
	await _frames(10)
	_shot(out + "/orb_witch.png")
	orb._open_thread = "energyknight"
	orb._fill()
	await _frames(5)
	_shot(out + "/orb_knight.png")
	orb._asking = "energyknight"
	orb._fill()
	await _frames(5)
	_shot(out + "/orb_sure.png")
	orb.close()
	Buffs.add("brewed")
	await _frames(240)
	_shot(out + "/brewed.png")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)
