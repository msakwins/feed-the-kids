// A soft shadow painted under (or behind) an object: a rounded rectangle,
// darkest at the object's edge and fading out. The points of the mesh say how big and
// how dark it is (shapes.gd), so that all shadows share this material. The unit is how
// far the shadow fades.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float nearer = 1.0; // less than 1 in the cook's own hands, see hold_near() in materials.gd

void vertex() {
	Z_CLIP_SCALE = nearer;
}

void fragment() {
	float corner = (COLOR.r * 255.0 + COLOR.g) / 8.0;
	float d = length(max(abs(UV) - UV2, vec2(0.0))) - corner;
	float a = 1.0 - clamp(d, 0.0, 1.0);
	ALBEDO = vec3(0.16, 0.1, 0.12);
	ALPHA = pow(a, 1.7) * COLOR.b;
}
