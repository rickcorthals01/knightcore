class_name QuestProp
extends Interactable
## A thing you use with E for a quest: a plain box that tells its quest when it's used.

signal used


static func make(text: String, size: Vector3, color: Color) -> QuestProp:
	var p := QuestProp.new()
	p.prompt = text
	p.reach = 3.0
	p.add_to_group("no_merge")
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material_override = mat
	p.add_child(mesh)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size.max(Vector3.ONE * 0.5)  # easy to look at
	col.shape = shape
	p.add_child(col)
	return p


func interact(_player: Node) -> void:
	used.emit()
