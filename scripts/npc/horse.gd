class_name Horse
extends CharacterBody3D
## A horse. Placeholder box body until a Meshy horse. Calm ones stand about; frenzied ones
## (beat 5's curse) charge at you and kick. They can be hit like anyone else.

signal defeated(horse: Horse)

const MAX_HEALTH := 50.0
const KICK_DAMAGE := 7.0
const KICK_RANGE := 2.2
const RUN_SPEED := 6.0
const COAT := [Color(0.45, 0.3, 0.18), Color(0.25, 0.18, 0.12), Color(0.85, 0.8, 0.7), Color(0.15, 0.13, 0.12)]

@export var frenzied: bool = false

var health: float = MAX_HEALTH
var dead: bool = false
var display_name: String = "Horse"
var _body: Node3D
var _legs: Array[Node3D] = []
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _cooldown: float = 1.0
var _stun: float = 0.0
var _gait: float = 0.0
var _wander_to: Vector3
var _wander_timer: float = 0.0
var _home: Vector3
var _eyes: Array[MeshInstance3D] = []


func _ready() -> void:
	add_to_group("horses")
	_home = global_position
	_wander_to = global_position
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.8, 1.3, 2.0)
	col.shape = shape
	col.position.y = 0.95
	add_child(col)
	_body = Node3D.new()
	add_child(_body)
	var coat: Color = COAT[randi() % COAT.size()]
	var dark := coat.darkened(0.5)
	_part(Vector3(0.7, 0.7, 1.6), Vector3(0, 1.25, 0), coat)  # body
	var neck := _part(Vector3(0.35, 0.8, 0.4), Vector3(0, 1.75, -0.75), coat)
	neck.rotation.x = deg_to_rad(-30)
	_part(Vector3(0.32, 0.32, 0.7), Vector3(0, 2.1, -1.1), coat)  # head (faces -Z, like people)
	_part(Vector3(0.08, 0.5, 0.25), Vector3(0, 1.85, -0.7), dark)  # mane
	_part(Vector3(0.12, 0.6, 0.12), Vector3(0, 1.2, 0.85), dark).rotation.x = deg_to_rad(25)  # tail
	for side: float in [-0.13, 0.13]:
		var eye := _part(Vector3(0.06, 0.06, 0.06), Vector3(side * 1.3, 2.2, -1.25), Color(0.05, 0.05, 0.05))
		_eyes.append(eye)
	for spot: Vector2 in [Vector2(-0.25, -0.6), Vector2(0.25, -0.6), Vector2(-0.25, 0.6), Vector2(0.25, 0.6)]:
		var hip := Node3D.new()
		hip.position = Vector3(spot.x, 0.95, spot.y)
		_body.add_child(hip)
		var leg := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.16, 0.95, 0.16)
		leg.mesh = b
		leg.position.y = -0.47
		leg.material_override = _mat(dark)
		hip.add_child(leg)
		_legs.append(hip)
	set_frenzied(frenzied)


func set_frenzied(on: bool) -> void:
	frenzied = on
	if on:
		add_to_group("fighters")
	else:
		remove_from_group("fighters")
	for e in _eyes:
		var m := _mat(Color(1, 0.1, 0.05) if on else Color(0.05, 0.05, 0.05))
		if on:
			m.emission_enabled = true
			m.emission = Color(1, 0.1, 0.05)
		e.material_override = m


func is_down() -> bool:
	return dead


func take_hit(hit: Hit) -> void:
	if dead:
		return
	health -= hit.damage
	velocity += hit.push * 0.5
	_stun = 0.3
	if health <= 0.0:
		die(hit.push)


## Falls over dead.
func die(push: Vector3 = Vector3.ZERO) -> void:
	if dead:
		return
	dead = true
	health = 0.0
	remove_from_group("fighters")
	for c in get_children():
		if c is CollisionShape3D:
			c.set_deferred("disabled", true)
	defeated.emit(self)
	var side := 1.0 if push.dot(global_basis.x) >= 0.0 else -1.0
	var tween := create_tween()
	tween.tween_property(_body, "rotation:z", -side * PI * 0.5, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_body, "position:y", -0.6, 0.5)


func _physics_process(delta: float) -> void:
	if dead:
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	_stun -= delta
	_cooldown -= delta
	var wanted := Vector3.ZERO
	if frenzied:
		var target := _nearest_target()
		if target:
			var to := target.global_position - global_position
			to.y = 0.0
			_face(to, delta)
			if to.length() > KICK_RANGE * 0.8:
				wanted = to.normalized() * RUN_SPEED
			elif _cooldown <= 0.0 and _stun <= 0.0:
				_cooldown = randf_range(1.2, 2.0)
				var hit := Hit.make(KICK_DAMAGE, to.normalized() * 4.0 + Vector3.UP, self, "enemy")
				target.call("take_hit", hit)
	else:
		_wander_timer -= delta
		if _wander_timer <= 0.0:
			_wander_timer = randf_range(3.0, 7.0)
			_wander_to = _home + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
		var to := _wander_to - global_position
		to.y = 0.0
		if to.length() > 0.5:
			wanted = to.normalized() * 1.2
			_face(to, delta)
	if _stun > 0.0:
		wanted = Vector3.ZERO
	var flat := Vector3(velocity.x, 0, velocity.z).lerp(wanted, clampf(delta * 5.0, 0.0, 1.0))
	velocity.x = flat.x
	velocity.z = flat.z
	move_and_slide()
	# Legs swing with speed.
	_gait += delta * flat.length() * 2.5
	for i in _legs.size():
		var phase := _gait + (PI if i in [1, 2] else 0.0)
		_legs[i].rotation.x = sin(phase) * clampf(flat.length() / RUN_SPEED, 0.0, 1.0) * 0.7


func _face(to: Vector3, delta: float) -> void:
	if to.length() < 0.01:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), clampf(delta * 6.0, 0.0, 1.0))


## The closest living person nearby (frenzied horses go for anyone: you, the witch, the breeder).
func _nearest_target() -> Node3D:
	var best: Node3D = null
	var best_d := 30.0
	var candidates: Array = get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("npcs")
	for c: Node3D in candidates:
		if c.is_in_group("player"):
			if c.get("is_dead") or c.get("car") != null:
				continue
		elif (c as NPC).is_down() or (c as NPC).team != "allies":
			continue  # Only you and your allies; townsfolk would just be knocked about.
		var d := global_position.distance_to(c.global_position)
		if d < best_d:
			best_d = d
			best = c
	return best


func _part(size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = at
	m.material_override = _mat(color)
	_body.add_child(m)
	return m


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	return m
