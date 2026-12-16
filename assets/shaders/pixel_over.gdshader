shader_type spatial;
// The pixel layer (GDD §30): drawn over people and things you can use, it shows what's already on
// screen there in big square pixels, edges included. The world around it stays smooth.
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled, cull_back;

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform float lines = 360.0;     // how many pixels fit in the height of the screen (you liked 360; 270 was too coarse)
uniform bool arms_only = false;  // your own body: only the arms show (see character_body)

varying float arm;

void vertex() {
	arm = COLOR.g;
	// A pixel and a half bigger than the thing itself, so its outline turns blocky too.
	vec3 view = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float away = max(length(view), 0.05);
	view *= 1.0 - min(0.01 * away + 0.003, 0.08) / away;  // a hair closer, so it never hides behind the thing
	vec4 clip = PROJECTION_MATRIX * vec4(view, 1.0);
	vec2 n = (PROJECTION_MATRIX * vec4(normalize(MODELVIEW_NORMAL_MATRIX * NORMAL), 0.0)).xy;
	float l = length(n);
	if (l > 0.0001) {
		float px = VIEWPORT_SIZE.y / lines;
		clip.xy += n / l * 2.0 * px / VIEWPORT_SIZE * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	if (arms_only && arm < 0.5) {
		discard;
	}
	float px = max(1.0, floor(VIEWPORT_SIZE.y / lines + 0.5));
	vec2 cell = floor(FRAGCOORD.xy / px);
	vec3 c = textureLod(screen, (cell * px + floor(px * 0.5) + 0.5) / VIEWPORT_SIZE, 0.0).rgb;
	ALBEDO = c;
}
