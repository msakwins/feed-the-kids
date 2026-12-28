shader_type spatial;
// Cream tiles with a small blue one where four meet.
render_mode diffuse_lambert, specular_disabled;

#include "res://src/art/floors/floor.gdshaderinc"

const float SIDE = 0.5;
const float SMALL = 0.13; // half a blue tile, for a side of 1

void fragment() {
	vec2 p = at.xz;
	vec2 q = p / SIDE;
	float px = (fwidth(p.x) + fwidth(p.y)) / SIDE;
	vec3 c = vec3(0.93, 0.89, 0.8) * (0.985 + 0.03 * chance(floor(q)));
	vec2 f = abs(fract(q) - 0.5);
	c = mix(c, c * 0.86, smoothstep(0.488 - px, 0.488 + px * 0.5, max(f.x, f.y)));
	vec2 k = 0.5 - f;
	c = mix(c, vec3(0.45, 0.68, 0.85), 1.0 - smoothstep(SMALL - px, SMALL + px, k.x + k.y));
	ALBEDO = finished(c, p);
	ROUGHNESS = 1.0;
}
