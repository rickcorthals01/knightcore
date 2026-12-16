class_name PixelLook
extends Node
## Two styles, one rule (GDD §30): the world is smooth; people, animals, cars, your own arms and
## everything you can use are pixelated. Lives in GameSettings; puts the pixel layer on those meshes as
## they appear. The "Retro look" option turns it off.

const SHADER := preload("res://assets/shaders/pixel_over.gdshader")

static var _normal: ShaderMaterial
static var _arms: ShaderMaterial
static var on := true


func _ready() -> void:
	get_tree().node_added.connect(_on_added)


static func layer(arms: bool = false) -> ShaderMaterial:
	if _normal == null:
		_normal = ShaderMaterial.new()
		_normal.shader = SHADER
		_normal.render_priority = -100  # under smoke, glow and text
		_arms = _normal.duplicate()
		_arms.set_shader_parameter("arms_only", true)
	return _arms if arms else _normal


func _on_added(n: Node) -> void:
	if n is MeshInstance3D:
		_dress.call_deferred(n)


func _dress(mesh: Variant) -> void:
	if not is_instance_valid(mesh) or not (mesh as Node).is_inside_tree():
		return
	var m: MeshInstance3D = mesh
	if not is_pixelated(m):
		return
	m.add_to_group("pixelated")
	_apply(m)


static func _apply(m: MeshInstance3D) -> void:
	if not on:
		m.material_overlay = null
		return
	var mat := m.material_override as ShaderMaterial
	if mat == null and m.mesh and m.mesh.get_surface_count() > 0:
		mat = m.get_active_material(0) as ShaderMaterial
	m.material_overlay = layer(mat != null and mat.get_shader_parameter("arms_only") == true)


## Someone, something that drives or moves, or something you can use?
static func is_pixelated(n: Node) -> bool:
	var p := n
	while p != null:
		if p is CharacterBody3D or p is VehicleBody3D or p is RigidBody3D or p is AnimatableBody3D or p is TrainingDummy:
			return true
		if p is Interactable:
			return not p is MapBoard
		p = p.get_parent()
	return false


func switch(value: bool) -> void:
	on = value
	for m: MeshInstance3D in get_tree().get_nodes_in_group("pixelated"):
		_apply(m)
