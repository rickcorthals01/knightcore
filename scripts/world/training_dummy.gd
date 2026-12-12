class_name TrainingDummy
extends StaticBody3D
## A training dummy: takes hits (and vomit), shows its health bar on the HUD while you hit it,
## pops up what each hit did, and resets after a few seconds at 0.

## Fired on every hit, with what hit it (Hit.kind: "fire" for a Fireball, "gun", ...).
signal hit_by(kind: String)

@export var display_name: String = "Training Dummy"
@export var max_health: float = 100.0

var health: float = 100.0
var _reset_timer: float = 0.0
var _hud_timer: float = 0.0


func _ready() -> void:
	health = max_health
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.3
	shape.height = 1.8
	col.shape = shape
	col.position.y = 0.9
	add_child(col)
	var straw := StandardMaterial3D.new()
	straw.albedo_color = Color(0.8, 0.68, 0.35)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.4, 0.27, 0.15)
	_part(CylinderMesh.new(), Vector3(0, 0.6, 0), Vector3(0.08, 1.2, 0.08), wood)  # post
	_part(CylinderMesh.new(), Vector3(0, 1.15, 0), Vector3(0.28, 0.7, 0.28), straw)  # body
	_part(SphereMesh.new(), Vector3(0, 1.65, 0), Vector3(0.2, 0.2, 0.2), straw)  # head
	_part(CylinderMesh.new(), Vector3(0, 1.3, 0), Vector3(0.05, 0.9, 0.05), wood, Vector3(0, 0, 90))  # arms


func _part(mesh: PrimitiveMesh, pos: Vector3, size: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	if mesh is CylinderMesh:
		(mesh as CylinderMesh).top_radius = size.x
		(mesh as CylinderMesh).bottom_radius = size.x
		(mesh as CylinderMesh).height = size.y
	elif mesh is SphereMesh:
		(mesh as SphereMesh).radius = size.x
		(mesh as SphereMesh).height = size.x * 2.0
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot
	mi.material_override = mat
	add_child(mi)


func _process(delta: float) -> void:
	if _hud_timer > 0.0:
		_hud_timer -= delta
		if _hud_timer <= 0.0:
			_hud().hide_enemy()
	if _reset_timer > 0.0:
		_reset_timer -= delta
		if _reset_timer <= 0.0:
			health = max_health


func take_damage(amount: float) -> void:
	health = maxf(0.0, health - amount)
	if health <= 0.0 and _reset_timer <= 0.0:
		_reset_timer = 3.0
	_hud().show_enemy(display_name, health, max_health)
	_hud_timer = 4.0


func take_vomit(effect: Dictionary) -> void:
	take_damage(float(effect.damage))
	var text := "-%d" % roundi(effect.damage)
	if float(effect.mana) > 0.0:
		text += "  -%d Mana" % roundi(effect.mana)
	if float(effect.energy) > 0.0:
		text += "  -%d Energy" % roundi(effect.energy)
	_popup(text, Color(0.6, 0.85, 0.2))


func _popup(text: String, color: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.modulate = color
	l.outline_size = 8
	l.font_size = 48
	l.pixel_size = 0.004
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(0, 2.1, 0)
	add_child(l)
	var t := create_tween()
	t.tween_property(l, "position:y", 2.7, 1.5)
	t.parallel().tween_property(l, "modulate:a", 0.0, 1.5)
	t.tween_callback(l.queue_free)


func _hud() -> Node:
	return get_tree().get_first_node_in_group("player").get_node("HUD")


func take_hit(hit: Hit) -> void:
	hit_by.emit(hit.kind)
	take_damage(hit.damage)
	_popup("-%d" % roundi(hit.damage), Color(1.0, 0.85, 0.5))
