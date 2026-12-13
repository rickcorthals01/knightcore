class_name CottageDoor
extends Interactable
## The witch's cottage door (Phase 27): "Knock". The WitchPath decides who answers; once she lets
## you in it swings open (no collision) until the path shuts it again.

signal knocked

var is_open := false
var _mesh: MeshInstance3D
var _col: CollisionShape3D


func _ready() -> void:
	prompt = "Knock"
	collision_layer = 1
	_col = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.6, 2.6, 0.2)
	_col.shape = shape
	_col.position.y = 1.3
	add_child(_col)
	_mesh = MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(1.5, 2.55, 0.12)
	_mesh.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.16, 0.1)
	_mesh.material_override = mat
	_mesh.position.y = 1.3
	add_child(_mesh)


func can_interact(_player: Node) -> bool:
	return not is_open


func interact(_player: Node) -> void:
	knocked.emit()


func set_open(open: bool) -> void:
	is_open = open
	_col.disabled = open
	_mesh.rotation.y = -1.4 if open else 0.0
	_mesh.position.x = -0.7 if open else 0.0
	_mesh.position.z = 0.6 if open else 0.0
