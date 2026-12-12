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


func _ready() -> void:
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
		env.adjustment_saturation = 1.12
		env.adjustment_contrast = 1.06


func _process(_delta: float) -> void:
	apply(Clock.day_position())


## Applies the look for a point in the day (0.0 = start of Sunrise, 7.0 = end of Midnight).
func apply(position: float) -> void:
	# Each look sits at the middle of its stage, so blend between the two nearest.
	var f := position - 0.5
	var i := posmod(floori(f), Clock.STAGE_COUNT)
	var t := f - floorf(f)
	var a: Dictionary = LOOKS[i]
	var b: Dictionary = LOOKS[(i + 1) % Clock.STAGE_COUNT]

	if sun:
		var elevation := deg_to_rad(lerpf(a.elevation, b.elevation, t))
		var azimuth := lerp_angle(deg_to_rad(a.azimuth), deg_to_rad(b.azimuth), t)
		var to_sun := Vector3(cos(elevation) * sin(azimuth), sin(elevation), cos(elevation) * cos(azimuth))
		sun.global_basis = Basis.looking_at(-to_sun, Vector3.UP)
		sun.light_color = (a.light as Color).lerp(b.light, t)
		sun.light_energy = lerpf(a.energy, b.energy, t)

	if world_environment and world_environment.environment:
		var env := world_environment.environment
		var horizon := (a.horizon as Color).lerp(b.horizon, t)
		var sky_mat := env.sky.sky_material as ProceduralSkyMaterial if env.sky else null
		if sky_mat:
			sky_mat.sky_top_color = (a.sky_top as Color).lerp(b.sky_top, t)
			sky_mat.sky_horizon_color = horizon
			sky_mat.ground_horizon_color = horizon
			sky_mat.ground_bottom_color = (a.ground as Color).lerp(b.ground, t)
		env.ambient_light_energy = lerpf(a.ambient, b.ambient, t)
		env.fog_light_color = horizon
		env.fog_density = lerpf(a.fog, b.fog, t)
