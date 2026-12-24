// For the surfaces that get no line: soft shadows on the floor.
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

void vertex() {
	POSITION = vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	ALPHA = 0.0;
}
