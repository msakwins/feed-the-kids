// A small card that floats over a machine: a rounded shape, or a disc with a ring that empties.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform vec2 size = vec2(1.0);  // metres
uniform float corner = 0.05;
uniform float left = -1.0;  // of the ring, 0 to 1; less than 0 = no ring
uniform vec3 paper : source_color = vec3(1.0, 0.97, 0.9);
uniform vec3 track : source_color = vec3(0.89, 0.83, 0.74);
uniform vec3 lit : source_color = vec3(0.93, 0.54, 0.21);

const float SOFT = 0.0015;

float inside(float d) {
	return 1.0 - smoothstep(-SOFT, SOFT, d);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.0, -1.0) * size;
	vec2 q = abs(p) - size / 2.0 + corner + SOFT;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;
	vec3 color = paper;
	if (left >= 0.0) {
		float far = size.x / 2.0;
		float ring = abs(length(p) - far * 0.76) - far * 0.11;
		float turn = fract(atan(p.x, p.y) / 6.2831853 + 1.0);  // 0 at the top, clockwise
		color = mix(color, turn < left ? lit : track, inside(ring));
	}
	ALBEDO = color;
	ALPHA = inside(d);
}
