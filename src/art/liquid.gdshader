shader_type spatial;
// The surface of water or oil: slow pale lines when calm, round bubbles that
// swell and pop when it boils.
render_mode specular_disabled;

uniform vec4 color : source_color;
uniform vec4 light : source_color;
uniform float boil = 0.0; // 0 = calm, 1 = boiling
uniform float cells = 9.0; // per metre
uniform bool is_round = false;
uniform float nearer = 1.0; // less than 1 in the cook's own hands, see hold_near() in materials.gd

varying vec2 place;

vec2 hash(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5);
}

// Distances to the closest and the second closest moving point.
vec2 nearest(vec2 p, float t) {
	vec2 cell = floor(p);
	vec2 inside = fract(p);
	vec2 best = vec2(8.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 at = vec2(float(x), float(y));
			float d = length(at + 0.5 + 0.4 * sin(t + 6.28 * hash(cell + at)) - inside);
			best = d < best.x ? vec2(d, best.x) : vec2(best.x, min(best.y, d));
		}
	}
	return best;
}

void vertex() {
	Z_CLIP_SCALE = nearer;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y += (0.0015 + 0.0015 * boil) * sin(TIME * 2.0 + place.x * 21.0) * sin(TIME * 2.7 + place.y * 25.0);
}

void fragment() {
	vec2 middle = abs(UV - 0.5) * 2.0;
	float edge = is_round ? length(middle) : max(middle.x, middle.y);
	if (is_round && edge > 1.0) {
		discard;
	}
	vec2 calm = nearest(place * cells, TIME * 0.8);
	float lines = 1.0 - smoothstep(0.02, 0.1, calm.y - calm.x);
	vec2 hot = nearest(place * cells * 2.0, TIME * 2.0);
	float bubbles = smoothstep(0.42, 0.34, hot.x) * (0.55 + 0.45 * smoothstep(0.2, 0.32, hot.x));
	float shine = mix(lines * 0.4, bubbles * 0.3, boil);
	ALBEDO = mix(color.rgb, light.rgb, shine) * mix(1.0, 0.78, smoothstep(0.75, 1.0, edge));
	ALPHA = mix(color.a, 1.0, shine);
	ROUGHNESS = 1.0;
}
