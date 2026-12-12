shader_type canvas_item;
// Drunk screen effect, drawn over the 3D view (under the HUD bars).
// strength: 0 sober ... 1 Wasted. Wobble from 0.3, blur from 0.6, double vision from 0.85.
// trippy: the Wizard Brew (0 or 1): colours slowly shift round the rainbow, in waves.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float trippy : hint_range(0.0, 1.0) = 0.0;

vec3 hue_turn(vec3 c, float a) {
	// Turns the colour about the grey axis.
	vec3 k = vec3(0.57735);
	float cs = cos(a);
	return c * cs + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - cs);
}

void fragment() {
	float wobble = max(clamp((strength - 0.3) / 0.7, 0.0, 1.0), trippy * 0.7);
	float blur = clamp((strength - 0.6) / 0.4, 0.0, 1.0);
	float double_vision = clamp((strength - 0.85) / 0.15, 0.0, 1.0);
	vec2 uv = SCREEN_UV;
	uv.x += sin(uv.y * 7.0 + TIME * 1.7) * 0.006 * wobble;
	uv.y += cos(uv.x * 5.0 + TIME * 1.3) * 0.004 * wobble;
	vec3 c = textureLod(screen_tex, uv, blur * 1.1).rgb;
	if (double_vision > 0.0) {
		vec2 off = vec2(sin(TIME * 0.8), cos(TIME * 0.6)) * 0.018 * double_vision;
		vec3 c2 = textureLod(screen_tex, uv + off, blur * 1.1).rgb;
		c = mix(c, c2, 0.45);
	}
	if (trippy > 0.0) {
		float wave = TIME * 0.5 + (uv.x + uv.y) * 2.5 + sin(uv.y * 9.0 + TIME) * 0.4;
		c = mix(c, clamp(hue_turn(c, wave), 0.0, 1.0), 0.55 * trippy);
	}
	COLOR = vec4(c, 1.0);
}
