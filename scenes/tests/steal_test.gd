extends Node
## Stealing a car someone's driving (GDD §7): some are thrown out, some get out and fight you for it and
## drop the key when they're beaten. Parked cars are in car_test, real traffic in feedback_test.
##   godot --screen 1 --path . --fixed-fps 60 res://scenes/tests/steal_test.tscn -- <folder for pictures>

var _room: Node3D
var _player: Player
var _fails := 0
var _dir := ""


func _ready() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_dir = OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	Player.pretend_captured = true
	NPC.block_chance = 0.0
	_room = load("res://scenes/levels/test_room.tscn").instantiate()
	add_child(_room)
	_player = _room.get_node("Player")
	await _frames(10)
	for who in get_tree().get_nodes_in_group("npcs"):
		who.queue_free()
	await _no_trouble()
	await _step_away()
	await _fight(NPC.Resolve.DEFENSIVE, "punch")
	await _fight(NPC.Resolve.AGGRESSIVE, "sword")
	await _run_off()
	await _you_die()
	var n := 0
	for i in 400:
		var t := TrafficCar.new()
		n += 1 if t.fights_for_it() else 0
		t.free()
	_check("about 45 in 100 fight for it (%d of 400)" % n, n > 130 and n < 230)
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _no_trouble() -> void:
	var t := await _car(NPC.Resolve.COWARDLY)
	_check("look at it: Steal", _player._looked_at == t and t.prompt == "Steal")
	await _press("interact")
	await _seconds(1.0)
	_check("breaking in takes a moment", _player.car == null and t.held and _out().is_empty())
	await _seconds(1.3)
	var c := _player.car
	_check("then you're driving it, and it's yours", c != null and c.is_yours())
	_check("  the driver's on the road, and doesn't fight", _out().size() == 1 and not _out()[0]._provoked)
	await _clean()


func _step_away() -> void:
	var t := await _car(NPC.Resolve.ASSERTIVE)
	await _press("interact")
	_player.global_position += Vector3(8, 0, 0)
	await _seconds(2.5)
	_check("step away: it drives on", _player.car == null and not t.held and _out().is_empty())
	await _clean()


func _fight(mood: NPC.Resolve, with: String) -> void:
	var what: String = "%s, %s: " % [NPC.RESOLVE_NAMES[mood], with]
	var t := await _car(mood)
	await _press("interact")
	await _seconds(1.2)
	var d := t.driver
	_check(what + "the driver gets out and fights you", _player.car == null and d != null and d._provoked and d.target == _player)
	if d == null:
		return
	_check("  on your side of the car (%.1f m)" % d.global_position.distance_to(_player.global_position), d.global_position.distance_to(_player.global_position) < 4.0)
	_look(d.global_position + Vector3.UP * 1.2)
	await _seconds(0.3)
	await _shot("steal_fight_" + with)
	_check("  the car's locked", t.can_interact(_player) and t.prompt == "Locked")
	t.interact(_player)
	await _seconds(2.2)
	_check("  E doesn't open it", _player.car == null)
	var before := PlayerStats.health
	await _until(func() -> bool: return PlayerStats.health < before, 12.0)
	_check("  they hit you", PlayerStats.health < before)
	PlayerStats.health = 100.0
	# Knocked over: up again and on with it.
	var blow := Hit.make(20.0, Vector3(0, 2, 3), _player, "punch")
	blow.knockdown = true
	d.take_hit(blow)
	_check("  knocked over, with %d Health left" % int(d.health), d.is_down() and d.health > 60.0)
	await _until(func() -> bool: return d.state == NPC.State.FIGHT, 6.0)
	_check("  they get up and go on, no better for it", d.state == NPC.State.FIGHT and d.health <= 80.0 and t.key == null)
	PlayerStats.health = 100.0
	for i in 30:
		if d.health <= 0.0:
			break
		d.take_hit(Hit.make(15.0, Vector3(0, 1, 1), _player, with))
		await _frames(6)
	_check("  beaten", d.is_down() and d._beaten)
	await _seconds(1.5)
	_check("  they drop the key", is_instance_valid(t.key) and t.key.prompt == "Take Car Key")
	if not is_instance_valid(t.key):
		return
	_check("  it lies near them, on the floor (%.2f)" % t.key.global_position.y, absf(t.key.global_position.y) < 0.4)
	_check("  still locked", t.can_interact(_player) and t.prompt == "Locked")
	_player.global_position = t.key.global_position + (t.key.global_position - t.global_position).normalized() * Vector3(1.3, 0, 1.3)
	await _frames(5)
	_look(t.key.global_position + Vector3.UP * 0.03)
	await _seconds(0.3)
	await _shot("steal_key_" + with)
	_check("  you can look at it", _player._looked_at == t.key)
	var paint := t.paint
	t.key.interact(_player)
	await _seconds(0.5)
	var cars := get_tree().get_nodes_in_group("taken_cars")
	_check("  the car's yours now", cars.size() == 1 and (cars[0] as Car).is_yours() and (cars[0] as Car).paint == paint)
	if cars.size() == 1:
		(cars[0] as Car).can_interact(_player)
		_check("  Drive", (cars[0] as Car).prompt == "Drive")
		(cars[0] as Car).interact(_player)
		await _frames(5)
		_check("  and off you go", _player.car == cars[0])
	await _clean()


func _run_off() -> void:
	var t := await _car(NPC.Resolve.DEFENSIVE)
	await _press("interact")
	await _seconds(1.2)
	var d := t.driver
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_player.global_position += Vector3(60, 0, 0)
	await _until(func() -> bool: return not t.held, 20.0)
	_check("run off: they get back in and drive on", not t.held and not is_instance_valid(d) and t.can_interact(_player) and t.prompt == "Steal")
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	await _clean()


func _you_die() -> void:
	var t := await _car(NPC.Resolve.AGGRESSIVE)
	await _press("interact")
	await _seconds(1.2)
	_player.is_dead = true
	await _until(func() -> bool: return not t.held, 20.0)
	_check("you die: they drive on", not t.held and _out().is_empty())
	_player.is_dead = false
	# Gone out of sight in the middle of it: nobody's left standing on the road.
	await _press("interact")
	await _seconds(1.2)
	_check("  the same person gets out the next time", t.driver != null and t.driver.look == t._who_looks)
	t.queue_free()
	await _frames(5)
	_check("the car goes: so does the driver", _out().is_empty())
	await _clean()


## A car that stopped for you, with you at its door.
func _car(mood: NPC.Resolve) -> TrafficCar:
	var t := TrafficCar.new()
	t.curve = Curve3D.new()
	t.curve.add_point(Vector3(20, 0, 5))
	t.curve.add_point(Vector3(20, 0, 35))
	t.to = t.curve.get_baked_length()
	t.at = 15.0
	t.top_speed = 0.0
	t.mood = mood
	_room.add_child(t)
	await _frames(3)
	_player.global_position = t.global_transform * Vector3(2.0, 0.1, 0.3)
	_player.velocity = Vector3.ZERO
	_look(t.global_position + Vector3.UP * 0.8)
	await _frames(10)
	return t


func _clean() -> void:
	if _player.car:
		_player.exit_car()
	for n in get_tree().get_nodes_in_group("taken_cars") + get_tree().get_nodes_in_group("traffic") + _out():
		if n is NPC and is_instance_valid(n._ragdoll):
			n._ragdoll.queue_free()
		n.queue_free()
	PlayerStats.health = 100.0
	await _frames(5)


func _out() -> Array:
	return get_tree().get_nodes_in_group("thrown_out").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())


func _look(at: Vector3) -> void:
	var from := _player._camera.global_position
	var d := at - from
	_player.global_rotation.y = atan2(-d.x, -d.z)
	_player._pitch = rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length()))
	_player._head.rotation.x = deg_to_rad(_player._pitch)


func _press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await _frames(2)
	e = InputEventAction.new()
	e.action = action
	Input.parse_input_event(e)
	await _frames(2)


func _shot(file: String) -> void:
	if _dir == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir + file + ".png")


func _until(done: Callable, seconds: float) -> void:
	for i in int(seconds * 60.0):
		if done.call():
			return
		await get_tree().physics_frame


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1
