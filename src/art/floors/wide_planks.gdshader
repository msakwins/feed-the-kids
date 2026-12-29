shader_type spatial;
// Very wide wooden boards, their joints hardly seen.
render_mode diffuse_lambert, specular_disabled;

#include "res://src/art/floors/floor.gdshaderinc"

const vec2 BOARD = vec2(2.6, 0.46);
uniform vec3 one : source_color = vec3(0.9, 0.76, 0.58);
uniform vec3 two : source_color = vec3(0.87, 0.72, 0.54);

void fragment() {
	vec2 p = at.xz;
	float px = fwidth(p.x) + fwidth(p.y);
	vec2 q = p / BOARD;
	q.x += chance(vec2(floor(q.y), 3.0));
	vec2 f = fract(q);
	vec3 c = mix(one, two, chance(floor(q)) * 0.5);
	float edge = min(min(f.x, 1.0 - f.x) * BOARD.x, min(f.y, 1.0 - f.y) * BOARD.y);
	c = mix(c * 0.93, c, smoothstep(0.002, 0.008 + px, edge));
	ALBEDO = finished(c, p);
	ROUGHNESS = 1.0;
}
