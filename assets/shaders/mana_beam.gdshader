shader_type spatial;
// The light that goes straight up from the Mana Well at Night.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float strength = 0.0;

void fragment() {
	float middle = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float up = 1.0 - UV.y;
	float waves = 0.85 + 0.15 * sin(up * 40.0 - TIME * 1.6);
	ALBEDO = vec3(0.25, 0.7, 1.0) * strength * pow(middle, 1.5) * waves * pow(1.0 - up, 1.2);
}
