shader_type spatial;
// Big flat stones, a little grass between some.
render_mode diffuse_lambert, specular_disabled;

#include "res://src/art/floors/floor.gdshaderinc"

void fragment() {
	vec2 p = at.xz;
	float px = fwidth(p.x) + fwidth(p.y);
	vec3 c;
	float s = 1.0; vec2 q = p * s + 0.25 * vec2(wave(p * 0.8), wave(p * 0.8 + 9.0)); vec2 i = floor(q); vec2 f = fract(q); float d1 = 9.0; vec2 m; vec2 id;
	for (float y = -1.0; y <= 1.0; y += 1.0) for (float x = -1.0; x <= 1.0; x += 1.0) { vec2 g = vec2(x, y); vec2 r = g + 0.18 + 0.64 * chances(i + g) - f; float d = dot(r, r); if (d < d1) { d1 = d; m = r; id = i + g; } }
	float e = 9.0; for (float y = -2.0; y <= 2.0; y += 1.0) for (float x = -2.0; x <= 2.0; x += 1.0) { vec2 g = id - i + vec2(x, y); vec2 r = g + 0.18 + 0.64 * chances(i + g) - f; if (dot(m - r, m - r) > 0.0001) { float d = dot(0.5 * (m + r), normalize(r - m)); float h = max(0.14 - abs(e - d), 0.0) / 0.14; e = min(e, d) - h * h * 0.035; } }
	float t = chance(id); vec3 st = mix(vec3(0.84, 0.77, 0.67), vec3(0.90, 0.84, 0.75), t); st = mix(st, vec3(0.81, 0.77, 0.73), step(0.75, chance(id + 6.0))); st *= 0.97 + 0.06 * cloudy(p * 4.0 + t * 20.0); st *= 0.93 + 0.07 * smoothstep(0.05, 0.16, e);
	float grassy = smoothstep(0.55, 0.68, cloudy(p * 0.5 + 2.0)); vec3 jo = mix(vec3(0.74, 0.65, 0.53), vec3(0.62, 0.70, 0.50), grassy);
	c = mix(jo, st, smoothstep(0.045, 0.06 + px * s, e - 0.02 * wave(p * 14.0) * grassy));
	ALBEDO = finished(c, p);
	ROUGHNESS = 1.0;
}
