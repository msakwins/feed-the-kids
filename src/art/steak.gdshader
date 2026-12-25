shader_type spatial;
// A steak on its way from raw to grilled, then to burnt. The pictures are made by
// tools/bake_steak.gd; `facing` ones hold which way each point faces.
uniform sampler2D raw : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grilled : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D raw_facing : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grilled_facing : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float done = 0.0;
uniform float burnt = 0.0;
uniform float nearer = 1.0; // less than 1 in the cook's own hands, see hold_near() in materials.gd

const vec3 COAL = vec3(0.045, 0.036, 0.033);

void vertex() {
	Z_CLIP_SCALE = nearer;
}

void fragment() {
	vec3 facing = mix(texture(raw_facing, UV).xyz, texture(grilled_facing, UV).xyz, done) * 2.0 - 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * facing, 0.0)).xyz);
	vec3 color = mix(texture(raw, UV).rgb, texture(grilled, UV).rgb, done);
	float light = dot(color, vec3(0.33));
	ALBEDO = mix(color, COAL + light * 0.45, burnt);
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
