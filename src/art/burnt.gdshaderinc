// What fire leaves on food: its colours almost gone, soft black patches, a little ash on top.

float burnt_hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float burnt_noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(burnt_hash(cell), burnt_hash(cell + vec3(1, 0, 0)), f.x), mix(burnt_hash(cell + vec3(0, 1, 0)), burnt_hash(cell + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(burnt_hash(cell + vec3(0, 0, 1)), burnt_hash(cell + vec3(1, 0, 1)), f.x), mix(burnt_hash(cell + vec3(0, 1, 1)), burnt_hash(cell + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// `place`: on the food, in metres. `up`: 1 = facing the ceiling.
vec3 burnt_look(vec3 color, vec3 place, float up) {
	float light = dot(color, vec3(0.3, 0.5, 0.2));
	vec3 brown = mix(vec3(light) * vec3(0.62, 0.4, 0.27), color * vec3(0.5, 0.4, 0.34), 0.45) * 0.62;
	float patches = burnt_noise(place * 21.0) * 0.72 + burnt_noise(place * 58.0) * 0.28;
	float coal = smoothstep(0.3, 0.62, patches);
	vec3 black = vec3(0.03, 0.025, 0.024) + light * 0.075;
	float ash = smoothstep(0.62, 0.86, burnt_noise(place * 95.0 + 9.0)) * smoothstep(0.45, 0.8, patches) * smoothstep(0.2, 0.9, up);
	return mix(mix(brown, black, coal), vec3(0.17, 0.155, 0.15), ash * 0.55);
}
