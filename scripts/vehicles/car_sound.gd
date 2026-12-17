class_name CarSound
extends Node3D
## The car's engine, the wind and the tyres on rough ground (GDD §41.2). Car makes one the first time
## someone drives it. Off when nobody does.

var car: Car
var _players: Dictionary = {}  # sound -> player
var _revs := 0.0


func _ready() -> void:
	for sound: String in ["engine", "wind", "rough"]:
		var stream := Sfx.loop(sound)
		if stream == null:
			continue
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.volume_db = -60.0
		add_child(p)
		_players[sound] = p


func _process(delta: float) -> void:
	var on := car != null and car.driver != null
	for sound: String in _players:
		var p: AudioStreamPlayer = _players[sound]
		if on and not p.playing:
			p.play(randf() * 1.5)
		elif not on and p.playing:
			p.stop()
	if not on:
		return
	var fast := clampf(absf(car.speed()) / Car.MAX_SPEED, 0.0, 1.8)
	var gas := clampf(absf(car.engine_force) / Car.ENGINE_FORCE, 0.0, 1.0)
	_revs = move_toward(_revs, fast + gas * 0.18, delta * 1.6)
	var engine: AudioStreamPlayer = _players.get("engine")
	if engine:
		var runs := car.fuel > 0.0 and not car.is_broken()
		engine.pitch_scale = 0.62 + _revs * 0.75
		engine.volume_db = linear_to_db((0.2 + gas * 0.14 + fast * 0.1) if runs else 0.0001)
	var wind: AudioStreamPlayer = _players.get("wind")
	if wind:
		wind.pitch_scale = 0.8 + fast * 0.35
		wind.volume_db = linear_to_db(maxf(0.0001, smoothstep(0.35, 1.3, fast) * 0.3))
	var rough: AudioStreamPlayer = _players.get("rough")
	if rough:
		rough.volume_db = linear_to_db(maxf(0.0001, clampf(fast * 2.0, 0.0, 1.0) * 0.4 if car.off_road else 0.0001))
