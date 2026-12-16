shader_type spatial;
// Still forest water: the painted pond drifting slowly over itself, clearer near the shore.
render_mode specular_disabled, cull_disabled;

uniform sampler2D pond_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 glow = vec3(0.0);  // the Glowing Pond's light
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 a = texture(pond_tex, at * 0.09 + vec2(TIME * 0.006, 0.0)).rgb;
	vec3 b = texture(pond_tex, at.yx * 0.13 - vec2(0.0, TIME * 0.008)).rgb;
	vec3 c = mix(a, b, 0.45);
	ALBEDO = c * 1.1;
	EMISSION = c * c * 0.35 + glow * (0.35 + 1.6 * c.b * c.b) * (0.85 + 0.15 * sin(TIME * 0.9));
	ALPHA = mix(0.8, 0.97, smoothstep(0.05, 0.65, 1.0 - UV.y));  // UV.y: 0 in the middle, 1 at the shore
	ROUGHNESS = 0.4;
}
