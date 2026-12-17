class_name GiantSnail
extends AnimatableBody3D
## A snail that drank too much mana water. It crawls up and down between two spots, very slowly.

const SPEED := 0.22

var land: HubLand
var from := Vector2.ZERO
var to := Vector2.ZERO
var _t := 0.3
var _way := 1.0
var _time := 0.0
var _body: Node3D


func _ready() -> void:
	name = "GiantSnail"
	sync_to_physics = false
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 1.35
	col.shape = shape
	col.position = Vector3(0, 1.3, 0.3)
	add_child(col)
	_body = Node3D.new()
	add_child(_body)
	var k := OrcKit.new(_body, "Snail")
	k.bent([Vector3(0, 0.12, 2.2), Vector3(0, 0.34, 1.2), Vector3(0, 0.4, 0.0), Vector3(0, 0.42, -1.3), Vector3(0, 0.95, -1.95)], [0.06, 0.4, 0.5, 0.44, 0.36], "skin_", 9)
	k.ball(Vector3(0, 1.05, -2.05), Vector3(0.36, 0.34, 0.42), "skin_", 9, 6)
	for s: float in [-1.0, 1.0]:
		k.log_(Vector3(s * 0.16, 1.25, -2.15), Vector3(s * 0.34, 1.95, -2.4), 0.06, "skin_", 0.045, 6)
		k.ball(Vector3(s * 0.34, 2.0, -2.42), Vector3.ONE * 0.11, "black", 7, 5)
		k.log_(Vector3(s * 0.12, 0.95, -2.4), Vector3(s * 0.2, 0.85, -2.65), 0.045, "skin_", 0.03, 5)
	# The shell: a rope wound up, smaller and smaller, on both sides.
	k.ball(Vector3(0, 1.5, 0.3), Vector3(0.75, 1.25, 1.25), "shell", 14, 9)
	for s: float in [-1.0, 1.0]:
		var p: Array = []
		var r: Array = []
		for i in 18:
			var a := i * 0.75
			var out := 1.15 - i * 0.062
			p.append(Vector3(s * (0.42 + i * 0.026), 1.5 + sin(a) * out, 0.3 + cos(a) * out))
			r.append(0.2 - i * 0.006)
		k.bent(p, r, "band", 6)
	k.done({"skin_": WorldLook.material("plaster", 0.8, Color(0.82, 0.72, 0.5)), "shell": WorldLook.material("mud", 1.2, Color(1.2, 0.7, 0.42)), "band": WorldLook.material("mud", 0.9, Color(1.6, 1.05, 0.65))})
	_place()


func _physics_process(delta: float) -> void:
	_time += delta
	_t += _way * SPEED * delta / from.distance_to(to)
	if _t > 1.0 or _t < 0.0:
		_t = clampf(_t, 0.0, 1.0)
		_way = -_way
	_place()
	_body.scale.z = 1.0 + 0.05 * sin(_time * 1.5)


func _place() -> void:
	var p := from.lerp(to, _t)
	position = land.local(p, -0.05)
	var d := (to - from) * _way
	rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.y), 0.02 if _time > 0.1 else 1.0)
