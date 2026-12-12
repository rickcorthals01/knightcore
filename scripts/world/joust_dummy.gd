class_name JoustDummy
extends StaticBody3D
## A jousting dummy on a tall post (Phase 24): a Knight car's lance knocks it off, and it goes
## back up after a while. Only the lance does it.

signal knocked

const RESET_TIME := 20.0

var down := false
var _target: Node3D
var _col: CollisionShape3D


func _ready() -> void:
	add_to_group("joust_dummies")
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.4, 0.27, 0.15)
	var straw := StandardMaterial3D.new()
	straw.albedo_color = Color(0.8, 0.68, 0.35)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.7, 0.12, 0.1)
	_cyl(self, Vector3(0, 0.45, 0), 0.07, 0.9, wood)  # the post
	# What gets knocked off: a straw knight with a red shield, at lance height.
	_target = Node3D.new()
	_target.name = "Target"
	_target.position = Vector3(0, 0.9, 0)
	add_child(_target)
	_cyl(_target, Vector3(0, 0.35, 0), 0.25, 0.7, straw)
	var head := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.18
	s.height = 0.36
	head.mesh = s
	head.material_override = straw
	head.position = Vector3(0, 0.88, 0)
	_target.add_child(head)
	var shield := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.5, 0.6, 0.06)
	shield.mesh = b
	shield.material_override = red
	shield.position = Vector3(0, 0.35, 0.3)
	_target.add_child(shield)
	_col = CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.4
	shape.height = 1.1
	_col.shape = shape
	_col.position = Vector3(0, 1.45, 0)
	add_child(_col)


func _cyl(parent: Node3D, pos: Vector3, r: float, h: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


## Called by a Knight car's lance: off the post it goes, flying the way the car was going.
func joust(direction: Vector3) -> void:
	if down:
		return
	down = true
	_col.set_deferred("disabled", true)
	knocked.emit()
	var away := global_basis.inverse() * (direction.normalized() * 4.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(_target, "position", _target.position + away + Vector3(0, -0.9, 0), 0.6).set_ease(Tween.EASE_OUT)
	tw.tween_property(_target, "rotation", Vector3(-PI * 0.5, 0, 0.4), 0.6)
	get_tree().create_timer(RESET_TIME, false).timeout.connect(reset)


func reset() -> void:
	down = false
	_target.position = Vector3(0, 0.9, 0)
	_target.rotation = Vector3.ZERO
	_col.set_deferred("disabled", false)
