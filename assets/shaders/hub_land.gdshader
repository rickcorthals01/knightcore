shader_type spatial;
// The quest hubs' land (GDD §36): the Black Forest's moss, open grass, dirt roads, trodden ground and wet
// banks. `field`, one texel per grid point: r metres to the nearest track's edge, g metres to the nearest
// stream's middle, b how trodden (0 to 1), a how open the grass is (0 to 1). Measured in the hub's own space.
render_mode specular_disabled;

uniform sampler2D moss_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D field : filter_linear, repeat_disable;
uniform vec2 field_at;
uniform vec2 field_size;
uniform vec2 field_cells;

varying vec2 at;
varying float up;

void vertex() {
	at = VERTEX.xz;
	up = NORMAL.y;
}

void fragment() {
	vec4 f = texture(field, ((at - field_at) / field_size * (field_cells - 1.0) + 0.5) / field_cells);
	float patches = smoothstep(0.35, 0.7, texture(grass_tex, at * 0.013).g + texture(grass_tex, at.yx * 0.031 + 0.4).g);
	float ragged = (texture(grass_tex, at * 0.09).g - 0.27) * 3.0;
	vec3 moss = texture(moss_tex, at * 0.2).rgb * mix(vec3(1.25, 1.2, 1.1), vec3(2.5, 2.3, 1.7), patches);
	vec3 grass = texture(grass_tex, at * 0.22).rgb * mix(vec3(0.82, 0.86, 0.8), vec3(1.12, 1.08, 0.9), patches);
	vec3 path = texture(path_tex, at * 0.24).rgb;
	vec3 mud = texture(mud_tex, at * 0.19).rgb * vec3(1.1, 0.98, 0.84);
	vec3 ground = mix(moss, grass, smoothstep(0.3, 0.75, f.a + ragged * 0.12));
	ground = mix(ground, texture(rock_tex, at * 0.17).rgb * 1.15, smoothstep(0.84, 0.66, up + ragged * 0.04) * 0.8);
	ground = mix(ground, mix(path * mix(0.8, 1.1, patches), mud, smoothstep(0.7, 1.0, f.b)), smoothstep(0.3, 0.6, f.b + ragged * 0.12) * 0.92);
	ground = mix(ground, path * vec3(0.4, 0.42, 0.34), smoothstep(4.4, 2.6, f.g + ragged * 0.8));
	ground = mix(ground, path * mix(0.9, 1.25, patches), smoothstep(0.7, -0.5, f.r + ragged * 0.7) * smoothstep(2.0, 4.0, f.g));
	ALBEDO = ground;
	ROUGHNESS = 1.0;
}
