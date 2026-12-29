shader_type spatial;
// The sky wherever a cook looks.
render_mode unshaded, cull_disabled, fog_disabled;

#include "res://src/art/sky.gdshaderinc"

void fragment() {
	ALBEDO = sky(normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz));
}
