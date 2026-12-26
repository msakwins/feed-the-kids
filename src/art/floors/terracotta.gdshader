shader_type spatial;
// Big tiles of terracotta with six sides.
render_mode diffuse_lambert, specular_disabled;

#include "res://src/art/floors/floor.gdshaderinc"

// From the middle of the tile, and which tile.
vec4 hexagon(vec2 p) {
	const vec2 s = vec2(1.0, 1.7320508);
	vec4 c = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
	vec4 h = vec4(p - c.xy * s, p - (c.zw + 0.5) * s);
	return dot(h.xy, h.xy) < dot(h.zw, h.zw) ? vec4(h.xy, c.xy) : vec4(h.zw, c.zw + 0.5);
}

void fragment() {
	vec2 p = at.xz;
	float px = fwidth(p.x) + fwidth(p.y);
	vec3 c;
	float s = 1.3;
	vec4 h = hexagon(p * s);
	vec2 a = abs(h.xy);
	float edge = 0.5 - max(dot(a, vec2(0.5, 0.8660254)), a.x);
	c = mix(vec3(0.89, 0.66, 0.52), vec3(0.91, 0.69, 0.55), floor(chance(floor(h.zw * 2.0)) * 3.0) / 2.0);
	c = mix(vec3(0.93, 0.76, 0.63), c, smoothstep(0.010, 0.022 + px * s, edge));
	ALBEDO = finished(c, p);
	ROUGHNESS = 1.0;
}
