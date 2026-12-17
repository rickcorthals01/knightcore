class_name DayNight
extends Node
## Lights a level for the current time stage: sun (or moon) angle and colour, sky colours,
## ambient light and fog. Each stage has a look below; between stages the looks blend smoothly,
## so there's never a sudden jump. Add this node to any outdoor level and point it at its light
## and WorldEnvironment.

@export var sun: DirectionalLight3D
@export var world_environment: WorldEnvironment

## One look per stage, centred in the middle of that stage.
## elevation/azimuth: where the light comes from, in degrees (azimuth 90 = east, 270 = west).
## At Night and Midnight the light is the moon.
const LOOKS: Array[Dictionary] = [
	{  # Sunrise
		"elevation": 8.0, "azimuth": 95.0, "light": Color(1.0, 0.62, 0.42), "energy": 0.75,
		"sky_top": Color(0.33, 0.43, 0.68), "horizon": Color(0.98, 0.66, 0.46), "ground": Color(0.3, 0.25, 0.25),
		"ambient": 0.8, "fog": 0.0035,
	},
	{  # Morning
		"elevation": 32.0, "azimuth": 120.0, "light": Color(1.0, 0.93, 0.82), "energy": 1.0,
		"sky_top": Color(0.3, 0.5, 0.82), "horizon": Color(0.74, 0.82, 0.9), "ground": Color(0.3, 0.3, 0.3),
		"ambient": 1.0, "fog": 0.003,
	},
	{  # Midday
		"elevation": 65.0, "azimuth": 180.0, "light": Color(1.0, 0.98, 0.94), "energy": 1.15,
		"sky_top": Color(0.24, 0.48, 0.86), "horizon": Color(0.68, 0.79, 0.92), "ground": Color(0.32, 0.32, 0.32),
		"ambient": 1.0, "fog": 0.002,
	},
	{  # Afternoon
		"elevation": 38.0, "azimuth": 235.0, "light": Color(1.0, 0.9, 0.76), "energy": 1.05,
		"sky_top": Color(0.28, 0.46, 0.8), "horizon": Color(0.86, 0.8, 0.72), "ground": Color(0.3, 0.29, 0.28),
		"ambient": 1.0, "fog": 0.003,
	},
	{  # Evening
		"elevation": 7.0, "azimuth": 268.0, "light": Color(1.0, 0.5, 0.3), "energy": 0.7,
		"sky_top": Color(0.24, 0.26, 0.52), "horizon": Color(0.96, 0.5, 0.34), "ground": Color(0.25, 0.2, 0.22),
		"ambient": 0.8, "fog": 0.0035,
	},
	{  # Night (moonlight): deep purple and blue, with fog
		"elevation": 35.0, "azimuth": 140.0, "light": Color(0.62, 0.58, 1.0), "energy": 0.3,
		"sky_top": Color(0.05, 0.03, 0.13), "horizon": Color(0.2, 0.11, 0.3), "ground": Color(0.05, 0.04, 0.08),
		"ambient": 1.6, "fog": 0.012,
	},
	{  # Midnight (moonlight)
		"elevation": 50.0, "azimuth": 180.0, "light": Color(0.52, 0.52, 1.0), "energy": 0.24,
		"sky_top": Color(0.025, 0.015, 0.07), "horizon": Color(0.13, 0.07, 0.22), "ground": Color(0.03, 0.02, 0.05),
		"ambient": 1.6, "fog": 0.014,
	},
]


## How deep you are in the Creepy Path (0 to 1): thick blue fog, the moon straight ahead. CreepyScenery sets it.
static var gloom := 0.0
## How much of a night it is now (0 to 1).
static var night := 0.0
## How close to safe old Smalltowne you are (0 to 1): nights are clearer, warmer and full of stars. TownLook sets it.
static var safe := 0.0
## How deep you are in the Black Forest (0 to 1): hazy green days. ForestLook sets it.
static var forest := 0.0
## How far into the City you are (0 to 1): clear purple-blue nights with the castle against the sky. CityLook sets it.
static var city := 0.0
## How far into the Orc Camps you are (0 to 1): a grey sky and thick fog, day and night. OrcLook sets it.
static var ash := 0.0
## How far into the Mud Swamps you are, and how purple it is there (0 to 1). SwampLook sets them.
static var swamp := 0.0
static var swamp_purple := 0.0
static var _mist := 0.0
## Fog in the swamps at each stage: thickest in the morning, gone at midday.
const SWAMP_MIST := [0.02, 0.028, 0.0042, 0.006, 0.01, 0.0085, 0.0085]
const SWAMP_DAY := Color(0.5, 0.64, 0.6)
const SWAMP_NIGHT := Color(0.06, 0.1, 0.17)
const HOLLOW_DAY := Color(0.36, 0.33, 0.5)
const HOLLOW_NIGHT := Color(0.11, 0.07, 0.2)
const ASH_FOG := Color(0.42, 0.43, 0.42)
const ASH_NIGHT := Color(0.085, 0.09, 0.115)
const CITY_NIGHT := Color(0.3, 0.2, 0.58)
const FOREST_FOG := Color(0.17, 0.3, 0.27)
const SAFE_NIGHT := Color(0.1, 0.19, 0.29)
static var gloom_moon := Vector3.FORWARD
const GLOOM_FOG := Color(0.2, 0.17, 0.46)

const CLOUDS: Texture2D = preload("res://assets/textures/world/clouds.png")
const MOON: Texture2D = preload("res://assets/textures/world/moon.png")
const STARS: Texture2D = preload("res://assets/textures/world/stars.png")
var _moon: MeshInstance3D
var _stars: MeshInstance3D


func _ready() -> void:
	_make_moon()
	if world_environment and world_environment.environment:
		var env := world_environment.environment
		# Phase 13 look: soft glow on lamps, signs and the sun; soft shadows in corners; a bit more colour.
		env.glow_enabled = true
		env.glow_intensity = 0.55
		env.glow_strength = 0.9
		env.glow_bloom = 0.04
		env.glow_hdr_threshold = 0.9
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
		env.ssao_enabled = true
		env.ssao_radius = 1.2
		env.ssao_intensity = 1.6
		env.ssao_light_affect = 0.15
		env.adjustment_enabled = true
		env.ambient_light_energy *= lerpf(1.0, 1.35, ash)
		env.adjustment_saturation = 1.12
		env.adjustment_contrast = 1.06


func _process(_delta: float) -> void:
	apply(Clock.day_position())


## How thick the swamps' mist is now (0 to 1).
static func mist() -> float:
	return smoothstep(0.004, 0.028, _mist)


## Applies the look for a point in the day (0.0 = start of Sunrise, 7.0 = end of Midnight).
func apply(position: float) -> void:
	# Each look sits at the middle of its stage, so blend between the two nearest.
	var f := position - 0.5
	var i := posmod(floori(f), Clock.STAGE_COUNT)
	var t := f - floorf(f)
	var a: Dictionary = LOOKS[i]
	var b: Dictionary = LOOKS[(i + 1) % Clock.STAGE_COUNT]

	# How much of a night it is (the light is the moon then).
	night = (1.0 - t if i >= Clock.Stage.NIGHT else 0.0) + (t if posmod(i + 1, Clock.STAGE_COUNT) >= Clock.Stage.NIGHT else 0.0)
	var dark := gloom * lerpf(0.35, 1.0, night)
	if sun:
		var elevation := deg_to_rad(lerpf(a.elevation, b.elevation, t))
		var azimuth := lerp_angle(deg_to_rad(a.azimuth), deg_to_rad(b.azimuth), t)
		var to_sun := Vector3(cos(elevation) * sin(azimuth), sin(elevation), cos(elevation) * cos(azimuth))
		if gloom > 0.0 and night > 0.0:
			var ahead := (gloom_moon.normalized() + Vector3(0, 0.5, 0)).normalized()
			to_sun = to_sun.slerp(ahead, smoothstep(0.0, 1.0, gloom * night))
		_place_moon(to_sun)
		sun.global_basis = Basis.looking_at(-to_sun, Vector3.UP)
		sun.light_color = (a.light as Color).lerp(b.light, t)
		sun.light_energy = lerpf(a.energy, b.energy, t) * lerpf(1.0, lerpf(0.6, 3.4, night), gloom) * lerpf(1.0, lerpf(0.85, 1.5, night), forest) * lerpf(1.0, 2.4, city * night) * lerpf(1.0, lerpf(0.55, 1.1, night), ash)
		sun.light_color = sun.light_color.lerp(Color(0.8, 0.82, 0.84), ash * 0.75 * (1.0 - night))

	if world_environment and world_environment.environment:
		var env := world_environment.environment
		var horizon := (a.horizon as Color).lerp(b.horizon, t).lerp(GLOOM_FOG, dark * 0.85).lerp(SAFE_NIGHT, safe * night * 0.8)
		var haze := forest * (1.0 - night)
		horizon = horizon.lerp(FOREST_FOG, haze * 0.8).lerp(GLOOM_FOG, forest * night * 0.7)
		var dusk := (1.0 - t if i == Clock.Stage.EVENING else 0.0) + (t if i + 1 == Clock.Stage.EVENING else 0.0)
		horizon = horizon.lerp(CITY_NIGHT, city * (night * 0.85 + dusk * 0.5))
		var grey := ASH_FOG.lerp(ASH_NIGHT, night) * lerpf(1.0, 0.8, dusk)
		horizon = horizon.lerp(grey, ash)
		_mist = lerpf(SWAMP_MIST[i], SWAMP_MIST[(i + 1) % Clock.STAGE_COUNT], t)
		var marsh := SWAMP_DAY.lerp(SWAMP_NIGHT, night).lerp(HOLLOW_DAY.lerp(HOLLOW_NIGHT, night), swamp_purple * 0.85) * lerpf(1.0, 0.8, dusk)
		horizon = horizon.lerp(marsh, swamp * 0.85)
		var sky_mat := env.sky.sky_material as ProceduralSkyMaterial if env.sky else null
		if sky_mat:
			sky_mat.sky_top_color = (a.sky_top as Color).lerp(b.sky_top, t).lerp(grey * 0.62, ash).lerp(marsh * 0.8, swamp * (0.45 + 0.35 * swamp_purple))
			sky_mat.sky_horizon_color = horizon
			sky_mat.ground_horizon_color = horizon
			sky_mat.ground_bottom_color = (a.ground as Color).lerp(b.ground, t).lerp(horizon, swamp)  # (from high up you see under the horizon)
			sky_mat.sky_cover = CLOUDS
			sky_mat.sky_cover_modulate = Color(0.55, 0.55, 0.55).lerp(Color(0.2, 0.15, 0.62), night).lerp(grey * 0.75, ash)
		env.ambient_light_energy = lerpf(a.ambient, b.ambient, t) * lerpf(1.0, 1.9, gloom * night) * lerpf(1.0, 3.2, safe * night) * lerpf(1.0, 2.4, city * night)
		# In the City the shade is greyer than the sky, so stone looks like stone.
		env.ambient_light_color = Color(0.62, 0.6, 0.56).lerp(Color(0.42, 0.4, 0.62), night)
		env.ambient_light_sky_contribution = lerpf(1.0, 0.4, city)
		env.fog_light_color = horizon
		env.fog_density = lerpf(a.fog, b.fog, t) + 0.016 * dark
		env.fog_density *= lerpf(1.0, 0.5, safe * night)
		env.fog_density = lerpf(env.fog_density, 0.0009, city)
		env.fog_density += 0.009 * haze + 0.002 * forest
		env.fog_density = lerpf(env.fog_density, 0.0135, ash)
		env.fog_density = lerpf(env.fog_density, _mist + 0.006 * swamp_purple, swamp)
		env.adjustment_saturation = lerpf(1.12, 0.92, ash)


func _make_moon() -> void:
	_moon = MeshInstance3D.new()
	_moon.name = "Moon"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 130.0
	_moon.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = MOON
	mat.disable_fog = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.render_priority = -120
	_moon.material_override = mat
	_moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_moon.visible = false
	add_child(_moon)
	_stars = MeshInstance3D.new()
	_stars.name = "Stars"
	var dome := SphereMesh.new()
	dome.radius = 1.0
	dome.height = 2.0
	dome.flip_faces = true
	_stars.mesh = dome
	var far_mat := mat.duplicate() as StandardMaterial3D
	far_mat.albedo_texture = STARS
	far_mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	far_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	far_mat.render_priority = -125
	_stars.material_override = far_mat
	_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stars.visible = false
	add_child(_stars)


## The moon hangs where the moonlight comes from, always as far away.
func _place_moon(to_sun: Vector3) -> void:
	if _moon == null:
		return
	var cam := get_viewport().get_camera_3d()
	_moon.visible = night > 0.02 and cam != null and ash < 0.5
	if _moon.visible:
		_moon.global_position = cam.global_position + to_sun * minf(cam.far * 0.9, 900.0)
		(_moon.material_override as StandardMaterial3D).albedo_color.a = smoothstep(0.0, 0.8, night)
	_stars.visible = _moon.visible and gloom < 0.95
	if _stars.visible:
		var far := minf(cam.far * 0.92, 950.0)
		_stars.global_transform = Transform3D(Basis().scaled(Vector3.ONE * far), cam.global_position)
		(_stars.material_override as StandardMaterial3D).albedo_color.a = smoothstep(0.1, 1.0, night) * (1.0 - gloom)
