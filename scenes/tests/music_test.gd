extends Node
## Smalltowne's tune, the car radio's, and when they're quiet.
##   godot --headless --path . res://scenes/tests/music_test.tscn

var _fails := 0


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
	var p: Player = town.get_node("Player")
	var m: Variant = p.music
	p.global_position = Vector3(16.5, 0.3, 0)
	await _wait(4.0)
	_check("Smalltowne has its tune (%.0f s, goes round)" % m._place.stream.get_length(), m._place.playing and m._place.stream.loop)
	_check("at full loudness: %.1f dB" % m._place.volume_db, absf(m._place.volume_db - m.LOUD) < 0.5)
	p.global_position = RoadPath.point(700, 0) + Vector3.UP
	await _wait(4.0)
	_check("the forest road is quiet", not m._place.playing and not m._radio.playing)
	p.global_position = Vector3(16.5, 0.3, 0)
	await _wait(3.5)
	var car := get_tree().get_first_node_in_group("cars") as Car
	p.enter_car(car)
	p.radio.tune("energy")
	await _wait(3.5)
	_check("in the car with the radio on: only the radio", m._radio.playing and not m._place.playing)
	p.radio.tune("")
	await _wait(3.5)
	_check("radio off: the town again", not m._radio.playing and (m._place.playing or m.place_wanted() == 0.0))
	p.exit_car()
	GameSettings.music_volume = 0.0
	GameSettings.apply_music()
	_check("Music at 0%: silent", AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")) and not AudioServer.is_bus_mute(0))
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(mini(_fails, 1))


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
