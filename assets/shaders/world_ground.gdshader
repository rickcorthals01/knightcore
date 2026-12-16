shader_type spatial;
// Smooth ground (GDD §30): grass, with stone and dirt roads along a list of lines. Positions are
// flat (x, z) in the mesh's own space, so the texture never stretches.
render_mode specular_disabled;

uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 lines[24];  // x1, z1, x2, z2
uniform vec2 kinds[24];  // width, dirt (1) or stone (0)
uniform int line_count = 0;
uniform vec3 grass_tint = vec3(1.0);
uniform vec3 stone_tint = vec3(1.0);
uniform float grass_scale = 0.22;
uniform float path_scale = 0.3;

varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

float line_distance(vec2 p, vec4 l) {
	vec2 d = l.zw - l.xy;
	return distance(p, l.xy + d * clamp(dot(p - l.xy, d) / max(dot(d, d), 0.001), 0.0, 1.0));
}

void fragment() {
	// Big soft patches keep the grass from looking like a tiled floor.
	float patches = texture(grass_tex, at * 0.013).g + texture(grass_tex, at.yx * 0.031 + 0.4).g;
	vec3 grass = texture(grass_tex, at * grass_scale).rgb * mix(0.9, 3.4, smoothstep(0.35, 0.7, patches)) * grass_tint;
	float ragged = (texture(grass_tex, at * 0.09).g - 0.27) * 3.0;
	// How far inside a road this is, in metres (below 0: outside).
	float stone_in = -1000.0;
	float dirt_in = -1000.0;
	for (int i = 0; i < line_count; i++) {
		float inside = kinds[i].x * 0.5 - line_distance(at, lines[i]);
		if (kinds[i].y > 0.5) {
			dirt_in = max(dirt_in, inside);
		} else {
			stone_in = max(stone_in, inside);
		}
	}
	float on_stone = smoothstep(-0.38, 0.38, stone_in - ragged);
	float on_dirt = smoothstep(-0.5, 0.5, dirt_in - ragged);
	vec3 stones = texture(path_tex, at * path_scale).rgb * stone_tint;
	vec3 dirt = texture(dirt_tex, at * 0.27).rgb * mix(0.75, 1.25, smoothstep(0.35, 0.7, patches));
	vec3 col = mix(grass, dirt, on_dirt);
	// Grass first creeps into the gaps between the stones (the dark parts).
	float gaps = 1.0 - smoothstep(0.12, 0.32, stones.g);
	ALBEDO = mix(col, stones, clamp(on_stone * 1.6 - gaps * (1.0 - on_stone) * 1.4, 0.0, 1.0));
	// A touch of its own light, so grass stays green under a purple moon.
	EMISSION = grass * vec3(0.05, 0.11, 0.06) * (1.0 - on_stone) * (1.0 - on_dirt);
	ROUGHNESS = 1.0;
}
