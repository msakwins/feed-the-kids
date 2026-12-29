shader_type spatial;
// The walls of the kitchen: tiles up to the height of the cooks' shoulders, a thin row that ends them, then paint.
render_mode diffuse_lambert, specular_disabled;

uniform int kind = 0; // of tiles: 0 = squares of two colours, 1 = bricks, 2 = small tiles where four big ones meet
uniform vec3 paint : source_color;
uniform vec3 one : source_color;
uniform vec3 two : source_color;
uniform vec3 joint : source_color;

const float HIGH = 1.575;
const vec2 MIDDLE = vec2(-4.0, 1.0); // of the kitchen: the other side of its walls is in other rooms, and stays plain
const vec3 PLAIN = vec3(0.234, 0.462, 0.638);

varying vec3 at;
varying vec3 way;

float chance(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec2 p = vec2(abs(way.x) > abs(way.z) ? at.z : at.x, at.y);
	float px = fwidth(p.x) + fwidth(p.y);
	vec2 size = kind == 1 ? vec2(0.35, 0.15) : vec2(0.225);
	vec2 q = p / size;
	vec3 c = one;
	if (kind == 1) {
		q.x += 0.5 * mod(floor(q.y), 2.0);
		c = mix(one, two, chance(floor(q)));
	} else if (kind == 0) {
		c = mix(one, two, mod(floor(q.x) + floor(q.y), 2.0));
	}
	vec2 k = min(fract(q), 1.0 - fract(q));
	c = mix(joint, c, smoothstep(0.003 - px * 0.3, 0.006 + px * 0.6, min(k.x * size.x, k.y * size.y)));
	if (kind == 2) {
		float odd = mod(floor(q.x + 0.5) + floor(q.y + 0.5), 2.0);
		c = mix(c, two, (1.0 - smoothstep(0.2 - px, 0.2 + px, k.x + k.y)) * odd);
	}
	float over = p.y - HIGH;
	c = mix(c, joint, smoothstep(-0.002, 0.002, over));
	c = mix(c, paint, smoothstep(0.028, 0.032, over));
	c = dot(way.xz, MIDDLE - at.xz) < 0.0 ? PLAIN : c;
	ALBEDO = abs(way.y) > 0.7 ? paint : c;
	ROUGHNESS = 1.0;
}
