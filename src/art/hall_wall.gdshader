shader_type spatial;
// The walls of the dining hall: a band up to the shoulders, or something drawn all along them.
render_mode diffuse_lambert, specular_disabled;

uniform int kind = 0; // 0 = a plain band, 1 = scallops, 2 = hills, 3 = arches, 4 = boards, 5 = a tablecloth
uniform vec3 base : source_color;
uniform vec3 band : source_color;
uniform vec3 more : source_color;
uniform bool everywhere = false; // in another room

const vec2 MIDDLE = vec2(-4.0, -7.5); // of the hall: the other side of its walls stays plain
const float SKIRT = 0.1;
const float SHOULDERS = 1.12;

varying vec3 at;
varying vec3 way;

float chance(float n) {
	return fract(sin(n * 12.99) * 43758.5);
}

float inside(float d, float px) {
	return smoothstep(px * 0.5, -px * 0.5, d);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = MODEL_NORMAL_MATRIX * NORMAL;
}

vec3 scallops(vec2 p, float px) {
	const float ROUND = 0.2;
	const float HIGH = 1.04;
	float x = (fract(p.x / (2.0 * ROUND)) - 0.5) * 2.0 * ROUND;
	float d = p.y < HIGH ? -1.0 : length(vec2(x, p.y - HIGH)) - ROUND;
	return mix(mix(base, more, inside(d - 0.045, px)), band, inside(d, px));
}

vec3 hills(vec2 p, float px) {
	float back = 1.5 + 0.2 * sin(p.x * 0.95 + 0.6) + 0.07 * sin(p.x * 2.1);
	float between = 1.2 + 0.17 * sin(p.x * 1.25 + 2.4) + 0.05 * sin(p.x * 2.7 + 1.0);
	float front = 0.8 + 0.13 * sin(p.x * 1.6 + 4.2);
	vec3 c = mix(base, mix(base, band, 0.32), inside(p.y - back, px));
	c = mix(c, mix(base, band, 0.64), inside(p.y - between, px));
	c = mix(c, band, inside(p.y - front, px));
	vec2 q = vec2(mod(p.x, 3.7) - 1.6, p.y - 2.3 - 0.18 * sin(floor(p.x / 3.7) * 2.0));
	float cloud = min(min(length(q) - 0.15, length(q - vec2(0.2, -0.03)) - 0.11), length(q + vec2(0.19, 0.04)) - 0.1);
	return mix(c, more, inside(max(cloud, -(q.y + 0.1)), px));
}

vec3 arches(vec2 p, float px) {
	const float WIDE = 1.3;
	const float HIGH = 1.25;
	float x = abs(fract(p.x / WIDE) - 0.5) * WIDE;
	float d = p.y < HIGH ? x : length(vec2(x, p.y - HIGH));
	return mix(mix(mix(base, more, inside(d - 0.56, px)), base, inside(d - 0.45, px)), band, inside(d - 0.38, px));
}

vec3 boards(vec2 p, float px) {
	const float WIDE = 0.17;
	float x = fract(p.x / WIDE);
	vec3 c = band * (0.965 + 0.07 * chance(floor(p.x / WIDE)));
	c = mix(c * 0.82, c, smoothstep(0.002, 0.007 + px, min(x, 1.0 - x) * WIDE));
	c = p.y > 1.04 ? more : c;
	return mix(c, more * 0.84, inside(abs(p.y - 1.036) - 0.005, px));
}

vec3 tablecloth(vec2 p, float px) {
	const float WIDE = 0.14;
	float soft = px / WIDE * 0.5;
	vec2 on = smoothstep(vec2(0.25 - soft), vec2(0.25 + soft), abs(fract(p / WIDE * 0.5) - 0.5));
	return p.y > 1.07 ? band : mix(more, band, (on.x + on.y) * 0.5);
}

void fragment() {
	vec2 p = vec2(abs(way.x) > abs(way.z) ? at.z : at.x, at.y);
	float px = fwidth(p.x) + fwidth(p.y);
	vec3 c = base;
	if (way.y > 0.5) { // the edge of the skirting
		c = band * 0.85;
	} else if (everywhere || dot(way.xz, MIDDLE - at.xz) > 0.0) {
		if (kind == 0) {
			c = mix(base, band, inside(p.y - 1.0, px));
		} else if (kind == 1) {
			c = scallops(p, px);
		} else if (kind == 2) {
			c = hills(p, px);
		} else if (kind == 3) {
			c = arches(p, px);
		} else if (p.y < SHOULDERS) {
			c = kind == 4 ? boards(p, px) : tablecloth(p, px);
		}
		c = p.y < SKIRT ? band * 0.85 : c;
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
