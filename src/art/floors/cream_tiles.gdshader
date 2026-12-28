shader_type spatial;
// Big cream tiles.
render_mode diffuse_lambert, specular_disabled;

#include "res://src/art/floors/floor.gdshaderinc"

const float SIDE = 0.5;

void fragment() {
	vec2 p = at.xz;
	vec2 q = p / SIDE;
	float px = (fwidth(p.x) + fwidth(p.y)) / SIDE;
	vec3 c = vec3(0.93, 0.88, 0.78) * (0.985 + 0.03 * chance(floor(q)));
	vec2 f = abs(fract(q) - 0.5);
	c = mix(c, vec3(0.78, 0.72, 0.62), smoothstep(0.488 - px, 0.488 + px * 0.5, max(f.x, f.y)));
	ALBEDO = finished(c, p);
	ROUGHNESS = 1.0;
}
