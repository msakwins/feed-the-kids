shader_type spatial;
// What is seen through a window: pictures of the scenery, as far behind the wall as it would be, so that it moves as it should when a cook walks by.
render_mode unshaded, fog_disabled;

#include "res://src/art/sky.gdshaderinc"

uniform sampler2D near : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D far : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 grass : source_color;
uniform vec3 hills : source_color;
uniform float snow = 0.0;

const vec3 NEAR = vec3(24.0, 6.0, 7.0); // metres across before it repeats, metres high, metres behind the wall
const vec3 FAR = vec3(32.0, 8.0, 18.0);
const float BELOW = 0.3; // how far under the ground the pictures start

varying vec3 at;
varying vec3 out_way;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_way = -normalize((MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
}

// The picture that stands `it.z` behind the wall.
vec4 picture(sampler2D what, vec3 it, vec3 d, float ahead) {
	vec3 p = at + d * it.z / ahead;
	vec4 c = texture(what, vec2(dot(p.xz, vec2(out_way.z, -out_way.x)) / it.x, 1.0 - (p.y + BELOW) / it.y));
	c.a *= step(-BELOW * 0.9, p.y) * step(p.y, it.y - BELOW - 0.05);
	return c;
}

float flakes(vec3 d, float ahead, float deep) {
	vec3 p = at + d * deep / ahead;
	vec2 q = vec2(p.x + p.z, p.y + TIME * 0.42) / 0.42;
	vec2 cell = floor(q);
	vec2 r = vec2(chance(cell + deep), chance(cell + deep + 17.3));
	vec2 o = fract(q) - 0.5 - (r - 0.5) * 0.6 - vec2(0.1 * sin(TIME * 0.8 + r.x * 6.0), 0.0);
	return (1.0 - smoothstep(0.035, 0.055, length(o))) * step(0.35, r.y);
}

void fragment() {
	vec3 d = normalize(at - CAMERA_POSITION_WORLD);
	float ahead = max(dot(d, out_way), 0.02);
	vec3 c = sky(d);
	float turn = atan(d.x, d.z);
	float line = 0.075 + 0.03 * sin(turn * 7.0 + 1.0) + 0.018 * sin(turn * 17.0);
	c = mix(c, hills, 1.0 - smoothstep(line - 0.003, line + 0.003, d.y / length(d.xz)));
	if (d.y < 0.0) {
		vec3 ground = at - d * at.y / d.y;
		c = mix(grass, hills, clamp(dot(ground - at, out_way) / 60.0, 0.0, 0.6));
	}
	vec4 it = picture(far, FAR, d, ahead);
	c = mix(c, mix(it.rgb, low, 0.06), it.a);
	if (d.y < 0.0 && dot(d * at.y / -d.y, out_way) < FAR.z) {
		c = grass;
	}
	it = picture(near, NEAR, d, ahead);
	c = mix(c, it.rgb, it.a);
	if (snow > 0.0) {
		c = mix(c, vec3(0.97, 0.98, 1.0), max(flakes(d, ahead, 0.6), max(flakes(d, ahead, 1.5), flakes(d, ahead, 3.2))));
	}
	ALBEDO = c;
}
