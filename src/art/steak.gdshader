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

#include "res://src/art/burnt.gdshaderinc"

varying vec3 place;
varying float up;

void vertex() {
	Z_CLIP_SCALE = nearer;
	place = VERTEX * length(MODEL_MATRIX[0].xyz);
	up = NORMAL.y;
}

void fragment() {
	vec3 facing = mix(texture(raw_facing, UV).xyz, texture(grilled_facing, UV).xyz, done) * 2.0 - 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * facing, 0.0)).xyz);
	vec3 color = mix(texture(raw, UV).rgb, texture(grilled, UV).rgb, done);
	ALBEDO = burnt > 0.5 ? burnt_look(color * 1.6, place, up) : color;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
