shader_type spatial;
// The City's ground (GDD §30.3): dark mossy grass, with stone quays along the water. Vertex colour's
// red says grass (1) or quay (0); things without colours are all grass.
render_mode specular_disabled, cull_disabled;

uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D quay_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec2 at;
varying float y;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	y = VERTEX.y;
}

void fragment() {
	float patches = smoothstep(0.35, 0.7, texture(grass_tex, at * 0.013).g + texture(grass_tex, at.yx * 0.031 + 0.4).g);
	float ragged = (texture(grass_tex, at * 0.09).g - 0.27) * 3.0;
	vec3 grass = texture(grass_tex, at * 0.22).rgb * mix(0.95, 2.1, patches) * vec3(1.3, 1.15, 0.9);
	vec3 moss = texture(moss_tex, at * 0.2).rgb * vec3(1.45, 1.35, 1.2);
	vec3 green = mix(moss, grass, smoothstep(0.2, 0.8, patches + ragged * 0.2));
	vec3 quay = texture(quay_tex, at * 0.34).rgb * vec3(0.95, 0.93, 0.8);
	float stone = smoothstep(0.35, 0.6, (1.0 - COLOR.r) + ragged * 0.25);
	vec3 col = mix(green, quay, stone);
	ALBEDO = col * mix(1.0, 0.4, smoothstep(-0.15, -0.8, y));  // dark under the water
	EMISSION = green * vec3(0.04, 0.08, 0.05) * (1.0 - stone);
	ROUGHNESS = 1.0;
}
