shader_type spatial;
// A beam of light through the leaves: crossed sheets that fade when you see them from their side (so
// no hard lines) and when you stand in them. Vertex alpha is how strong it is there.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint = vec3(0.62, 0.8, 0.58);

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = tint;
	ALPHA = COLOR.a * smoothstep(0.1, 0.9, facing) * smoothstep(1.5, 9.0, length(VERTEX));
}
