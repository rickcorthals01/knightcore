shader_type spatial;
// A beam of light through the leaves: crossed sheets that fade when you see them from their side (so
// no hard lines) and when you stand in them. UV.x runs -1 to 1 across the beam, UV.y up it.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint = vec3(0.62, 0.8, 0.58);

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float across = 1.0 - UV.x * UV.x;
	float up = smoothstep(0.0, 0.45, UV.y) * (1.0 - smoothstep(0.45, 1.0, UV.y));
	ALBEDO = tint;
	ALPHA = 0.24 * across * across * up * smoothstep(0.1, 0.9, facing) * smoothstep(1.5, 9.0, length(VERTEX));
}
