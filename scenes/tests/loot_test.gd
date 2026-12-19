extends Node
## Looting (GDD §47): beaten enemies have things on them; E opens the window; take one, take all, walk off,
## get hit; empty bodies go, too many turn into sacks; nobody else leaves anything.
##   godot --screen 1 --path . --fixed-fps 60 res://scenes/tests/loot_test.tscn -- <folder for pictures>

var _room: Node3D
var _player: Player
var _fails := 0
var _dir := ""
const SPOT := Vector3(20, 0.05, 20)


func _ready() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_dir = OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	Player.pretend_captured = true
	_room = load("res://scenes/levels/test_room.tscn").instantiate()
	add_child(_room)
	_player = _room.get_node("Player")
	await _frames(10)
	for who in get_tree().get_nodes_in_group("npcs"):
		who.queue_free()
	await _frames(3)

	for id: String in Database.loot:
		var list := Database.get_loot(id)
		for thing: String in list.always.keys() + list.maybe.keys():
			_check("%s: %s exists" % [id, thing], Database.get_item(thing) != null)

	# An orc: look at the body, press E, take one thing, then the rest.
	_put_player()
	var orc := await _beaten(People.orc())
	_check("a beaten orc has something on it", is_instance_valid(orc._loot) and orc._loot.silver >= 3 and orc._loot.silver <= 8)
	orc._loot.things.assign([["beer", 2], ["magic_burger", 1]])
	orc._loot.silver = 6
	await _seconds(2.5)
	_look_at(orc._loot.global_position)
	await _frames(3)
	_check("looking at it: Loot Orc", _player._looked_at == orc._loot and orc._loot.prompt == "Loot Orc")
	await _shot("body")
	await _press("interact")
	var ui := LootUI.of(_player)
	_check("E opens the window, the game goes on", ui.is_open() and not get_tree().paused and UIManager.is_menu_open())
	_check("silver first, then the things", ui.rows().size() == 3)
	await _shot("window")
	var money := PlayerStats.money
	var beers := Inventory.count("beer")
	(ui.rows()[0] as Button).pressed.emit()
	_check("click the silver: yours", PlayerStats.money == money + 6 and ui.rows().size() == 2)
	(ui.rows()[0] as Button).pressed.emit()
	_check("click the beers: both in your bag", Inventory.count("beer") == beers + 2 and ui.rows().size() == 1)
	await _press("pause")
	_check("Esc closes it, no pause menu", not ui.is_open() and not UIManager.is_menu_open() and not get_tree().paused)
	_check("  the rest is still there", orc._loot.things.size() == 1 and orc._loot.can_interact(_player))
	await _press("interact")
	_check("  and E opens it again", ui.is_open() and ui.rows().size() == 1)
	var burgers := Inventory.count("magic_burger")
	await _press("interact")
	_check("E takes everything and closes", not ui.is_open() and Inventory.count("magic_burger") == burgers + 1)
	_check("  nothing to do there now", not orc._loot.can_interact(_player))
	await _seconds(Loot.EMPTY_STAYS + 0.5)
	_check("  the empty body goes", not is_instance_valid(orc))

	# Getting hit and walking off close it.
	var boar := await _beaten(People.animal("boar"))
	_check("a boar: its pelt, no silver", boar._loot.silver == 0 and boar._loot.things[0] == ["boar_pelt", 1])
	boar._loot.interact(_player)
	_check("open", ui.is_open())
	PlayerStats.take_damage(10.0)
	await _frames(3)
	_check("a blow closes it", not ui.is_open() and is_instance_valid(boar._loot))
	boar._loot.interact(_player)
	_player.global_position += Vector3(0, 0, 7)
	await _frames(3)
	_check("walking off closes it", not ui.is_open())
	_put_player()
	await _seconds(8.0)
	_check("a body with loot waits longer than before", is_instance_valid(boar))
	boar._loot.left = 0.01
	await _frames(3)
	_check("  but not for ever", not is_instance_valid(boar))

	# Who leaves nothing.
	for who: Array in [["a townsperson", People.townsperson(1), true, false], ["practice", People.orc(), true, true], ["not beaten by you", People.orc(), false, false]]:
		var n: NPC = who[1]
		n.practice = who[3]
		await _beaten(n, who[2])
		_check("%s: nothing" % who[0], not is_instance_valid(n._loot) and n.state == NPC.State.DEAD)
		n.body_goes()
	await _frames(3)

	# Out of reach, and too many.
	var wolf := await _beaten(People.animal("wolf"))
	var sack := wolf._loot
	wolf.global_position.y -= 6.0
	await _frames(4)
	_check("fell somewhere: a sack where it was", not is_instance_valid(wolf) and is_instance_valid(sack) and sack.global_position.y > 0.0 and sack.things.size() == 1)
	_player.global_position = sack.global_position + Vector3(0, 0, 1.8)
	_look_at(sack.global_position)
	await _frames(4)
	_check("  you can loot it too", _player._looked_at == sack)
	await _shot("sack")
	sack.take_all()
	await _seconds(Loot.EMPTY_STAYS + 0.5)
	_check("  and it goes", not is_instance_valid(sack))
	_put_player()
	var many: Array[NPC] = []
	for i in Loot.MOST_BODIES + 2:
		many.append(await _beaten(People.animal("deer"), true, Vector3(i * 1.5 - 12.0, 0, -6)))
	await _frames(4)
	_check("more than 15: the oldest are sacks", not is_instance_valid(many[0]) and not is_instance_valid(many[1]) and is_instance_valid(many[2]))
	_check("  nothing lost", get_tree().root.find_children("*", "Loot", true, false).size() == Loot.MOST_BODIES + 2)

	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(mini(_fails, 1))


func _put_player() -> void:
	_player.global_position = SPOT
	_player.rotation = Vector3.ZERO
	_player._head.rotation.x = 0.0
	_player.velocity = Vector3.ZERO
	PlayerStats.health = PlayerStats.max_health


func _beaten(n: NPC, by_you: bool = true, off: Vector3 = Vector3(0, 0, -1.8)) -> NPC:
	_room.add_child(n)
	n.place_at(SPOT + off, 0.0)
	await _frames(2)
	n.take_hit(Hit.make(9999.0, Vector3.ZERO, _player if by_you else null, "gun"))
	if not by_you and n.state != NPC.State.DEAD:
		n.take_hit(Hit.make(9999.0, Vector3.ZERO, null, "gun"))
	await _frames(2)
	return n


func _look_at(at: Vector3) -> void:
	var to := at - _player._camera.global_position
	_player.rotation.y = atan2(-to.x, -to.z)
	_player._head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())


func _press(action: String) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


func _shot(called: String) -> void:
	if _dir == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir + "loot_%s.png" % called)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _seconds(s: float) -> void:
	await _frames(int(s * 60.0))


func _check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1
