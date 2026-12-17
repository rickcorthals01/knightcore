shader_type spatial;
// The fountain (GDD §34): still pools with rings running outward, and thin sheets of falling water.
render_mode cull_disabled, shadows_disabled;

uniform bool falling = false;

varying vec3 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	if (falling) {
		float a = atan(at.z, at.x);
		float n = noise(vec2(a * 14.0, at.y * 1.6 + TIME * 4.0)) * 0.6 + noise(vec2(a * 31.0, at.y * 2.5 + TIME * 6.0)) * 0.4;
		ALBEDO = vec3(0.78, 0.92, 1.0);
		ALPHA = smoothstep(0.42, 0.75, n) * 0.75;
	} else {
		float r = length(at.xz);
		float n = noise(at.xz * 2.2 + vec2(TIME * 0.3, TIME * 0.2)) * 0.6 + noise(at.xz * 5.0 - vec2(TIME * 0.5, 0.0)) * 0.4;
		float ring = sin(r * 7.0 - TIME * 4.0 + n * 3.0) * 0.5 + 0.5;
		ALBEDO = mix(vec3(0.13, 0.36, 0.52), vec3(0.62, 0.86, 0.95), smoothstep(0.6, 1.1, n * 0.7 + ring * 0.45));
		ROUGHNESS = 0.15;
		ALPHA = 1.0;
	}
}
