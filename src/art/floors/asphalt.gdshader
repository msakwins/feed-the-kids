shader_type spatial;
// A school court: a ring around the roundabout, a patch in front of the goal.
render_mode diffuse_lambert, specular_disabled;

#include "res://src/art/floors/floor.gdshaderinc"

void fragment() {
	vec2 p = at.xz;
	float px = fwidth(p.x) + fwidth(p.y);
	vec3 c;
	c = vec3(0.70, 0.69, 0.68) * (0.93 + 0.14 * cloudy(p * 0.55)); float g = chance(floor(p * 60.0)); c *= 1.0 + 0.05 * (g - 0.5) * (1.0 - smoothstep(0.01, 0.05, px));
	float worn = 0.45 + 0.55 * smoothstep(0.32, 0.55, cloudy(p * 5.0));
	float ln = 0.035; float a = 0.0; vec2 o = p - vec2(4.8, -19.6); float r = length(o);
	a = max(a, 1.0 - smoothstep(ln, ln + px, abs(r - 2.1)));
	vec2 b = abs(p - vec2(3.6, -21.35)) - vec2(10.4, 8.2); a = max(a, 1.0 - smoothstep(ln, ln + px, abs(max(b.x, b.y))));
	float gl = length(p - vec2(13.0, -18.6)); a = max(a, (1.0 - smoothstep(ln, ln + px, abs(gl - 2.7))) * step(p.x, 14.0));
	c = mix(c, vec3(0.55, 0.68, 0.78), (1.0 - smoothstep(0.0, px, r - 2.06)) * 0.7);
	c = mix(c, vec3(0.90, 0.76, 0.48), (1.0 - smoothstep(0.0, px, gl - 2.66)) * 0.5 * step(p.x, 14.0));
	c = mix(c, vec3(0.97, 0.95, 0.89), a * worn);
	ALBEDO = finished(c, p);
	ROUGHNESS = 1.0;
}
