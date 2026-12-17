shader_type spatial;
// Shallow dirty water in the Orc Camps: mostly the colour of the sky, with mud showing through and slow
// rings on it. UV.y: 0 in the middle, 1 at the shore.
render_mode specular_schlick_ggx, cull_disabled;

uniform sampler2D mud_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.36, 0.38, 0.36);
uniform float muddy = 0.4;
uniform float flow = 0.0;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float a = texture(mud_tex, at * 0.06 + vec2(0.0, TIME * (0.008 + flow))).g;
	float b = texture(mud_tex, at.yx * 0.11 - vec2(TIME * 0.011, 0.0)).g;
	vec3 mud = texture(mud_tex, at * 0.1 + vec2(0.0, TIME * flow)).rgb;
	ALBEDO = mix(tint * (0.75 + 0.9 * a), mud * 1.1, muddy);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((a - 0.25) * 0.5, 0.0, (b - 0.25) * 0.5, 0.0)).xyz);
	ROUGHNESS = 0.22;
	SPECULAR = 0.45;
	ALPHA = mix(0.93, 0.55, smoothstep(0.55, 1.0, UV.y));
}
