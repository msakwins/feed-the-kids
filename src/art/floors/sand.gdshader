shader_type spatial;
// Sand with pebbles, and grass along the edges.
render_mode diffuse_lambert, specular_disabled;

#include "res://src/art/floors/floor.gdshaderinc"

uniform vec4 yard = vec4(-7.6, -30.4, 14.8, -12.3); // from x, z to x, z

float rim(vec2 p) {
	vec2 d = min(p - yard.xy, yard.zw - p);
	return min(d.x, d.y);
}

void fragment() {
	vec2 p = at.xz;
	float px = fwidth(p.x) + fwidth(p.y);
	vec3 c;
	c = mix(vec3(0.82, 0.71, 0.57), vec3(0.89, 0.79, 0.65), smoothstep(0.35, 0.65, cloudy(p * 0.45)));
	c *= 0.985 + 0.03 * sin((p.y + 0.6 * cloudy(p * 0.8)) * 16.0) * (1.0 - smoothstep(0.02, 0.08, px)) * smoothstep(0.45, 0.6, cloudy(p * 0.3 + 9.0));
	vec2 q = p * 3.4; vec2 i = floor(q); for (float x = -1.0; x <= 1.0; x += 1.0) for (float y = -1.0; y <= 1.0; y += 1.0) { vec2 id = i + vec2(x, y); if (chance(id + 3.0) < 0.74) continue; vec2 r = chances(id); vec2 v = (q - id - 0.15 - 0.7 * r) * vec2(1.0, 1.3); float rr = 0.06 + 0.1 * r.y; float d = length(v) - rr; c = mix(c, c * 0.86, 1.0 - smoothstep(0.0, 0.05, length(v - vec2(0.02, 0.035)) - rr)); c = mix(c, mix(vec3(0.80, 0.74, 0.66), vec3(0.95, 0.91, 0.84), r.x), 1.0 - smoothstep(-px * 2.0, px * 2.0 + 0.01, d)); }
	float e = rim(p) - 0.55 - 0.75 * cloudy(p * 0.9) - 0.1 * wave(p * 9.0); float tuft = 0.0; 
	vec3 gr = mix(vec3(0.53, 0.68, 0.43), vec3(0.62, 0.75, 0.49), cloudy(p * 3.0)); c = mix(c, c * 0.88, 1.0 - smoothstep(0.0, 0.09, e)); c = mix(c, gr, max(1.0 - smoothstep(-px, px, e), tuft));
	ALBEDO = finished(c, p);
	ROUGHNESS = 1.0;
}
