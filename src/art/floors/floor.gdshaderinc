// What the floors to choose from share: the place on the floor in metres, and some chance.
uniform float snow = 0.0; // 1 = winter, outside
const float DIM = 0.8; // the lamps make everything lighter

varying vec3 at;

float chance(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 chances(vec2 p) {
	return vec2(chance(p), chance(p + 17.3));
}

float wave(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(chance(i), chance(i + vec2(1, 0)), f.x), mix(chance(i + vec2(0, 1)), chance(i + vec2(1, 1)), f.x), f.y);
}

float cloudy(vec2 p) {
	return wave(p) * 0.5 + wave(p * 2.1 + 3.0) * 0.3 + wave(p * 4.3 + 7.0) * 0.2;
}

vec3 finished(vec3 color, vec2 p) {
	if (snow > 0.0) {
		color = mix(color, vec3(0.94, 0.98, 1.05), snow * smoothstep(0.34, 0.42, cloudy(p * 0.5 + 40.0)));
	}
	return color * DIM;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
