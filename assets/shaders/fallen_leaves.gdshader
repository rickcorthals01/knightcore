shader_type spatial;
// Green leaves blown over the ground (GDD §30.4). Each leaf in the texture has its own alpha: the thinner the
// leaves lie, the more of them are left out, so they disappear one by one.
render_mode specular_disabled, cull_back;

uniform sampler2D leaf_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D keep_tex : source_color, filter_nearest_mipmap, repeat_enable;  // (the same picture, for the alpha)
uniform sampler2D patch_tex : source_color, filter_linear_mipmap, repeat_enable;

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	// A little towards the eye, or it flickers through the ground from far away.
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	VERTEX += (eye - VERTEX) * 0.0025;
}

void fragment() {
	vec3 leaf = texture(leaf_tex, at / 2.6).rgb;
	float patches = smoothstep(0.35, 0.72, texture(patch_tex, at * 0.021).g + texture(patch_tex, at.yx * 0.047 + 0.3).g);
	float edge = 1.0 - smoothstep(0.45, 1.0, length(UV * 2.0 - 1.0));
	float thick = edge * mix(0.04, 0.42, patches);
	if (texture(keep_tex, at / 2.6).a > min(thick, 0.97)) {
		discard;
	}
	ALBEDO = dot(leaf, vec3(0.5, 0.4, 0.1)) * vec3(0.62, 0.95, 0.32) * mix(0.85, 1.2, patches);
	ROUGHNESS = 1.0;
}
