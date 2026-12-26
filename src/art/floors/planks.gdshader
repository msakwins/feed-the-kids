shader_type spatial;
// Wide wooden planks.
render_mode diffuse_lambert, specular_disabled;

#include "res://src/art/floors/floor.gdshaderinc"

void fragment() {
	vec2 p = at.xz;
	float px = fwidth(p.x) + fwidth(p.y);
	vec3 c;
	float row = floor(p.y / 0.42);
	float along = p.x / 2.8 + 0.5 * mod(row, 2.0);
	c = mix(vec3(0.90, 0.735, 0.53), vec3(0.92, 0.76, 0.56), mod(floor(along) + row, 2.0));
	vec2 inside = vec2(fract(along) * 2.8, fract(p.y / 0.42) * 0.42);
	float edge = min(min(inside.x, 2.8 - inside.x), min(inside.y, 0.42 - inside.y));
	c = mix(c * 0.91, c, smoothstep(0.004, 0.012 + px, edge));
	ALBEDO = finished(c, p);
	ROUGHNESS = 1.0;
}
