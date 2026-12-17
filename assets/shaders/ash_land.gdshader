shader_type spatial;
// The Orc Camps' land (GDD §33.1): ash and cracked mud on the open ground, bare rock where it's steep,
// trampled mud on the roads and in the ditch, burnt black round the battle and green at the Party Orcs.
// `field` says what is where, one texel per grid point: r metres to the nearest path's edge, g metres to
// the ditch's middle, b how muddy (0 to 1), a burnt (-1) to green (1).
render_mode specular_schlick_ggx;

uniform sampler2D ash_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cracked_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D field : filter_linear, repeat_disable;
uniform vec2 field_at;  // the field's first grid point (world)
uniform vec2 field_size;  // metres, first to last grid point
uniform vec2 field_cells;

varying vec2 at;
varying float up;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	up = NORMAL.y;
}

void fragment() {
	vec4 f = texture(field, ((at - field_at) / field_size * (field_cells - 1.0) + 0.5) / field_cells);
	float big = texture(ash_tex, at * 0.011).g + texture(ash_tex, at.yx * 0.027 + 0.3).g;  // about 0.3 to 0.9
	float patches = smoothstep(0.42, 0.68, big);
	float ragged = (texture(mud_tex, at * 0.11).g - 0.2) * 3.2;
	vec3 ash = texture(ash_tex, at * 0.2).rgb * mix(vec3(0.62, 0.6, 0.58), vec3(1.0, 0.95, 0.88), patches);
	vec3 plates = texture(cracked_tex, at * 0.15).rgb * vec3(0.86, 0.83, 0.78);
	vec3 mud = texture(mud_tex, at * 0.19).rgb;
	mud = mix(vec3(dot(mud, vec3(0.35, 0.5, 0.15))), mud, 0.5) * vec3(1.06, 1.0, 0.95);
	vec3 rock = texture(rock_tex, at * 0.12).rgb * 0.85;
	vec3 ground = mix(ash, plates, smoothstep(0.55, 0.68, big + ragged * 0.04) * smoothstep(0.9, 0.97, up));
	ground = mix(ground, rock, smoothstep(0.88, 0.74, up + ragged * 0.03));
	// Green where the Party Orcs live, black where it burned.
	vec3 grass = texture(grass_tex, at * 0.22).rgb * vec3(1.5, 1.5, 0.9);
	ground = mix(ground, grass, smoothstep(0.25, 0.6, f.a + ragged * 0.12) * smoothstep(0.75, 0.9, up));
	ground *= mix(1.0, 0.5, smoothstep(0.1, 0.8, -f.a + ragged * 0.15));
	// Roads: trampled, darker in the wheel ruts.
	float road = smoothstep(0.9, -0.5, f.r + ragged * 0.8);
	ground = mix(ground, mud * vec3(1.12, 1.02, 0.9), road);
	// The ditch and everywhere else that's wet.
	float wet = max(smoothstep(9.5, 5.5, f.g + ragged), smoothstep(0.35, 0.75, f.b + ragged * 0.18));
	ground = mix(ground, mud * vec3(0.66, 0.6, 0.54), wet * 0.92);
	ALBEDO = ground;
	ROUGHNESS = mix(1.0, 0.62, wet);
	SPECULAR = mix(0.05, 0.3, wet);
}
