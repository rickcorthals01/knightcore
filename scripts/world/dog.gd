class_name Dog
extends Interactable
## A hunting dog: wags its tail, looks at you when you come near, and you can pet it.

var _tail: Node3D
var _head: Node3D
var _time := 0.0
var _happy := 0.0


static func make(coat: Color, patch: Color) -> Dog:
	var d := Dog.new()
	d.name = "Dog"
	d.prompt = "Pet"
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.4, 0.75, 1.1)
	col.shape = shape
	col.position.y = 0.4
	d.add_child(col)
	var mats := {"coat": WorldLook.material("mud", 0.9, coat, true), "patch": WorldLook.material("mud", 0.9, patch, true)}
	var k := OrcKit.new(d, "Body")
	k.ball(Vector3(0, 0.52, 0.05), Vector3(0.19, 0.2, 0.45), "coat", 9, 6)
	k.ball(Vector3(0, 0.6, 0.18), Vector3(0.17, 0.15, 0.22), "patch", 8, 5)
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.24, 0.34]:
			k.log_(Vector3(s * 0.12, 0.45, z), Vector3(s * 0.13, 0.0, z - 0.02), 0.06, "coat", 0.045)
	k.log_(Vector3(0, 0.6, -0.28), Vector3(0, 0.78, -0.46), 0.12, "coat", 0.11)
	k.done(mats)
	d._head = Node3D.new()
	d._head.position = Vector3(0, 0.84, -0.5)
	d.add_child(d._head)
	var h := OrcKit.new(d._head, "Head")
	h.ball(Vector3.ZERO, Vector3(0.14, 0.14, 0.17), "coat", 8, 6)
	h.box(Vector3(0, -0.04, -0.2), Vector3(0.12, 0.1, 0.2), "patch")
	h.ball(Vector3(0, 0.0, -0.31), Vector3(0.04, 0.035, 0.03), "black", 6, 4)
	h.box(Vector3(0.02, -0.11, -0.22), Vector3(0.06, 0.02, 0.14), "pink")
	for s: float in [-1.0, 1.0]:
		h.box(Vector3(s * 0.14, -0.02, 0.02), Vector3(0.04, 0.2, 0.12), "patch", Vector3(0, 0, s * 0.25))
		h.ball(Vector3(s * 0.07, 0.04, -0.14), Vector3.ONE * 0.022, "black", 5, 4)
	h.done(mats)
	d._tail = Node3D.new()
	d._tail.position = Vector3(0, 0.6, 0.46)
	d.add_child(d._tail)
	var t := OrcKit.new(d._tail, "Tail")
	t.bent([Vector3.ZERO, Vector3(0, 0.16, 0.12), Vector3(0, 0.34, 0.14)], [0.045, 0.035, 0.012], "coat", 6)
	t.done(mats)
	return d


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(global_position) > 45.0:
		return
	_time += delta
	_happy = maxf(_happy - delta, 0.0)
	var near := cam.global_position.distance_to(global_position) < 6.0
	_tail.rotation.z = sin(_time * (17.0 if _happy > 0.0 or near else 5.0)) * (0.75 if near else 0.3)
	var to := to_local(cam.global_position) - _head.position
	var yaw := clampf(atan2(-to.x, -to.z), -1.0, 1.0) if near else sin(_time * 0.5) * 0.4
	_head.rotation.y = lerp_angle(_head.rotation.y, yaw, clampf(delta * 5.0, 0.0, 1.0))
	_head.position.y = 0.84 + (absf(sin(_time * 9.0)) * 0.05 if _happy > 0.0 else 0.0)


func interact(player: Node) -> void:
	_happy = 2.5
	player.get_node("HUD").notify("Good dog")
