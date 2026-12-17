shader_type spatial;
// The Goblin Forest's land (GDD §33): the Black Forest's moss and grass, trodden paths, wet banks along
// the river, and dry, burnt ground towards the orcs. `field`, one texel per grid point: r metres to the
// nearest path's edge, g metres to the river's middle, b how trampled (0 to 1), a how burnt (0 to 1).
render_mode specular_disabled;

uniform sampler2D moss_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ash_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D field : filter_linear, repeat_disable;
uniform vec2 field_at;
uniform vec2 field_size;
uniform vec2 field_cells;

varying vec2 at;
varying float up;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	up = NORMAL.y;
}

void fragment() {
	vec4 f = texture(field, ((at - field_at) / field_size * (field_cells - 1.0) + 0.5) / field_cells);
	float patches = smoothstep(0.35, 0.7, texture(grass_tex, at * 0.013).g + texture(grass_tex, at.yx * 0.031 + 0.4).g);
	float ragged = (texture(grass_tex, at * 0.09).g - 0.27) * 3.0;
	vec3 moss = texture(moss_tex, at * 0.2).rgb * mix(vec3(1.25, 1.2, 1.1), vec3(2.5, 2.3, 1.7), patches);
	vec3 path = texture(path_tex, at * 0.24).rgb;
	vec3 rock = texture(rock_tex, at * 0.17).rgb * 1.15;
	vec3 ash = texture(ash_tex, at * 0.2).rgb * vec3(0.85, 0.8, 0.72);
	vec3 ground = mix(moss, rock, smoothstep(0.84, 0.66, up + ragged * 0.04) * 0.8);
	ground = mix(ground, ash, smoothstep(0.35, 0.85, f.a + ragged * 0.15));
	ground = mix(ground, path * mix(0.7, 1.0, patches), smoothstep(0.3, 0.6, f.b + ragged * 0.12) * 0.9);
	ground = mix(ground, path * vec3(0.4, 0.42, 0.34), smoothstep(7.6, 5.4, f.g + ragged * 0.8));
	// Paths; near the orcs they turn to their mud.
	vec3 mud = texture(mud_tex, at * 0.19).rgb;
	mud = mix(vec3(dot(mud, vec3(0.35, 0.5, 0.15))), mud, 0.5) * vec3(1.18, 1.02, 0.86);
	vec3 road = mix(path * mix(0.85, 1.2, patches), mud, smoothstep(0.5, 0.95, f.a));
	ground = mix(ground, road, smoothstep(0.7, -0.5, f.r + ragged * 0.7) * smoothstep(3.0, 6.0, f.g));
	ALBEDO = ground;
	ROUGHNESS = 1.0;
}
