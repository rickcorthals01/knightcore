class_name Fireball
extends Node3D
## A fireball: flies straight where you aimed and explodes on whatever it hits.
## The one it hits takes full damage; anyone in the blast takes less. Everyone in it gets knocked over.

const SPEED := 22.0
const LIFETIME := 3.0
const BLAST_RADIUS := 2.5
## Blast damage to people near the impact, as a share of the full damage.
const BLAST_SHARE := 0.4
const PUSH := 7.0

var shooter: Node3D
var damage: float = 35.0
var direction: Vector3 = Vector3.FORWARD

var _age: float = 0.0
var _done: bool = false


static func fire_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.5, 0.1)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.45, 0.1)
	m.emission_energy_multiplier = 4.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _ready() -> void:
	var ball := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.18
	s.height = 0.36
	ball.mesh = s
	ball.material_override = fire_material()
	add_child(ball)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 2.0
	light.omni_range = 4.0
	add_child(light)


func _physics_process(delta: float) -> void:
	if _done:
		return
	_age += delta
	var from := global_position
	var to := from + direction * SPEED * delta
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1 | Mannequin.RAGDOLL_LAYER
	if shooter:
		q.exclude = [shooter.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		global_position = hit.position
		var what := Hit.target_of(hit.collider)
		if not what is CharacterBody3D:
			Walls.strike(shooter if is_instance_valid(shooter) else self, (hit.position as Vector3) - direction * 1.0, direction, 2.0, "fire")
		explode(Hit.target_of(hit.collider))
		return
	global_position = to
	if _age >= LIFETIME:
		explode(null)


func explode(direct: Object) -> void:
	_done = true
	if direct and direct.has_method("take_hit"):
		var h := Hit.make(damage, direction * PUSH + Vector3.UP * 2.0, shooter, "fire")
		h.knockdown = true
		direct.call("take_hit", h)
	# The blast.
	var sphere := SphereShape3D.new()
	sphere.radius = BLAST_RADIUS
	var sq := PhysicsShapeQueryParameters3D.new()
	sq.shape = sphere
	sq.transform = Transform3D(Basis(), global_position)
	sq.collision_mask = 1 | Mannequin.RAGDOLL_LAYER
	if shooter:
		sq.exclude = [shooter.get_rid()]
	var burned := {}  # each person takes the blast once, however many of their parts it touches
	for r: Dictionary in get_world_3d().direct_space_state.intersect_shape(sq, 32):
		var c: Object = r.collider
		if c == direct:
			continue
		if c is RigidBody3D:
			var away := ((c as Node3D).global_position - global_position).normalized()
			(c as RigidBody3D).apply_central_impulse((away * PUSH + Vector3.UP * 3.0) * (c as RigidBody3D).mass * 0.5)
			# A ragdoll part: the person who's down takes the blast damage too.
			var owner_npc: Object = Hit.target_of(c)
			if owner_npc != c and owner_npc and owner_npc != direct and not burned.has(owner_npc):
				burned[owner_npc] = true
				owner_npc.call("take_hit", Hit.make(damage * BLAST_SHARE, Vector3.ZERO, shooter, "fire"))
		elif c.has_method("take_hit") and c is Node3D:
			var away2 := (c as Node3D).global_position - global_position
			away2.y = 0.0
			var h2 := Hit.make(damage * BLAST_SHARE, away2.normalized() * PUSH * 0.7 + Vector3.UP * 2.0, shooter, "fire")
			h2.knockdown = true
			c.call("take_hit", h2)
	Bushes.blast(get_parent(), global_position, BLAST_RADIUS)
	_boom()


func _boom() -> void:
	Sfx.play("fireball_blast", global_position)
	for child in get_children():
		child.queue_free()
	var flash := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	flash.mesh = s
	var mat := fire_material()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash.material_override = mat
	add_child(flash)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.2)
	light.light_energy = 6.0
	light.omni_range = 7.0
	add_child(light)
	var t := create_tween()
	t.tween_property(flash, "scale", Vector3.ONE * 5.0, 0.3)
	t.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.3)
	t.parallel().tween_property(light, "light_energy", 0.0, 0.4)
	t.tween_callback(queue_free)
