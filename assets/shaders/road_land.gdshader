shader_type spatial;
// The land along the road to the City (GDD §30): mossy forest floor, then meadow, then mountain, with
// the cobbled road down the middle and trodden paths along a list of lines. Vertex colour says which
// land it is (r forest, g meadow, b mountain); UV is (metres right of the road, metres along it).
render_mode specular_disabled;

uniform sampler2D moss_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 lines[40];  // paths: x1, z1, x2, z2 (world)
uniform int line_count = 0;
uniform vec3 ponds[8];  // x, z (world), radius
uniform int pond_count = 0;
uniform float road_half = 4.0;

varying vec2 at;
varying float up;

void vertex() {
	at = VERTEX.xz;  // (the regions sit at the origin, so this is the world)
	up = NORMAL.y;
}

float line_distance(vec2 p, vec4 l) {
	vec2 d = l.zw - l.xy;
	return distance(p, l.xy + d * clamp(dot(p - l.xy, d) / max(dot(d, d), 0.001), 0.0, 1.0));
}

void fragment() {
	float patches = smoothstep(0.35, 0.7, texture(grass_tex, at * 0.013).g + texture(grass_tex, at.yx * 0.031 + 0.4).g);
	float ragged = (texture(grass_tex, at * 0.09).g - 0.27) * 3.0;
	vec3 moss = texture(moss_tex, at * 0.2).rgb * mix(vec3(1.25, 1.2, 1.1), vec3(2.5, 2.3, 1.7), patches);
	vec3 grass = texture(grass_tex, at * 0.22).rgb * mix(0.9, 3.4, patches) * vec3(1.6, 1.5, 0.95);
	vec3 path = texture(path_tex, at * 0.24).rgb * mix(0.75, 1.15, patches);
	vec3 rock = texture(rock_tex, at * 0.17).rgb * 1.15;
	float forest = COLOR.r;
	vec3 ground = mix(grass, moss, forest);
	// Bare rock where it's steep, and in patches on the mountain.
	float bare = max(smoothstep(0.9, 0.74, up + ragged * 0.04), COLOR.b * smoothstep(0.45, 0.9, patches + ragged * 0.3) * 0.8);
	ground = mix(ground, rock, bare * (1.0 - forest * 0.6));
	// Paths, and muddy shores round the ponds.
	float inside = -1000.0;
	for (int i = 0; i < line_count; i++) {
		inside = max(inside, 1.5 - line_distance(at, lines[i]));
	}
	float shore = 0.0;
	for (int i = 0; i < pond_count; i++) {
		shore = max(shore, smoothstep(0.6, -0.9, distance(at, ponds[i].xy) - ponds[i].z + ragged * 0.6));
	}
	ground = mix(ground, path, smoothstep(-0.6, 0.6, inside - ragged));
	ground = mix(ground, path * vec3(0.34, 0.36, 0.3), shore);
	// The road: cobbles, with earth and moss creeping in from its edges.
	float edge = road_half - abs(UV.x);
	vec3 stones = texture(road_tex, at * 0.3).rgb * mix(vec3(1.15, 0.95, 0.72), vec3(0.92, 0.88, 0.68), smoothstep(20.0, 160.0, UV.y));
	ground = mix(ground, path * 0.8, smoothstep(-1.5, -0.3, edge - ragged) * 0.75);
	float on_road = smoothstep(-0.4, 0.4, edge - ragged * 0.8);
	float gaps = 1.0 - smoothstep(0.12, 0.32, stones.g);
	ALBEDO = mix(ground, stones, clamp(on_road * 1.6 - gaps * (1.0 - on_road) * 1.4, 0.0, 1.0));
	ROUGHNESS = 1.0;
}
