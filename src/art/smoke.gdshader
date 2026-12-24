shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Dark round puffs that rise from a fire.
#include "res://src/art/fire_shapes.gdshaderinc"

const float LOW = 0.72;
const int PUFFS = 9;

float scene(vec3 p) {
	float d = 9.0;
	for (int i = 0; i < PUFFS; i++) {
		float age = fract(float(i) / float(PUFFS) + TIME * 0.16);
		float k = float(i) * 2.4 + 1.0;
		vec3 middle = vec3(sin(k) * 0.2 * (0.5 + 0.6 * age), LOW + age * 0.75, cos(k * 1.3) * 0.1 - 0.12);
		float r = 0.12 * smoothstep(0.0, 0.25, age) * (1.0 - smoothstep(0.55, 1.0, age));
		d = join(d, ball(p, middle, r), 0.05);
	}
	return d;
}

#include "res://src/art/fire_march.gdshaderinc"

void fragment() {
	vec3 p;
	vec3 n;
	float covered = march(eye, at, p, n);
	if (covered < 0.01) {
		discard;
	}
	vec3 lit_by_fire = vec3(0.35, 0.12, 0.02) * clamp(-n.y, 0.0, 1.0) * (1.0 - smoothstep(LOW, LOW + 0.35, p.y));
	ALBEDO = mix(vec3(0.20, 0.17, 0.21), vec3(0.42, 0.38, 0.42), clamp(n.y * 0.5 + 0.5, 0.0, 1.0)) + lit_by_fire;
	ALPHA = covered;
}
