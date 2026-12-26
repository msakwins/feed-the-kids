shader_type spatial;
// The sky wherever a cook looks: lighter near the ground, with round clouds.
render_mode unshaded, cull_disabled, fog_disabled;

uniform vec3 low;
uniform vec3 high;

float chance(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float joined(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

// A cloud around the origin: how far its edge is, and its light.
vec2 cloud(vec2 q) {
	const vec3 r[6] = vec3[6](vec3(-0.95, -0.1, 0.24), vec3(-0.55, 0.08, 0.36), vec3(-0.08, 0.3, 0.46), vec3(0.42, 0.16, 0.38), vec3(0.8, -0.04, 0.28), vec3(0.1, -0.05, 0.4));
	float edge = 9.0;
	float light = 0.0;
	float all = 0.0;
	for (int i = 0; i < 6; i++) {
		vec2 v = q - r[i].xy;
		float d = length(v) - r[i].z;
		edge = joined(edge, d, 0.06);
		float near = exp(-max(d + 0.3, 0.0) * 7.0);
		light += near * dot(v / r[i].z, vec2(-0.35, 0.8));
		all += near;
	}
	return vec2(max(edge, -(q.y + 0.3)), light / all);
}

void fragment() {
	vec3 d = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
	vec2 p = vec2(atan(d.x, -d.z), asin(clamp(d.y, -1.0, 1.0)));
	vec3 c = mix(low, high, smoothstep(-0.02, 0.85, p.y));
	for (int row = 0; row < 2; row++) {
		float many = row == 0 ? 10.0 : 7.0;
		float wide = 6.2831853 / many;
		float cell = floor(p.x / wide);
		for (float o = -1.0; o <= 1.0; o += 1.0) {
			float id = mod(cell + o, many);
			vec2 r = vec2(chance(vec2(id, float(row) * 9.0 + 2.0)), chance(vec2(id, float(row) * 9.0 + 2.0) + 17.3));
			vec2 middle = vec2((cell + o + 0.3 + 0.4 * r.x) * wide, row == 0 ? 0.24 + 0.1 * r.y : 0.52 + 0.22 * r.y);
			vec2 q = (p - middle) / ((row == 0 ? 0.13 : 0.2) * (0.75 + 0.5 * chance(vec2(id, 5.0 + float(row)))));
			if (abs(q.x) < 1.3 && abs(q.y) < 0.9) {
				vec2 it = cloud(q);
				vec3 white = mix(mix(low, vec3(0.76, 0.84, 0.94), 0.7), vec3(0.98, 0.98, 0.96), smoothstep(-0.55, 0.3, it.y));
				c = mix(c, white, (1.0 - smoothstep(-0.012, 0.012, it.x)) * (row == 0 ? 0.92 : 1.0));
			}
		}
	}
	ALBEDO = c;
}
