shader_type spatial;
// Mana water (GDD §36.2): glowing blue, with bright lines drifting over it. UV.y: 0 in the middle, 1 at the shore.
render_mode unshaded, cull_disabled;

uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float a = texture(noise_tex, at * 0.045 + vec2(TIME * 0.012, TIME * 0.02)).g;
	float b = texture(noise_tex, at.yx * 0.06 - vec2(TIME * 0.017, TIME * 0.008)).g;
	float lines = smoothstep(0.07, 0.0, abs(a - b));
	vec3 deep = mix(vec3(0.02, 0.22, 0.5), vec3(0.05, 0.5, 0.85), clamp(a * 2.2, 0.0, 1.0));
	ALBEDO = deep + vec3(0.35, 0.75, 0.9) * lines * 0.75;
	ALPHA = mix(0.95, 0.6, smoothstep(0.6, 1.0, UV.y));
}
