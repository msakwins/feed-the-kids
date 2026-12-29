shader_type spatial;
// Food that was forgotten on the heat, see burnt.gd.
render_mode specular_disabled;

#include "res://src/art/burnt.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0);
uniform bool points_are_srgb = false;
uniform mat4 at; // where this piece is on the food, in metres
uniform float nearer = 1.0; // less than 1 in the cook's own hands, see hold_near() in materials.gd

varying vec3 place;
varying float up;

void vertex() {
	Z_CLIP_SCALE = nearer;
	place = (at * vec4(VERTEX, 1.0)).xyz + float(INSTANCE_ID) * vec3(0.31, 0.17, 0.23); // each fry of a heap has its own
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}

void fragment() {
	vec3 own = points_are_srgb ? pow(COLOR.rgb, vec3(2.2)) : COLOR.rgb;
	ALBEDO = burnt_look(color * own, place, up);
	ROUGHNESS = 0.95;
}
