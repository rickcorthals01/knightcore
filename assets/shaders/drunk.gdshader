shader_type canvas_item;
// Drunk screen effect, drawn over the 3D view (under the HUD bars).
// strength: 0 sober ... 1 Wasted. Wobble from 0.3, blur from 0.6, double vision from 0.85.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float wobble = clamp((strength - 0.3) / 0.7, 0.0, 1.0);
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
	COLOR = vec4(c, 1.0);
}
