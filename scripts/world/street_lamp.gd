class_name StreetLamp
extends Node3D
## A street lamp that switches on in the Evening and stays on until Sunrise.

const ON_STAGES := [0, 4, 5, 6]  # Sunrise, Evening, Night, Midnight

var _light: OmniLight3D
var _bulb: StandardMaterial3D
var _timer: float = 0.0


func _ready() -> void:
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.07
	pm.bottom_radius = 0.1
	pm.height = 4.2
	pole.mesh = pm
	pole.position.y = 2.1
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.18, 0.18, 0.22)
	pole.material_override = pole_mat
	add_child(pole)
	var bulb := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.25
	bm.height = 0.5
	bulb.mesh = bm
	bulb.position.y = 4.3
	_bulb = StandardMaterial3D.new()
	_bulb.albedo_color = Color(1.0, 0.85, 0.6)
	_bulb.emission = Color(1.0, 0.75, 0.45)
	bulb.material_override = _bulb
	add_child(bulb)
	_light = OmniLight3D.new()
	_light.position.y = 4.0
	_light.omni_range = 11.0
	_light.light_energy = 1.6
	_light.light_color = Color(1.0, 0.78, 0.5)
	add_child(_light)
	# The pole blocks you like a thin post.
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.12
	shape.height = 4.2
	col.shape = shape
	col.position.y = 2.1
	body.add_child(col)
	add_child(body)
	refresh()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = 1.0
		refresh()


func is_on() -> bool:
	return int(Clock.stage) in ON_STAGES


func refresh() -> void:
	var on := is_on()
	_light.visible = on
	_bulb.emission_enabled = on
	_bulb.emission_energy_multiplier = 4.0 if on else 0.0
