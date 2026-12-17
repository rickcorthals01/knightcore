class_name ManaBeam
extends MeshInstance3D
## The light over the Mana Well (GDD §36.2): at Night it goes straight up into the sky, so you can find the
## well from far away. Always in the world, also when the well itself isn't loaded (RegionStreamer adds it).

const TALL := 320.0
var _strength := 0.0
var _mat: ShaderMaterial


func _ready() -> void:
	name = "ManaBeam"
	var c := CylinderMesh.new()
	c.bottom_radius = 9.0
	c.top_radius = 16.0
	c.height = TALL
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 24
	mesh = c
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://assets/shaders/mana_beam.gdshader")
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position = ManaWell.get_land().frame * Vector3(ManaWell.WELL.x, 2.0 + TALL * 0.5, ManaWell.WELL.y)
	add_to_group("no_merge")


static func is_on() -> bool:
	return Clock.stage in [Clock.Stage.NIGHT, Clock.Stage.MIDNIGHT]


func _process(delta: float) -> void:
	_strength = move_toward(_strength, 1.0 if is_on() else 0.0, delta * 0.3)
	visible = _strength > 0.0
	_mat.set_shader_parameter("strength", _strength * 0.8)
