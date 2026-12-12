class_name RangeTarget
extends StaticBody3D
## A gun-range target in the City's Arms Shop. Shot, it falls back flat, then pops up again.
## Only bullets count (EventBus.range_target_hit); punches just knock it about.

const UP_AGAIN := 2.0
const BOARD := Vector3(0.1, 1.6, 1.0)

var is_down := false
var _pivot: Node3D


func _ready() -> void:
	add_to_group("range_targets")
	_pivot = Node3D.new()
	add_child(_pivot)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.95, 0.95, 0.9)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.85, 0.2, 0.15)
	for part: Array in [[BOARD, Vector3(0, BOARD.y * 0.5, 0), white], [Vector3(0.12, 0.4, 0.4), Vector3(-0.01, BOARD.y * 0.6, 0), red],
			[Vector3(0.04, 0.6, 0.04), Vector3(0, -0.3, 0), red]]:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		m.mesh = box
		m.position = part[1]
		m.material_override = part[2]
		_pivot.add_child(m)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = BOARD
	col.shape = shape
	col.position = Vector3(0, BOARD.y * 0.5, 0)
	add_child(col)


func take_hit(hit: Hit) -> void:
	if is_down or hit.kind != "gun":
		return
	is_down = true
	EventBus.range_target_hit.emit()
	var t := create_tween()
	t.tween_property(_pivot, "rotation:z", -1.45, 0.18).set_ease(Tween.EASE_OUT)
	t.tween_interval(UP_AGAIN)
	t.tween_property(_pivot, "rotation:z", 0.0, 0.3)
	t.tween_callback(func() -> void: is_down = false)
