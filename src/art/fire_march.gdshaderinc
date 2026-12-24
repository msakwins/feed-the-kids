// Follows the ray of a pixel to the closest shape. Included after `scene`.
const float DEEP = 0.9;

/** Returns how much of the pixel is covered; `p`: the point that is seen, `n`: which way it faces. */
float march(vec3 from, vec3 to, out vec3 p, out vec3 n) {
	float far = length(to - from);
	vec3 ray = (to - from) / far;
	float d = max(far - 0.35, 0.0);
	float pixel = length(fwidth(to)) * 0.8;
	float near = 1.0;
	p = to;
	for (int i = 0; i < 70; i++) {
		vec3 q = from + ray * d;
		float s = scene(q);
		if (s < near) {
			near = s;
			p = q;
		}
		if (s < 0.0016 || d > far + DEEP) {
			break;
		}
		d += max(s, 0.0015);
	}
	vec2 e = vec2(0.004, 0.0);
	n = normalize(vec3(scene(p + e.xyy) - scene(p - e.xyy), scene(p + e.yxy) - scene(p - e.yxy), scene(p + e.yyx) - scene(p - e.yyx)));
	return near < 0.0016 ? 1.0 : 1.0 - smoothstep(0.0, pixel, near);
}
