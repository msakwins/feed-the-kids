// A speech bubble: a ring that empties from green to red as a kid's patience
// runs out, around a little face, with room on the right for the food.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform float left : hint_range(0.0, 1.0) = 1.0;  // patience left
uniform float smile : hint_range(-1.0, 1.0) = 1.0;
uniform float foods = 0.0;  // how many foods to make room for
uniform bool thinks = false;  // three dots and nothing else: they have not ordered yet
uniform vec3 paper : source_color = vec3(1.0, 0.97, 0.9);
uniform vec3 edge : source_color = vec3(0.36, 0.28, 0.3);
uniform vec3 track : source_color = vec3(0.89, 0.83, 0.74);
uniform vec3 plenty : source_color = vec3(0.4, 0.74, 0.45);
uniform vec3 half_way : source_color = vec3(0.97, 0.74, 0.27);
uniform vec3 almost_out : source_color = vec3(0.9, 0.31, 0.27);

// 1 inside a shape (negative distance), 0 outside, with a soft edge.
float inside(float d) {
	return 1.0 - smoothstep(-0.015, 0.015, d);
}

// A round bubble with a little tail at the bottom.
float bubble(vec2 p) {
	float stretch = foods * 0.5;
	float body = length(vec2(max(abs(p.x) - stretch, 0.0), p.y - 0.14)) - 0.76;
	float tail = max(abs(p.x) - (p.y + 0.95) * 0.42, p.y + 0.4);
	return min(body, tail);
}

void fragment() {
	vec2 p = vec2(UV.x * 5.0 - 2.5, 1.0 - UV.y * 2.0);
	float d = bubble(p);
	vec3 color = mix(edge, paper, inside(d + 0.07));

	vec2 q = p - vec2(-foods * 0.5, 0.14);
	float ring = abs(length(q) - 0.53) - 0.105;
	float turn = fract(atan(q.x, q.y) / 6.2831853 + 1.0);  // 0 at the top, clockwise
	vec3 level = left > 0.5 ? mix(half_way, plenty, left * 2.0 - 1.0) : mix(almost_out, half_way, left * 2.0);
	float eyes = length(vec2(abs(q.x) - 0.15, q.y - 0.1)) - 0.055;
	float curve = q.y + 0.13 - smile * (q.x * q.x * 5.0 - 0.06);
	float mouth = max(abs(curve) - 0.035, abs(q.x) - 0.17);
	float dots = length(vec2(q.x - 0.34 * clamp(round(q.x / 0.34), -1.0, 1.0), q.y)) - 0.115;
	if (thinks) {
		color = mix(color, edge, inside(dots));
	} else {
		color = mix(color, turn < left ? level : track, inside(ring));
		color = mix(color, edge, inside(min(eyes, mouth)));
	}

	ALBEDO = color;
	ALPHA = inside(d);
}
