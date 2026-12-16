shader_type spatial;
// The City's streets (GDD §30.3): cobbles with moss growing between them, or trodden dirt, ragged at
// the edges so the grass creeps in. UV is metres from the middle of the street and half its width;
// vertex colour says dirt (r).
render_mode specular_disabled;

uniform sampler2D stone_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float patches = smoothstep(0.35, 0.7, texture(grass_tex, at * 0.013).g + texture(grass_tex, at.yx * 0.031 + 0.4).g);
	float ragged = (texture(grass_tex, at * 0.09).g - 0.27) * 2.0;
	float edge = UV.y - abs(UV.x) - ragged;
	vec3 stones = texture(stone_tex, at * 0.31).rgb * mix(vec3(0.72, 0.74, 0.68), vec3(0.95, 0.9, 0.8), patches);
	vec3 moss = texture(moss_tex, at * 0.21).rgb * vec3(1.35, 1.4, 1.15);
	float gaps = 1.0 - smoothstep(0.1, 0.3, stones.g);
	float side = smoothstep(2.4, 0.0, edge);  // more moss towards the sides
	vec3 street = mix(stones, moss, gaps * clamp(0.2 + side * 0.65 + (1.0 - patches) * 0.35, 0.0, 1.0));
	vec3 dirt = mix(mix(texture(dirt_tex, at * 0.26).rgb, texture(dirt_tex, at.yx * 0.11).rgb, 0.5), vec3(0.2, 0.16, 0.11), 0.45) * mix(vec3(0.6, 0.64, 0.6), vec3(0.95, 0.97, 0.88), patches);
	float on = smoothstep(-0.4, 0.4, edge);
	if (mix(clamp(on * 1.6 - gaps * (1.0 - on) * 1.4, 0.0, 1.0), on, COLOR.r) < 0.5) {
		discard;
	}
	ALBEDO = mix(street, dirt, COLOR.r);
	ROUGHNESS = 1.0;
}
