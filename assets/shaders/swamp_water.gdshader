shader_type spatial;
// The Mud Swamps' water: one sheet over the whole zone. Where it's shallow you see the mud through it;
// where it's deep it's dark, with glowing veins that show at night (and always in the purple south).
// `field` is the land's: g the ground's height, a how purple.
render_mode specular_schlick_ggx, cull_disabled;

uniform sampler2D field : filter_linear, repeat_disable;
uniform vec2 field_at;
uniform vec2 field_size;
uniform vec2 field_cells;
uniform float water = -0.75;
uniform float night = 0.0;
uniform vec2 pool;  // the Purple Hollow's pool glows although it's shallow
varying vec2 at;

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(p)) * uvec2(1597334673u, 3812015801u);
	return float((q.x ^ q.y) * 1597334673u) / 4294967295.0;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec4 f = texture(field, ((at - field_at) / field_size * (field_cells - 1.0) + 0.5) / field_cells);
	float deep = water - f.g;
	if (deep < -0.35) {
		discard;
	}
	float a = noise(at * 0.35 + vec2(TIME * 0.05, 0.0));
	float b = noise(at.yx * 0.6 - vec2(0.0, TIME * 0.06));
	float way_down = smoothstep(0.5, 2.0, deep);
	vec3 shallow = mix(vec3(0.15, 0.17, 0.11), vec3(0.15, 0.11, 0.18), f.a);
	vec3 dark = mix(vec3(0.016, 0.05, 0.056), vec3(0.028, 0.02, 0.06), f.a);
	ALBEDO = mix(shallow * (0.8 + 0.4 * a), dark, way_down);
	// Veins: thin crooked lines.
	vec2 bent = at * 0.2 + vec2(noise(at * 0.45), noise(at.yx * 0.45 + 9.0)) * 1.1;
	float line = abs(noise(bent) - 0.5);
	float vein = smoothstep(0.035, 0.0, line) * smoothstep(0.3, 0.6, noise(at * 0.11 + 40.0)) + 0.25 * smoothstep(0.12, 0.0, line);
	vec3 hue = mix(vec3(0.46, 0.2, 1.0), vec3(1.0, 0.36, 0.14), smoothstep(0.42, 0.66, noise(at * 0.07 + 12.0)));
	float shown = mix(mix(0.12, 0.6, f.a), mix(0.75, 1.0, f.a), night);
	float glow = smoothstep(14.0, 8.0, distance(at, pool));
	ALBEDO = mix(ALBEDO, vec3(0.1, 0.035, 0.2), glow * 0.8);
	EMISSION = hue * vein * shown * max(smoothstep(0.8, 1.7, deep), glow) * (0.8 + 0.35 * sin(TIME * 0.7 + at.x * 0.2)) * 1.5 + vec3(0.16, 0.045, 0.32) * glow * (0.75 + 0.5 * a);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((a - 0.5) * 0.16, 0.0, (b - 0.5) * 0.16, 0.0)).xyz);
	ROUGHNESS = 0.16;
	SPECULAR = 0.28;
	ALPHA = max(mix(0.4, 0.96, smoothstep(0.1, 1.0, deep)), glow * 0.8) * smoothstep(-0.03, 0.08, deep);
}
