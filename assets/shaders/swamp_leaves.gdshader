shader_type spatial;
// Leaves in any colour: takes the light and dark from a green leaf picture and colours it again.
render_mode cull_disabled, specular_disabled;

uniform sampler2D leaf_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(0.4, 0.2, 0.5);
uniform float glow = 0.0;

void fragment() {
	vec4 t = texture(leaf_tex, UV);
	float light = dot(t.rgb, vec3(0.3, 0.6, 0.1));
	ALBEDO = tint * light * 3.2;
	EMISSION = ALBEDO * glow;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ROUGHNESS = 1.0;
}
