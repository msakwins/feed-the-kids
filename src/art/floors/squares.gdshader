shader_type spatial;
// Big squares of pale stone.
render_mode diffuse_lambert, specular_disabled;

#include "res://src/art/floors/floor.gdshaderinc"

void fragment() {
	vec2 p = at.xz;
	float px = fwidth(p.x) + fwidth(p.y);
	vec3 c;
	vec2 q = p / 1.0;
	c = mix(vec3(0.91, 0.85, 0.76), vec3(0.94, 0.885, 0.80), mod(floor(q.x) + floor(q.y), 2.0));
	vec2 inside = min(fract(q), 1.0 - fract(q));
	c = mix(c * 0.93, c, smoothstep(0.004, 0.012 + px, min(inside.x, inside.y)));
	ALBEDO = finished(c, p);
	ROUGHNESS = 1.0;
}
