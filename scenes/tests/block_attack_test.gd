extends Node
## Attacking while you block ends the block (GDD §40.9b), and the weapon wheel, with the real buttons. A folder after --: pictures.
## Headless: not with --fixed-fps (parries go by the real clock).

var _room: Node3D
var _player: Player
var _combat: PlayerCombat
var _fails := 0
var _dir := ""


func _ready() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_dir = OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Player.pretend_captured = true
	NPC.block_chance = 0.0
	_room = load("res://scenes/levels/test_room.tscn").instantiate()
	add_child(_room)
	_player = _room.get_node("Player")
	_combat = _player.combat
	await _frames(10)
	for who in get_tree().get_nodes_in_group("npcs"):
		who.queue_free()
	_player.global_position = Vector3(20, 0.05, 20)
	_player.rotation = Vector3.ZERO
	var t := People.templar()
	t.aggressive = false
	t.practice = true
	_room.add_child(t)
	t.global_position = _player.global_position + Vector3(0, 0, -1.3)
	t.set_process(false)
	t.set_physics_process(false)
	await _frames(5)
	PlayerStats.refill()

	# Fists.
	_mouse(MOUSE_BUTTON_RIGHT, true)
	await _frames(30)
	_check("you block", _combat.is_blocking)
	var health := t.health
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _frames(2)
	_check("a click: the block is over and you punch", not _combat.is_blocking and _combat.is_attacking)
	var hurt := PlayerStats.health
	_player.take_hit(Hit.make(10.0, Vector3.ZERO, t, "enemy"))
	_check("  a hit right then lands in full", hurt - PlayerStats.health > 9.0)
	_mouse(MOUSE_BUTTON_LEFT, false)
	await _frames(20)
	_check("  and the punch lands", t.health < health)
	_check("  no block yet", not _combat.is_blocking)
	await _frames(20)
	_check("still holding the button: your guard comes back", _combat.is_blocking)
	var parries := [0]
	_combat.parried.connect(func(_s: Node) -> void: parries[0] += 1)
	PlayerCombat.all_moves = true
	_combat.set_weapon("fists")
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _frames(2)
	_mouse(MOUSE_BUTTON_LEFT, false)
	while not _combat.is_blocking:
		await _frames(1)
	_player.take_hit(Hit.make(10.0, Vector3.ZERO, t, "enemy"))
	_check("  that's a block, not a free parry", parries[0] == 0)
	_mouse(MOUSE_BUTTON_RIGHT, false)
	await _frames(5)
	_mouse(MOUSE_BUTTON_RIGHT, true)
	await _frames(3)
	_player.take_hit(Hit.make(10.0, Vector3.ZERO, t, "enemy"))
	_check("  a new press still parries", parries[0] == 1)
	# Quick clicks: the guard doesn't flap.
	await _frames(20)
	PlayerStats.refill()
	var ups := 0
	for i in 5:
		_mouse(MOUSE_BUTTON_LEFT, true)
		await _frames(2)
		_mouse(MOUSE_BUTTON_LEFT, false)
		for k in 25:
			await _frames(1)
			ups += 1 if _combat.is_blocking else 0
	_check("clicking on: the guard stays down in between", ups == 0)
	await _frames(40)
	# No Energy: the block stays.
	PlayerCombat.all_moves = false
	_combat.set_weapon("fists")
	PlayerStats.energy = 3.0
	PlayerStats.set_process(false)
	await _frames(2)
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _frames(2)
	_mouse(MOUSE_BUTTON_LEFT, false)
	_check("too little Energy to punch: you keep blocking", _combat.is_blocking and not _combat.is_attacking)
	PlayerStats.set_process(true)
	PlayerStats.refill()
	# A heavy blow out of a block, and calling it off.
	print("  the Templar: health %.0f, state %d, %.1f m away" % [t.health, t.state, t.global_position.distance_to(_player.global_position)])
	t.queue_free()
	t = People.templar()
	t.aggressive = false
	_room.add_child(t)
	t.global_position = _player.global_position - _player.global_basis.z * 1.3
	t.set_process(false)
	t.set_physics_process(false)
	PlayerCombat.all_moves = true
	_combat.set_weapon("sword")
	await _frames(30)
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _frames(3)
	_check("sword: holding the click ends the block at once", not _combat.is_blocking)
	await _frames(35)
	_check("  while you hold it, the sword is drawn back", _combat._arms.model.current_clip == "sword_charge")
	var heavies := [0]
	_combat.heavy_landed.connect(func(_s: Node) -> void: heavies[0] += 1)
	_mouse(MOUSE_BUTTON_LEFT, false)
	await _frames(4)
	_check("  the heavy swing starts", _combat._arms._action.begins_with("sword"))
	await _frames(36)
	_check("  and letting go is a heavy blow", heavies[0] == 1)
	await _frames(40)
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _frames(10)
	_mouse(MOUSE_BUTTON_RIGHT, false)
	await _frames(3)
	_mouse(MOUSE_BUTTON_RIGHT, true)
	await _frames(3)
	_check("  pressing block again calls it off", _combat.is_blocking)
	_mouse(MOUSE_BUTTON_LEFT, false)
	await _frames(5)
	_check("  ...and no swing comes", _combat.is_blocking and not _combat.is_attacking)
	_combat.set_weapon("flames")
	await _frames(20)
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _frames(10)
	_check("Fire Stream out of a block", _combat.spells.flaming and not _combat.is_blocking)
	_mouse(MOUSE_BUTTON_LEFT, false)
	await _frames(10)
	_check("  and the block is back after it", _combat.is_blocking)
	_combat.set_weapon("sword")
	for again in 2:
		_combat._swing_left = again == 1
		await _frames(60)
		_combat.attack()
		await _frames(2)
		_check("a swing out of a block always comes from the left", _combat._arms._action == "sword_left")
	_mouse(MOUSE_BUTTON_RIGHT, false)
	await _frames(60)
	_combat.attack()
	await _frames(2)
	_check("  the next one from the right", _combat._arms._action == "sword_right")
	await _frames(50)
	await _wheel()
	_mouse(MOUSE_BUTTON_RIGHT, true)
	t.global_position.z -= 12.0
	if _dir != "":
		for w: String in ["fists", "sword", "fireball", "gun"]:
			PlayerStats.refill()
			_combat.set_weapon(w)
			_combat._left_next = false
			_combat._swing_left = false
			await _frames(60)
			_combat.attack()
			for i in 8:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(_dir + "%s_%d.png" % [w, i])
				await _frames([1, 1, 2, 2, 4, 8, 16, 1][i])
	_mouse(MOUSE_BUTTON_RIGHT, false)
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


## Holding the switch button.
func _wheel() -> void:
	PlayerCombat.all_moves = false
	GameState.set_player_class(GameState.PlayerClass.KNIGHT)
	Inventory.add("debug_sword")
	Equipment.equip("debug_sword")
	Inventory.add("revolver")
	GameState.set_flag("spell_magic_bullets", true)
	GameState.set_flag("spell_fireball", true)
	_combat.set_weapon("fists")
	var list := _combat.cycle()
	print("  the wheel: ", list)
	_switch(true)
	await _frames(3)
	_switch(false)
	await _frames(3)
	_check("a tap: the next weapon, no wheel", _combat.weapon == list[1] and not _combat.is_wheel_open())
	_combat.set_weapon("fists")
	_switch(true)
	await _frames(20)
	_check("holding it opens the wheel", _combat.is_wheel_open())
	var view := _player.rotation.y
	for way: Array in [[Vector2(0, 80), 2], [Vector2(-160, -80), 3], [Vector2(200, 0), 1]]:
		_move(way[0])
		await _frames(3)
		_check("  mouse over %s" % list[way[1]], _combat._wheel.picked == way[1])
	_check("  your view stays still", is_equal_approx(_player.rotation.y, view))
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _frames(3)
	_mouse(MOUSE_BUTTON_LEFT, false)
	await _frames(3)
	_check("  and a click doesn't attack", not _combat.is_attacking)
	if _dir != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_dir + "wheel.png")
	_check("  nothing changes until you let go", _combat.weapon == "fists")
	_switch(false)
	await _frames(3)
	_check("  let go: you hold the %s" % list[1], _combat.weapon == list[1] and not _combat.is_wheel_open())
	_switch(true)
	await _frames(20)
	_switch(false)
	await _frames(3)
	_check("  opened and not moved: you keep it", _combat.weapon == list[1])
	_move(Vector2(50, 0))
	await _frames(3)
	_check("  and the mouse turns your view again", not is_equal_approx(_player.rotation.y, view))
	_player.rotation = Vector3.ZERO
	PlayerCombat.all_moves = true
	await _frames(3)


func _switch(down: bool) -> void:
	for e in InputMap.action_get_events("switch_weapon"):
		if e is InputEventKey:
			var k := e.duplicate() as InputEventKey
			k.pressed = down
			Input.parse_input_event(k)
			return


func _move(by: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.relative = by
	Input.parse_input_event(e)


func _mouse(button: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = down
	Input.parse_input_event(e)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1
