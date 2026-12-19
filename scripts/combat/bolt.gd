class_name Bolt
extends Node3D
## Something thrown at you that you can see coming: a gulp of water, a green spell (GDD §40.7). It flies
## straight at where you were, so walk sideways.

var hit: Hit
var target: Node3D
var shooter: Node3D
var speed: float = 9.0
var color := Color(0.45, 0.85, 1.0)
var size: float = 0.22
var water := false

var _dir := Vector3.FORWARD
var _age: float = 0.0


static func throw_at(n: NPC, who: Node3D, hit_: Hit, color_: Color, size_: float, speed_: float, water_: bool) -> Bolt:
	var b := Bolt.new()
	b.hit = hit_
	b.target = who
	b.shooter = n
	b.color = color_
	b.size = size_
	b.speed = speed_
	b.water = water_
	n.get_parent().add_child(b)
	b.global_position = n.global_position + Vector3.UP * 1.2 - n.global_basis.z * 0.5
	b._dir = (who.global_position + Vector3.UP * 1.1 - b.global_position).normalized()
	return b


func _ready() -> void:
	name = "Bolt"
	add_to_group("bolts")
	for i in 3:  # a ball and its tail
		var m := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = size * (1.0 - i * 0.28)
		ball.height = ball.radius * 2.0
		ball.radial_segments = 8
		ball.rings = 5
		m.mesh = ball
		m.material_override = OrcKit.glow(color, 0.5 if water else 1.5)
		m.name = "Ball%d" % i
		add_child(m)


func _physics_process(delta: float) -> void:
	_age += delta
	var from := global_position
	var to := from + _dir * speed * delta
	for i in get_child_count():
		(get_child(i) as Node3D).position = -_dir * size * 1.2 * i
	if is_instance_valid(target):
		var body := target.global_position + Vector3.UP * 0.9
		var off := to - body
		if Vector2(off.x, off.z).length() < 0.45 + size * 0.5 and absf(off.y) < 1.1:
			if not is_instance_valid(hit.source):
				hit.source = null  # whoever threw it is gone already
			target.call("take_hit", hit)
			_burst()
			return
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1
	var skip: Array[RID] = []
	for who: Variant in [shooter, target]:
		if is_instance_valid(who) and who is CollisionObject3D:
			skip.append((who as CollisionObject3D).get_rid())
	q.exclude = skip
	if get_world_3d().direct_space_state.intersect_ray(q) or _age > 3.0:
		_burst()
		return
	global_position = to


func _burst() -> void:
	Fights.sparks(get_parent(), global_position, color)
	queue_free()
