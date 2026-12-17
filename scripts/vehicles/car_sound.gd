class_name CarSound
extends Node3D
## The car's engine and its tyres: on wood, stone, dirt or grass, whatever the wheels are on (GDD §41.2). Car makes one the first time
## someone drives it. Off when nobody does.

const Footing := preload("res://scripts/audio/footing.gd")
## What it's on (Footing) -> [sound, how loud].
const TYRES := {
	Footing.WOOD: ["tyre_wood", 0.55],
	Footing.PAVEMENT: ["tyre_stone", 0.2],
	Footing.GROUND: ["rough", 0.4],
	Footing.GRASS: ["tyre_grass", 0.35],
}
const LOOK := 0.08  # seconds between two looks at the wheels

var car: Car
## What the car is on: Footing's word, or "" in the air.
var on_what := ""
var _levels: Dictionary = {}  # tyre sound -> 0..1
var _axles := ["", ""]  # front and back: what they're on
var _wheels: Array = [[], []]
var _look := 0.0
var _players: Dictionary = {}  # sound -> player
var _revs := 0.0
var _was := 0.0
## How long you've been driving at about the same speed: the engine steps back a little.
var _steady := 0.0
var _hush := 0.0
var _time := 0.0


func _ready() -> void:
	for w: VehicleWheel3D in car.find_children("*", "VehicleWheel3D", true, false) if car else []:
		_wheels[0 if w.use_as_steering else 1].append(w)
	for sound: String in ["engine", "tyre_wood", "tyre_stone", "tyre_grass", "rough"]:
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
	_steady = _steady + delta if absf(fast - _was) < 0.06 else 0.0
	if _steady == 0.0:
		_was = fast
	_hush = move_toward(_hush, 1.0 if _steady > 3.0 else 0.0, delta * 0.4)
	_time += delta
	var engine: AudioStreamPlayer = _players.get("engine")
	if engine:
		var runs := car.fuel > 0.0 and not car.is_broken()
		engine.pitch_scale = (0.62 + _revs * 0.75) * (1.0 + 0.012 * sin(_time * 0.83) + 0.009 * sin(_time * 2.17))
		engine.volume_db = linear_to_db((0.2 + gas * 0.14 + fast * 0.1) * (1.0 - 0.4 * _hush) if runs else 0.0001)
	for what: String in TYRES:
		var sound: String = TYRES[what][0]
		_levels[sound] = move_toward(_levels.get(sound, 0.0), 1.0 if what == on_what else 0.0, delta * 6.0)
		var p: AudioStreamPlayer = _players.get(sound)
		if p:
			p.volume_db = linear_to_db(maxf(0.0001, _levels[sound] * clampf(fast * 2.0, 0.0, 1.0) * float(TYRES[what][1])))
			p.pitch_scale = 0.6 + fast * 0.6  # the boards go by quicker


func _physics_process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0 and car != null and car.driver != null:
		_look = LOOK
		_feel()


## Looks under both axles. Wood counts as soon as one of them is on it, with all its wheels.
## (With rays: a wheel's get_contact_body() can be a body that's already gone, and then the game crashes.)
func _feel() -> void:
	var space := car.get_world_3d().direct_space_state
	var down := false
	for i in 2:
		var under := ""
		for w: VehicleWheel3D in _wheels[i]:
			var from := w.global_position
			var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (w.wheel_radius + 0.2), car.collision_mask, [car.get_rid()])
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or not hit.collider is StaticBody3D:
				continue
			down = true
			under = Footing.under(hit.position, hit.collider)
			if under != Footing.WOOD:
				break  # one wheel against a tree isn't a bridge
		if under != "" and _axles[i] != "" and (under == Footing.WOOD) != (_axles[i] == Footing.WOOD) and absf(car.speed()) > 1.0:
			Sfx.play("boards", Vector3.INF, 1.0, -8.0 + minf(absf(car.speed()) * 0.2, 4.0))
		if under != "":
			_axles[i] = under
	if not down:
		on_what = ""
	elif Footing.WOOD in _axles:
		on_what = Footing.WOOD
	else:
		on_what = _axles[0]
