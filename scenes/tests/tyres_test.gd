extends Node
## What the tyres sound like: drives over bridges, streets, dirt and grass.
##   godot --headless --fixed-fps 60 --path . res://scenes/tests/tyres_test.tscn

const Footing := preload("res://scripts/audio/footing.gd")
var _fails := 0
var _player: Player
var _car: Car
var _streamer: RegionStreamer


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


func _ready() -> void:
	GameState.set_flag("made_character", true)
	GameState.set_flag("radio", "")
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	var town: Node3D = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(town)
	_player = town.get_node("Player")
	RoadEvents.enabled = false
	await _wait(1.0)
	_streamer = get_tree().get_first_node_in_group("region_streamer")
	_car = get_tree().get_first_node_in_group("cars")
	_player.enter_car(_car)
	await _wait(0.5)
	for sound: String in ["engine", "tyre_wood", "tyre_stone", "tyre_grass", "rough"]:
		var s := Sfx.loop(sound) as AudioStreamWAV
		_check("%s is there, uncompressed (or it ticks)" % sound, s != null and s.format == AudioStreamWAV.FORMAT_16_BITS)
	_check("boards knock", Sfx.has("boards"))
	await _drive("the road", RoadPath.point(600, 2), RoadPath.point(640, 2), [Footing.PAVEMENT])
	await _drive("beside the road", RoadPath.point(600, 12), RoadPath.point(625, 12), [Footing.GRASS])
	var lodge := HuntersLodge.get_land()
	var d := Vector2(36, -14).normalized() * 11.0
	var b := HuntersLodge.BRIDGE
	await _bridge("the Hunters' Lodge bridge", lodge.frame * lodge.local(b - d, 0.4), lodge.frame * lodge.local(b + d, 0.4), Footing.WOOD)
	b = Vector2(294.5, 152.4)
	d = Vector2(-32, 20).normalized() * 17.0
	await _bridge("the orc drawbridge", OrcLand.spot(b - d, 0.4), OrcLand.spot(b + d, 0.4), Footing.WOOD)
	var g := (Vector2(268, 154) - Vector2(310, 122)).normalized()
	await _bridge("the goblins' stone bridge", GoblinLand.spot(GoblinLand.BRIDGE - g * 14.5, 0.4), GoblinLand.spot(GoblinLand.BRIDGE + g * 14.5, 0.4), Footing.PAVEMENT)
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(mini(_fails, 1))


func _bridge(what: String, a: Vector3, b: Vector3, want: String) -> void:
	_car.freeze = true
	_car.global_position = a + Vector3.UP
	_streamer.update_now()
	await _wait(20.0)
	await _drive(what, a, b, [want])


## Pushes the car from a to b and notes what it was on.
func _drive(what: String, a: Vector3, b: Vector3, want: Array) -> void:
	var dir := (b - a).normalized()
	_car.freeze = true
	_car.global_transform = Transform3D(Basis.looking_at(-dir), a + Vector3.UP * 0.6)
	_car.freeze = false
	_car.linear_velocity = Vector3.ZERO
	await _wait(1.5)
	var heard := {}
	Sfx.last.clear()
	var i := 0
	while _car.global_position.distance_to(a) < a.distance_to(b) and i < 600:
		i += 1
		_car.linear_velocity = Vector3(dir.x * 8.0, _car.linear_velocity.y, dir.z * 8.0)
		await get_tree().physics_frame
		if i > 20:
			heard[_car._sound.on_what] = heard.get(_car._sound.on_what, 0) + 1
	print("      ended ", _car.global_position.distance_to(b), " m from the end")
	if i >= 600:
		var q := PhysicsShapeQueryParameters3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.4, 1.2, 5.0)
		q.shape = box
		q.transform = _car.global_transform.translated(Vector3.UP * 0.9)
		q.exclude = [_car.get_rid()]
		print("      STUCK against ", _car.get_world_3d().direct_space_state.intersect_shape(q).map(func(h: Dictionary) -> String: return "%s at %s" % [h.collider.get_path(), _car.to_local(h.collider.global_position)]))
	var loud: Array = want.filter(func(w: String) -> bool: return heard.get(w, 0) > 20)
	_check("%s: %s (knocks: %d)" % [what, heard, Sfx.last.count("boards")], loud.size() == want.size() and (Footing.WOOD in want) == heard.has(Footing.WOOD))


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
