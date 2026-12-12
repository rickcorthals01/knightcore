extends Node
## Automated movement test for the first-person player.
## Run from the project folder (leave out --headless to include the mouse-look checks):
##   godot --headless --fixed-fps 60 res://scenes/tests/player_test.tscn
## Prints PASS/FAIL per check and exits with the number of failures.

var _fails := 0
var _room: Node3D
var _player: CharacterBody3D


func _ready() -> void:
	_room = load("res://scenes/levels/test_room.tscn").instantiate()
	add_child(_room)
	_player = _room.get_node("Player")
	await _frames(30)
	_check("starts on the floor", _player.is_on_floor())

	# Mouse look: send real mouse motion through the input pipeline (HUD included).
	# Needs a real window: headless runs can't capture the mouse, so this part is skipped there.
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		await _test_mouse_look()
	else:
		print("SKIP  mouse look (headless: run without --headless to include it)")

	# Walking
	await _place(Vector3(0, 0.05, 20))
	var z0 := _player.global_position.z
	await _hold(["move_forward"], 1.0)
	var walked := z0 - _player.global_position.z
	_check("walks about 4.5 m in 1 s (got %.2f)" % walked, walked > 3.5 and walked < 5.0)

	# Sprinting uses Energy
	PlayerStats.energy = PlayerStats.max_energy
	await _place(Vector3(0, 0.05, 20))
	z0 = _player.global_position.z
	await _hold(["move_forward", "sprint"], 1.0)
	var sprinted := z0 - _player.global_position.z
	_check("sprints faster than walking (got %.2f m)" % sprinted, sprinted > 6.0)
	_check("sprinting used Energy (now %.0f)" % PlayerStats.energy, PlayerStats.energy < PlayerStats.max_energy - 10.0)

	# Energy runs out and sprint stops
	PlayerStats.energy = 5.0
	await _place(Vector3(0, 0.05, 20))
	z0 = _player.global_position.z
	await _hold(["move_forward", "sprint"], 1.0)
	var tired := z0 - _player.global_position.z
	_check("can't sprint with no Energy (got %.2f m)" % tired, tired < 5.0)
	await _frames(150)
	_check("Energy regenerates (now %.0f)" % PlayerStats.energy, PlayerStats.energy > 20.0)

	# Jumping
	await _place(Vector3(0, 0.05, 20))
	await _frames(10)
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	var peak := 0.0
	for i in 40:
		await get_tree().physics_frame
		peak = maxf(peak, _player.global_position.y)
	_check("jumps about 1 m high (peak %.2f)" % peak, peak > 0.7 and peak < 1.5)
	await _frames(60)
	_check("lands again", _player.is_on_floor())

	# Crouching
	Input.action_press("crouch")
	await _frames(40)
	var shape := _player.get_node("CollisionShape3D").shape as CapsuleShape3D
	_check("crouching shrinks to 1.2 m (got %.2f)" % shape.height, absf(shape.height - 1.2) < 0.05)
	Input.action_release("crouch")
	await _frames(40)
	_check("stands back up to 1.8 m (got %.2f)" % shape.height, absf(shape.height - 1.8) < 0.05)

	# Stairs (25 cm steps, platform top at 2.5 m)
	await _place(Vector3(10, 0.05, -3))
	var top := await _hold(["move_forward"], 3.0)
	_check("climbs the stairs (highest %.2f)" % top, top > 2.3)

	# 30 cm step: climbable. 50 cm step: blocked without jumping.
	await _place(Vector3(17, 0.05, -3))
	top = await _hold(["move_forward"], 1.0)
	_check("steps up a 30 cm ledge (highest %.2f)" % top, top > 0.25)
	await _place(Vector3(20, 0.05, -3))
	top = await _hold(["move_forward"], 1.5)
	_check("can't walk up a 50 cm ledge (highest %.2f)" % top, top < 0.2)

	# Ramps: 30° is walkable, 50° is not
	await _place(Vector3(-12, 0.05, -12))
	await _hold(["move_forward"], 2.0)
	_check("walks up the 30° ramp (height %.2f)" % _player.global_position.y, _player.global_position.y > 1.5)
	await _place(Vector3(-6, 0.05, -12))
	await _hold(["move_forward"], 2.0)
	_check("can't walk up the 50° ramp (height %.2f)" % _player.global_position.y, _player.global_position.y < 1.0)

	# Crouch tunnel (roof at 1.4 m, from z 13 to 7)
	await _place(Vector3(4, 0.05, 15))
	await _hold(["move_forward"], 2.0)
	_check("standing, blocked by the tunnel (z %.2f)" % _player.global_position.z, _player.global_position.z > 13.0)
	await _place(Vector3(4, 0.05, 15))
	await _hold(["move_forward", "crouch"], 4.5)
	_check("crouched, gets through the tunnel (z %.2f)" % _player.global_position.z, _player.global_position.z < 6.8)

	# Can't stand up under the roof
	await _place(Vector3(4, 0.05, 15))
	Input.action_press("crouch")
	await _hold(["move_forward"], 2.0)
	Input.action_release("crouch")
	await _frames(30)
	_check("stays crouched under the roof (height %.2f)" % shape.height, shape.height < 1.3)

	# Sleeping: look at the bed, press E.
	await _place(Vector3(-5, 0.05, 19.4))
	var head := _player.get_node("Head") as Node3D
	head.rotation.x = deg_to_rad(-40.0)
	await _frames(5)
	var hud := _player.get_node("HUD")
	_check("looking at the bed shows '[E]  Sleep (10 silver)' (got '%s')" % hud._prompt.text, hud._prompt.text == "[E]  Sleep (10 silver)")
	# Broke: the room costs 10 silver.
	PlayerStats.money = 0
	var broke_press := InputEventAction.new()
	broke_press.action = "interact"
	broke_press.pressed = true
	Input.parse_input_event(broke_press)
	await _frames(3)
	_check("no silver: you can't sleep", not get_tree().paused and hud.notice_text() == "Not enough silver")
	var release := InputEventAction.new()
	release.action = "interact"
	Input.parse_input_event(release)
	await _frames(3)
	PlayerStats.earn(15)
	var stage_before := int(Clock.stage)
	var day_before := Clock.day
	PlayerStats.take_damage(50.0, true)
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	Input.parse_input_event(press)
	await _frames(2)
	_check("the game pauses while you sleep", get_tree().paused)
	await _frames(300)
	var stages_moved := (Clock.day - day_before) * Clock.STAGE_COUNT + int(Clock.stage) - stage_before
	_check("sleeping skips 3 stages (moved %d)" % stages_moved, stages_moved == 3)
	_check("sleeping restores Health", is_equal_approx(PlayerStats.health, PlayerStats.max_health))
	_check("you can move again after waking", not get_tree().paused)
	_check("the room cost 10 silver", PlayerStats.money == 5)
	head.rotation.x = 0.0

	# Quick slot 1: drink a beer.
	Buffs.clear()
	Inventory.add("beer", 11)
	QuickSlots.assign(0, "beer")
	await _place(Vector3(3, 0.05, 20))  # Facing the training dummy, 3 m away.
	_send_action("quick_slot_1")
	await _frames(20)
	_check("pressing 1 starts drinking (hand busy)", _player.is_using_item)
	await _frames(120)
	_check("...and then you've had a beer", Buffs.count("beer") == 1 and Inventory.count("beer") == 10)
	# The 11th beer: vomit on the dummy and black out.
	for i in 9:
		Buffs.add("beer")
	var dummy := _room.get_node("TrainingDummy")
	var stage_before_vomit := (Clock.day * Clock.STAGE_COUNT) + int(Clock.stage)
	_send_action("quick_slot_1")
	await _frames(510)  # Drink 1.6 s, vomit 1.8 s, fade out 1 s, out cold 1.2 s, fade in 1.6 s.
	_check("the vomit hit the dummy (health %d)" % dummy.health, dummy.health < dummy.max_health)
	var moved_by_blackout := (Clock.day * Clock.STAGE_COUNT) + int(Clock.stage) - stage_before_vomit
	_check("blacked out: 2 stages later (moved %d)" % moved_by_blackout, moved_by_blackout == 2)
	_check("woke up with a Hangover", Buffs.has("hangover"))
	_check("same spot (z %.1f)" % _player.global_position.z, absf(_player.global_position.z - 20.0) < 0.5)
	_check("the game runs again", not get_tree().paused and not _player.is_using_item)
	Buffs.clear()

	print("\n%s: %d failure(s)" % ["ALL PASSED" if _fails == 0 else "FAILED", _fails])
	get_tree().quit(_fails)


func _test_mouse_look() -> void:
	var yaw0 := _player.rotation.y
	var head := _player.get_node("Head") as Node3D
	for i in 5:
		var motion := InputEventMouseMotion.new()
		motion.relative = Vector2(20, 10)
		motion.position = get_viewport().get_visible_rect().size * 0.5
		Input.parse_input_event(motion)
		await get_tree().process_frame
	_check("mouse turns the view left/right (yaw %.1f°)" % rad_to_deg(_player.rotation.y - yaw0), absf(_player.rotation.y - yaw0) > 0.1)
	_check("mouse tilts the view up/down (pitch %.1f°)" % rad_to_deg(head.rotation.x), absf(head.rotation.x) > 0.05)
	head.rotation.x = 0.0


func _place(pos: Vector3) -> void:
	for a: String in ["move_forward", "sprint", "crouch", "jump"]:
		Input.action_release(a)
	_player.global_position = pos
	_player.rotation = Vector3.ZERO  # Facing -Z
	_player.velocity = Vector3.ZERO
	await _frames(2)  # Let the player see the keys released.


func _hold(actions: Array, seconds: float) -> float:
	for a: String in actions:
		Input.action_press(a)
	var peak := -INF
	for i in int(seconds * 60.0):
		await get_tree().physics_frame
		peak = maxf(peak, _player.global_position.y)
	for a: String in actions:
		Input.action_release(a)
	return peak


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_fails += 1


func _send_action(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
