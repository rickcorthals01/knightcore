shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// PS1-style look: vertices snap to a coarse screen grid (wobble/jitter when things move),
// textures are mapped without perspective correction (warping on big polygons),
// and colours are reduced to fewer levels.

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 uv_scale = vec2(1.0);
// The grid vertices snap to. Lower numbers = more wobble.
uniform vec2 snap_resolution = vec2(320.0, 180.0);
uniform bool affine_textures = true;
// Colour levels per channel. Lower = more banding.
uniform float color_depth = 24.0;

varying vec3 affine_uv;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 ndc = clip.xyz / clip.w;
	vec2 half_res = snap_resolution * 0.5;
	ndc.xy = round(ndc.xy * half_res) / half_res;
	POSITION = vec4(ndc * clip.w, clip.w);
	vec2 uv = UV * uv_scale;
	// Multiplying by w here and dividing in fragment() undoes perspective correction.
	affine_uv = vec3(uv * clip.w, clip.w);
	UV = uv;
}

void fragment() {
	vec2 uv = affine_textures ? affine_uv.xy / affine_uv.z : UV;
	vec3 col = texture(albedo_tex, uv).rgb * tint.rgb;
	ALBEDO = floor(col * color_depth) / color_depth;
}
