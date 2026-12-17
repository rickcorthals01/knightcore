class_name Crow
extends Node3D
## A crow that sits about, and flies up when you come close. It's back once you've gone.

const SCARED := 8.0
const BACK := 26.0
const FLIES := 9.0  # seconds until it's out of sight

static var _body: Mesh
static var _wing: Mesh
static var _black: StandardMaterial3D

var _home: Vector3
var _wings: Array[MeshInstance3D] = []
var _flying := 0.0
var _way := Vector3.UP
var _timer := 0.0


static func make(at: Vector3, yaw: float) -> Crow:
	var c := Crow.new()
	c.name = "Crow"
	c.position = at
	c.rotation.y = yaw
	c._home = at
	return c


func _ready() -> void:
	if _body == null:
		_black = StandardMaterial3D.new()
		_black.albedo_color = Color(0.035, 0.037, 0.045)
		_black.roughness = 0.6
		_black.cull_mode = BaseMaterial3D.CULL_DISABLED
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		WorldLook._limb(st, [Vector3(0, 0.14, 0.34), Vector3(0, 0.17, 0.12), Vector3(0, 0.2, -0.04), Vector3(0, 0.3, -0.16), Vector3(0, 0.33, -0.23), Vector3(0, 0.31, -0.36)], [0.035, 0.085, 0.105, 0.065, 0.05, 0.0], 7, false)
		for s: float in [-1.0, 1.0]:
			WorldLook._limb(st, [Vector3(s * 0.04, 0.12, 0), Vector3(s * 0.04, 0.0, -0.02)], [0.012, 0.01], 3, false)
		st.index()
		st.generate_normals()
		_body = st.commit()
		var w := SurfaceTool.new()
		w.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v: Vector3 in [Vector3(0, 0, -0.1), Vector3(0.28, 0, -0.14), Vector3(0.24, 0, 0.14), Vector3(0, 0, -0.1), Vector3(0.24, 0, 0.14), Vector3(0, 0, 0.2), Vector3(0.28, 0, -0.14), Vector3(0.52, 0, 0.04), Vector3(0.24, 0, 0.14)]:
			w.set_normal(Vector3.UP)
			w.add_vertex(v)
		_wing = w.commit()
	WorldLook.mesh(self, _body, Vector3.ZERO, _black).visibility_range_end = 90.0
	for s: float in [-1.0, 1.0]:
		var wing := WorldLook.mesh(self, _wing, Vector3(s * 0.05, 0.25, 0), _black)
		wing.scale.x = s
		wing.visible = false
		wing.visibility_range_end = 90.0
		_wings.append(wing)


func _process(delta: float) -> void:
	if _flying > 0.0 and _flying < FLIES:
		_flying += delta
		position += _way * delta * minf(_flying * 5.0, 7.0)
		for i in 2:
			_wings[i].rotation.z = sin(_flying * 17.0) * 0.9 * (1.0 if i == 1 else -1.0)
		visible = _flying < FLIES
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.3 + randf() * 0.2
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var away := _home.distance_to(cam.global_position)
	if _flying <= 0.0 and away < SCARED:
		_flying = 0.01
		var off := _home - cam.global_position
		off.y = 0.0
		off = off.normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7))
		_way = (off + Vector3(0, 0.75, 0)).normalized()
		rotation.y = atan2(-off.x, -off.z)
		_spread(true)
	elif _flying >= FLIES and away > BACK:
		_flying = 0.0
		position = _home
		visible = true
		_spread(false)
	elif _flying <= 0.0 and randf() < 0.06:
		rotation.y += randf_range(-0.8, 0.8)


func _spread(on: bool) -> void:
	for w in _wings:
		w.visible = on
