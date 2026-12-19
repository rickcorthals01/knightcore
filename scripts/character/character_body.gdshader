shader_type spatial;
// The character body: the Meshy texture, a skin tint, and clothing colours painted on by region.
// Each vertex's colour (red) holds its region: 0 skin, 1 chest, 2 forearm, 3 hands, 4 legs, 5 feet.
// A region colour's alpha says how much clothing covers it (0 = bare).
// Green marks the arms: with arms_only on (first person) everything else is hidden.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec4 skin_tint : source_color = vec4(1.0);
uniform vec4 chest_color : source_color = vec4(0.0);
uniform vec4 forearm_color : source_color = vec4(0.0);
uniform vec4 hands_color : source_color = vec4(0.0);
uniform vec4 legs_color : source_color = vec4(0.0);
uniform vec4 feet_color : source_color = vec4(0.0);
uniform bool arms_only = false;
// Regions under clothes (bit 1 << region) are not drawn, so skin can't poke through (GDD §44).
uniform int hidden_regions = 0;

varying flat int region;
varying float arm;

void vertex() {
	region = int(round(COLOR.r * 8.0));
	arm = COLOR.g;
}

void fragment() {
	if (arms_only && arm < 0.5) {
		discard;
	}
	if (((hidden_regions >> region) & 1) == 1) {
		discard;
	}
	vec3 tex = texture(albedo_tex, UV).rgb;
	vec3 base = tex * skin_tint.rgb;
	int r = region;
	vec4 cloth = vec4(0.0);
#ifdef GARMENT
	if (!FRONT_FACING) { NORMAL = -NORMAL; }  // its inside, lit like the outside
	r = 1;  // clothes: their own colour all over (chest_color)
#endif
	if (r == 1) { cloth = chest_color; }
	else if (r == 2) { cloth = forearm_color; }
	else if (r == 3) { cloth = hands_color; }
	else if (r == 4) { cloth = legs_color; }
	else if (r == 5) { cloth = feet_color; }
	// Cloth keeps the body's light and dark (folds, muscles) so it reads as fabric on the body.
	float lum = dot(tex, vec3(0.299, 0.587, 0.114));
	vec3 fabric = cloth.rgb * (0.55 + 0.9 * lum);
	ALBEDO = mix(base, fabric, cloth.a);
	ROUGHNESS = mix(0.75, 0.95, cloth.a);
#ifdef GARMENT
	// Flat-faced clothes would mirror the sky like metal: fully matte, little shine.
	ROUGHNESS = 1.0;
	SPECULAR = 0.15;
#endif
}
