class_name StreetLamp
extends Node3D
## A street lamp that switches on in the Evening and stays on until Sunrise.

const ON_STAGES := [0, 4, 5, 6]  # Sunrise, Evening, Night, Midnight

## POLE: the plain City lamp. LANTERN: a wooden post with a hanging lantern (Smalltowne).
## WALL: just the lantern, for by a door. TORCH: an iron post with a glass cup (the City).
enum Style { POLE, LANTERN, WALL, TORCH }
var style := Style.POLE

var _light: OmniLight3D
var _bulb: StandardMaterial3D
var _timer: float = 0.0


func _ready() -> void:
	if style == Style.TORCH:
		_torch()
		refresh()
		return
	if style != Style.POLE:
		_lantern()
		refresh()
		return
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


static var _torch_post: Mesh
static var _torch_cup: Mesh


func _torch() -> void:
	if _torch_post == null:
		var kit := {}
		CityLook.lathe(kit, "rock", Vector3.ZERO, [[0.24, -0.1], [0.22, 0.25], [0.1, 0.4], [0.07, 2.0], [0.065, 2.95], [0.13, 3.05], [0.17, 3.12]], 8, Color.WHITE)
		_torch_post = (kit["rock"] as SurfaceTool).commit()
		kit = {}
		CityLook.lathe(kit, "rock", Vector3.ZERO, [[0.12, 3.1], [0.2, 3.3], [0.27, 3.62], [0.21, 3.66], [0.0, 3.72]], 8, Color.WHITE)
		_torch_cup = (kit["rock"] as SurfaceTool).commit()
	var post := WorldLook.mesh(self, _torch_post, Vector3.ZERO, WorldLook.material("rock", 1.0, Color(0.3, 0.28, 0.32)))
	post.visibility_range_end = 220.0
	_bulb = StandardMaterial3D.new()
	_bulb.albedo_color = Color(1.0, 0.72, 0.36)
	_bulb.emission = Color(1.0, 0.6, 0.22)
	WorldLook.mesh(self, _torch_cup, Vector3.ZERO, _bulb).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = OmniLight3D.new()
	_light.position.y = 3.6
	_light.omni_range = 14.0
	_light.light_energy = 2.8
	_light.light_color = Color(1.0, 0.64, 0.32)
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 90.0
	_light.distance_fade_length = 30.0
	add_child(_light)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.14
	shape.height = 3.6
	col.shape = shape
	col.position.y = 1.8
	body.add_child(col)
	add_child(body)


func _lantern() -> void:
	var wood := WorldLook.material("planks", 1.0, Color(0.45, 0.3, 0.2))
	var iron := WorldLook.material("rock", 1.0, Color(0.2, 0.18, 0.2))
	var at := Vector3.ZERO
	if style == Style.LANTERN:
		at = Vector3(0.55, 2.75, 0)
		WorldLook.mesh(self, WorldLook.slab(Vector3(0.15, 3.5, 0.15)), Vector3(0, 1.75, 0), wood, Vector3(0, 0, 0.03))
		WorldLook.mesh(self, WorldLook.slab(Vector3(0.95, 0.13, 0.13)), Vector3(0.28, 3.3, 0), wood, Vector3(0, 0, 0.08))
		WorldLook.mesh(self, WorldLook.slab(Vector3(0.6, 0.1, 0.1)), Vector3(0.2, 3.0, 0), wood, Vector3(0, 0, 0.8))
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.14
		shape.height = 3.6
		col.shape = shape
		col.position.y = 1.8
		body.add_child(col)
		add_child(body)
	else:
		WorldLook.mesh(self, WorldLook.slab(Vector3(0.07, 0.07, 0.4)), at + Vector3(0, 0.36, -0.1), iron)
	WorldLook.mesh(self, WorldLook.slab(Vector3(0.04, 0.22, 0.04)), at + Vector3(0, 0.36, 0), iron)
	WorldLook.mesh(self, WorldLook.slab(Vector3(0.36, 0.07, 0.36)), at + Vector3(0, 0.24, 0), iron)
	WorldLook.mesh(self, WorldLook.slab(Vector3(0.32, 0.05, 0.32)), at + Vector3(0, -0.22, 0), iron)
	for x: float in [-0.13, 0.13]:
		for z: float in [-0.13, 0.13]:
			WorldLook.mesh(self, WorldLook.slab(Vector3(0.03, 0.44, 0.03)), at + Vector3(x, 0, z), iron)
	_bulb = StandardMaterial3D.new()
	_bulb.albedo_color = Color(1.0, 0.82, 0.5)
	_bulb.emission = Color(1.0, 0.7, 0.32)
	WorldLook.mesh(self, WorldLook.slab(Vector3(0.22, 0.4, 0.22)), at, _bulb).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = OmniLight3D.new()
	_light.position = at
	_light.omni_range = 13.0 if style == Style.LANTERN else 7.0
	_light.light_energy = 2.6 if style == Style.LANTERN else 1.6
	_light.light_color = Color(1.0, 0.7, 0.38)
	add_child(_light)
