class_name SwampCritter
extends Node3D
## The Mud Swamps' harmless animals that stay on their spot: frogs that sing (and go silent when danger
## is near, SwampLife decides) and beavers that go back and forth. Both dive when you come close.

const CLOSE := {"frog": 2.8, "beaver": 6.0}

var kind := "frog"
var silent := false
var _home: Vector3
var _far := Vector3.ZERO  # beavers: the other end of their walk, from home
var _time := 0.0
var _under := 0.0
var _throat: MeshInstance3D
var _words: Label3D


static func frog(at: Vector3, yaw: float) -> SwampCritter:
	var c := SwampCritter.new()
	c.name = "Frog"
	c.position = at
	c.rotation.y = yaw
	c._time = yaw * 3.0
	return c


static func beaver(at: Vector3, to: Vector3) -> SwampCritter:
	var c := SwampCritter.new()
	c.kind = "beaver"
	c.name = "Beaver"
	c.position = at
	c._far = to - at
	c._time = at.x
	return c


func _ready() -> void:
	_home = position
	var k := OrcKit.new(self, kind.capitalize())
	k.see = 80.0
	if kind == "frog":
		k.ball(Vector3(0, 0.17, 0.02), Vector3(0.19, 0.16, 0.23), "green", 9, 6)
		k.ball(Vector3(0, 0.24, -0.17), Vector3(0.17, 0.11, 0.14), "green", 9, 5)
		for s: float in [-1.0, 1.0]:
			k.ball(Vector3(s * 0.1, 0.35, -0.18), Vector3.ONE * 0.065, "eye", 7, 5)
			k.ball(Vector3(s * 0.11, 0.355, -0.235), Vector3.ONE * 0.028, "black", 5, 4)
			k.ball(Vector3(s * 0.2, 0.1, 0.12), Vector3(0.08, 0.09, 0.17), "green", 7, 4)
			k.ball(Vector3(s * 0.17, 0.04, -0.14), Vector3(0.05, 0.04, 0.1), "green", 6, 4)
		k.done({"green": WorldLook.material("moss", 0.7, Color(1.9, 3.0, 1.0), true), "eye": OrcKit.glow(Color(1.0, 0.85, 0.25), 0.4)})
		_throat = MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.12
		ball.height = 0.24
		ball.radial_segments = 10
		ball.rings = 5
		_throat.mesh = ball
		var pale := StandardMaterial3D.new()
		pale.albedo_color = Color(0.85, 0.85, 0.5)
		_throat.material_override = pale
		_throat.position = Vector3(0, 0.14, -0.25)
		_throat.visibility_range_end = 80.0
		add_child(_throat)
		_words = Label3D.new()
		_words.text = "ribbit"
		_words.font_size = 40
		_words.pixel_size = 0.005
		_words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_words.modulate = Color(0.85, 1.0, 0.6, 0.0)
		_words.outline_modulate = Color(0.05, 0.12, 0.05, 0.0)
		_words.visibility_range_end = 45.0
		add_child(_words)
	else:
		k.ball(Vector3(0, 0.32, 0.05), Vector3(0.27, 0.28, 0.42), "fur", 10, 6)
		k.ball(Vector3(0, 0.46, -0.4), Vector3(0.18, 0.17, 0.2), "fur", 9, 6)
		k.box(Vector3(0, 0.37, -0.6), Vector3(0.1, 0.1, 0.03), "yellow")  # the teeth
		k.box(Vector3(0, 0.16, 0.66), Vector3(0.3, 0.05, 0.5), "dark", Vector3(0.12, 0, 0))
		for s: float in [-1.0, 1.0]:
			k.ball(Vector3(s * 0.1, 0.53, -0.53), Vector3.ONE * 0.03, "black", 5, 4)
			k.ball(Vector3(s * 0.13, 0.62, -0.36), Vector3.ONE * 0.05, "fur", 5, 4)
			for z: float in [-0.2, 0.28]:
				k.log_(Vector3(s * 0.17, 0.2, z), Vector3(s * 0.19, 0.0, z - 0.03), 0.07, "fur")
		k.log_(Vector3(-0.45, 0.42, -0.62), Vector3(0.45, 0.45, -0.6), 0.035, "straw")  # always carrying a stick
		k.done({"fur": WorldLook.material("mud", 0.9, Color(1.15, 0.8, 0.55), true)})


func _process(delta: float) -> void:
	_time += delta
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var away := cam.global_position.distance_to(global_position + Vector3.UP)
	if away > 90.0:
		return
	if _under > 0.0:
		_under -= delta
		if _under <= 0.0 and away < CLOSE[kind] + 3.0:
			_under = 1.0
		visible = _under <= 0.0
		return
	if away < CLOSE[kind]:
		_under = 7.0
		return
	if kind == "beaver":
		var t := pingpong(_time * 0.55 / maxf(_far.length(), 1.0) * 1.6, 1.0)
		position = _home + _far * t
		var back := fposmod(_time * 0.55 / maxf(_far.length(), 1.0) * 1.6, 2.0) > 1.0
		rotation.y = lerp_angle(rotation.y, atan2(-_far.x, -_far.z) + (PI if back else 0.0), clampf(delta * 5.0, 0.0, 1.0))
		position.y += absf(sin(_time * 7.0)) * 0.03
		return
	# Frogs: a song every few seconds, all together when it's quiet.
	var song := fposmod(_time, 4.2)
	var on := 0.0 if silent or song > 1.6 else sin(song / 1.6 * PI)
	_throat.scale = Vector3.ONE * (0.45 + 0.6 * on * (0.75 + 0.25 * sin(_time * 22.0)))
	_words.position = Vector3(0, 0.6 + song * 0.3, 0)
	_words.modulate.a = on
	_words.outline_modulate.a = on
