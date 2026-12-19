extends Node
## Drives from the City gate back to Smalltowne on autopilot, with traffic and road events on, like playing
## (the user's crash on this drive, 2026-12-17). Windowed, so the drawing happens too.
##   godot --screen 1 --path . --fixed-fps 60 res://scenes/tests/drive_back_test.tscn

var _fails := 0
var _town: Node3D
var _player: CharacterBody3D
var _streamer: RegionStreamer


func _ready() -> void:
	GameState.set_flag("made_character", true)
	GameState.set_flag("has_car_keys", true)
	Clock.set_stage(Clock.Stage.MIDDAY)
	Player.pretend_captured = true
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	_streamer = _town.get_node("Regions")
	await _frames(5)
	var car: Car = _town.get_node("StarterCar")
	var end_s := RoadPath.length() - 40.0
	var back := -RoadPath.forward(end_s)
	_player.global_position = RoadPath.point(end_s, 0) + Vector3(0, 1, 0)
	_streamer.update_now()
	await _until(func() -> bool: return _streamer.ground_ready_at(_player.global_position), 60.0)
	await _frames(30)
	car.place(RoadPath.point(end_s, -1.8) + Vector3(0, 0.6, 0), atan2(back.x, back.z))
	await _frames(10)
	car.interact(_player)
	await _frames(5)
	_check("in the car at the City gate", _player.car == car)
	var t := 0.0
	while t < 600.0:
		if not is_instance_valid(car):
			break
		var l := RoadPath.local_of(car.global_position)
		if l.x <= 60.0:
			break
		var ahead := RoadPath.point(l.x - 14.0, -2.0)
		var to := ahead - car.global_position
		var heading := car.global_basis.z
		var turn := atan2(heading.cross(to).y, heading.dot(to))
		Input.action_release("move_left")
		Input.action_release("move_right")
		var steer := clampf(turn * 2.5, -1.0, 1.0)
		if steer > 0.02:
			Input.action_press("move_left", steer)
		elif steer < -0.02:
			Input.action_press("move_right", -steer)
		if car.linear_velocity.length() < 20.0:
			Input.action_press("move_forward", 1.0)
		else:
			Input.action_release("move_forward")
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if fmod(t, 20.0) < 1.0 / 60.0:
			print("  drive: %.0f s, s=%.0f, regions %s" % [t, l.x, _streamer.regions.keys()])
	for a in ["move_forward", "move_left", "move_right"]:
		Input.action_release(a)
	_check("drove back to Smalltowne (%.1f min)" % (t / 60.0), is_instance_valid(car) and RoadPath.local_of(car.global_position).x <= 60.0)
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _until(cond: Callable, seconds: float) -> void:
	for i in int(seconds * 60.0):
		if cond.call():
			return
		await get_tree().physics_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_fails += 1
