shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Round puffs that roll up, from yellow to red, melting into each other.
#include "res://src/art/fire_shapes.gdshaderinc"

const int PUFFS = 13;

float scene(vec3 p) {
	float d = 9.0;
	for (int i = 0; i < PUFFS; i++) {
		float age = fract(float(i) / float(PUFFS) + TIME * 0.38);
		float k = float(i) * 2.4;
		vec3 middle = vec3(sin(k) * 0.40 * (1.0 - 0.6 * age), 0.03 + age * 0.82, cos(k * 1.7) * 0.14 * (1.0 - age) - 0.02);
		float r = 0.165 * smoothstep(-0.25, 0.12, age) * (1.0 - smoothstep(0.35, 1.05, age) * 0.86);
		d = join(d, ball(p, middle, r), 0.045);
	}
	return d;
}

#include "res://src/art/fire_march.gdshaderinc"

void fragment() {
	vec3 p;
	vec3 n;
	vec3 ray = normalize(at - eye);
	float covered = march(eye, at, p, n) * smoothstep(-0.01, 0.004, p.y);
	if (covered < 0.01) {
		discard;
	}
	// Yellow at the bottom, orange, then red at the top and along the edges.
	float cool = p.y / 0.78 + pow(1.0 - clamp(dot(n, -ray), 0.0, 1.0), 2.0) * 0.30 - 0.08;
	vec3 color = mix(vec3(1.0, 0.80, 0.24), vec3(1.0, 0.47, 0.06), smoothstep(0.05, 0.5, cool));
	ALBEDO = mix(color, vec3(0.86, 0.15, 0.03), smoothstep(0.45, 1.0, cool));
	ALPHA = covered;
}
