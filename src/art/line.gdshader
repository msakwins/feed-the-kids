// The dark line around what a cook looks at, second pass: the shape a little wider, where the first
// pass (line_shape.gdshader) did not draw. A little closer to the eye, or the floor would hide its foot.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
stencil_mode read, compare_not_equal, 1;

uniform vec4 color : source_color;
uniform float wide = 3.0; // pixels of a screen 1080 high

void vertex() {
	vec4 at = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 0.97, 1.0);
	vec2 way = (PROJECTION_MATRIX * vec4(mat3(MODELVIEW_MATRIX) * NORMAL, 0.0)).xy * VIEWPORT_SIZE;
	float l = length(way);
	if (l > 0.0001) {
		at.xy += way / l / VIEWPORT_SIZE * 2.0 * wide * VIEWPORT_SIZE.y / 1080.0 * at.w;
	}
	POSITION = at;
}

void fragment() {
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
