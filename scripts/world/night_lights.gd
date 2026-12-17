class_name NightLights
extends Node3D
## The moving lights round the City's Nightclub (GDD §38): searchlights that sweep the sky, lamps
## that change colour, and a dance floor whose tiles light up by turns. The beams and lamps are only
## on in the evening and at night; the tiles are dimmer by day.

const BEAT := 0.45  # seconds between two patterns on the floor
const SEEN := 160.0  # past this the floor stands still

var _beams: Array = []  # [pivot, side]
var _lamps: Array[OmniLight3D] = []
var _tiles: Array = []  # one MultiMeshInstance3D
var _colors: Array = []
var _spots: Array[Vector2i] = []
var _time := 0.0
var _beat := 0


## A material that lights up by itself.
static func glow(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.set_meta("merge_shared", true)
	return m


func lamp(at: Vector3, color: Color, reach: float) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = 2.0
	l.omni_range = reach
	l.distance_fade_enabled = true
	l.distance_fade_begin = 70.0
	l.distance_fade_length = 20.0
	add_child(l)
	_lamps.append(l)


## A beam of light into the sky, swinging slowly.
func searchlight(at: Vector3, color: Color, side: float) -> void:
	var pivot := Node3D.new()
	pivot.position = at
	pivot.add_to_group("no_merge")
	add_child(pivot)
	var beam := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.bottom_radius = 0.55
	cone.top_radius = 5.0
	cone.height = 90.0
	cone.radial_segments = 20
	cone.rings = 6
	cone.cap_top = false
	cone.cap_bottom = false
	beam.mesh = cone
	beam.position.y = 45.0
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = _beam_shader()
	m.set_shader_parameter("tint", color)
	beam.material_override = m
	pivot.add_child(beam)
	_beams.append([pivot, side])


static var _shader: Shader

static func _beam_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(1.0);
varying float up;
void vertex() { up = VERTEX.y / 90.0 + 0.5; }
void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	ALBEDO = tint * edge * 0.35 * pow(1.0 - up, 1.6);
}"""
	return _shader


## A floor of 2 m tiles over the rect, its top at y.
func floor_tiles(r: Rect2, y: float, colors: Array) -> void:
	_colors = colors
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3(1.9, 0.03, 1.9)
	mm.mesh = box
	var nx := int(r.size.x / 2.0)
	var nz := int(r.size.y / 2.0)
	mm.instance_count = nx * nz
	for i in nx * nz:
		_spots.append(Vector2i(i % nx, floori(float(i) / nx)))
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(r.position.x + 1.0 + _spots[i].x * 2.0, y, r.position.y + 1.0 + _spots[i].y * 2.0)))
	var mi := MultiMeshInstance3D.new()
	mi.name = "DanceFloor"
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("no_merge")
	add_child(mi)
	_tiles.append(mi)
	_light_up()


func _light_up() -> void:
	if _tiles.is_empty():
		return
	var mm: MultiMesh = (_tiles[0] as MultiMeshInstance3D).multimesh
	var bright := 1.0 if _is_on() else 0.45
	for i in _spots.size():
		var s := _spots[i]
		var k := 0
		match (_beat / 8) % 3:  # three patterns: stripes, rings from the middle, and a chequer
			0: k = s.x + s.y + _beat
			1: k = maxi(absi(s.x - 4), absi(s.y - 3)) - _beat + 800
			2: k = (s.x * 3 + s.y * 5 + _beat * 7) % 11
		var c: Color = Color(0.09, 0.07, 0.14) if k % 4 == 3 else (_colors[k % 4 % _colors.size()] as Color) * bright
		mm.set_instance_color(i, Color(c.r, c.g, c.b))


static func _is_on() -> bool:
	return Clock.is_night() or Clock.stage == Clock.Stage.EVENING


func _process(delta: float) -> void:
	_time += delta
	var on := _is_on()
	for b: Array in _beams:
		var pivot: Node3D = b[0]
		pivot.visible = on
		pivot.rotation = Vector3(0.35 * sin(_time * 0.31 * float(b[1]) + 1.0), 0, 0.3 + 0.24 * sin(_time * 0.23 + float(b[1])))
	for i in _lamps.size():
		_lamps[i].visible = on
		if not _colors.is_empty():
			_lamps[i].light_color = (_colors[(int(_time / 2.0) + i) % _colors.size()] as Color).lerp(_colors[(int(_time / 2.0) + i + 1) % _colors.size()], fposmod(_time / 2.0, 1.0))
	if int(_time / BEAT) != _beat:
		_beat = int(_time / BEAT)
		var cam := get_viewport().get_camera_3d()
		if cam and cam.global_position.distance_to(global_transform * Vector3(41, 0, -169)) < SEEN:
			_light_up()
