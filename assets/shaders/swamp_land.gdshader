shader_type spatial;
// The Mud Swamps' ground (GDD §33.2): dry light green where you can stand, dark wet mud round it, and
// purple moss in the south. `field`, one texel per grid point: r how firm (0 to 1), g the ground's height,
// b bare dark mud (0 to 1), a how purple (0 to 1).
render_mode specular_schlick_ggx;

uniform sampler2D moss_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D field : filter_linear, repeat_disable;
uniform vec2 field_at;
uniform vec2 field_size;
uniform vec2 field_cells;
uniform float water = -0.75;

varying vec2 at;
varying float high;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at = w.xz;
	high = w.y;
}

void fragment() {
	vec4 f = texture(field, ((at - field_at) / field_size * (field_cells - 1.0) + 0.5) / field_cells);
	float ragged = (texture(grass_tex, at * 0.09).g - 0.27) * 3.0;
	float patches = smoothstep(0.35, 0.7, texture(grass_tex, at * 0.013).g + texture(grass_tex, at.yx * 0.031 + 0.4).g);
	vec3 moss = texture(moss_tex, at * 0.2).rgb;
	float light = dot(moss, vec3(0.3, 0.6, 0.1));
	vec3 green = mix(moss * vec3(2.3, 2.1, 1.3), moss * vec3(3.1, 2.8, 1.6), patches);
	vec3 violet = light * mix(vec3(2.1, 0.9, 2.7), vec3(3.3, 1.5, 3.9), patches);
	vec3 dry = mix(green, violet, f.a * 0.85);
	vec3 mud = texture(mud_tex, at * 0.16).rgb;
	mud = mix(vec3(dot(mud, vec3(0.35, 0.5, 0.15))), mud, 0.65);
	vec3 wet = mix(mud * vec3(0.82, 0.84, 0.62), moss * vec3(1.25, 1.3, 0.9), 0.35 * patches);
	wet = mix(wet, mud * vec3(0.68, 0.6, 0.74), f.a * 0.8);
	float above = high - water;
	float firm = smoothstep(0.3, 0.62, f.r + ragged * 0.14);
	vec3 ground = mix(wet, dry, firm * smoothstep(0.1, 0.45, above + ragged * 0.1));
	ground = mix(ground, mud * vec3(0.5, 0.42, 0.4), smoothstep(0.35, 0.7, f.b + ragged * 0.1));
	ground *= mix(0.55, 1.0, smoothstep(-0.5, 0.25, above));  // wet and dark at the water's edge
	ALBEDO = ground;
	ROUGHNESS = mix(0.45, 1.0, smoothstep(0.05, 0.5, above));
	SPECULAR = 0.3;
}
