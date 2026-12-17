shader_type spatial;
// The waterfall in the Goblin Forest: white streaks falling over clear water. UV.y: 0 at the top, 1 below.
render_mode cull_disabled, shadows_disabled, specular_disabled;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float n = noise(vec2(UV.x * 16.0, UV.y * 5.0 - TIME * 2.6)) * 0.6 + noise(vec2(UV.x * 41.0, UV.y * 9.0 - TIME * 4.1)) * 0.4;
	float white = smoothstep(0.35, 0.8, n + UV.y * 0.12);
	ALBEDO = mix(vec3(0.24, 0.42, 0.45), vec3(0.86, 0.94, 0.96), white);
	EMISSION = ALBEDO * 0.08;
	ALPHA = mix(0.55, 0.95, white) * smoothstep(0.0, 0.12, UV.x + n * 0.06) * smoothstep(1.0, 0.88, UV.x - n * 0.06);
	ROUGHNESS = 0.6;
}
