class_name Chicken
extends CharacterBody3D
## A chicken (Phase 26): what Transfiguration makes of an apple. It wanders about and clucks.
## Teleport can move it.

const SPEED := 1.2

## Set roam to keep it within that many metres of home (the ones on Back Lane).
var home := Vector3.ZERO
var roam := 0.0
var _turn_timer := 0.0
var _dir := Vector3.FORWARD


func _ready() -> void:
	add_to_group("chickens")
	add_to_group("teleportable")
	var col := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.15
	s.height = 0.4
	col.shape = s
	col.position.y = 0.2
	add_child(col)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.95, 0.95, 0.92)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.85, 0.1, 0.1)
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = Color(0.95, 0.75, 0.15)
	_ball(Vector3(0, 0.22, 0), Vector3(0.18, 0.15, 0.22), white)  # body
	_ball(Vector3(0, 0.4, 0.12), Vector3(0.09, 0.09, 0.09), white)  # head
	_ball(Vector3(0, 0.5, 0.12), Vector3(0.03, 0.04, 0.05), red)  # comb
	_ball(Vector3(0, 0.39, 0.22), Vector3(0.03, 0.025, 0.05), yellow)  # beak


func _ball(pos: Vector3, scale_xyz: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	mi.mesh = m
	mi.scale = scale_xyz
	mi.position = pos
	mi.material_override = mat
	add_child(mi)


func _physics_process(delta: float) -> void:
	_turn_timer -= delta
	if _turn_timer <= 0.0:
		_turn_timer = randf_range(1.0, 3.0)
		_dir = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * (0.0 if randf() < 0.3 else 1.0)
		var back := (home - global_position) * Vector3(1, 0, 1)
		if roam > 0.0 and back.length() > roam:
			_dir = back.normalized()
		if _dir != Vector3.ZERO:
			global_rotation.y = atan2(_dir.x, _dir.z)
	velocity.x = _dir.x * SPEED
	velocity.z = _dir.z * SPEED
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = 0.0
	move_and_slide()
