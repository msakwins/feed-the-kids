// Rounded 3D shapes on a flat sheet that faces the player, drawn ray by ray: what
// the fire (fire.gdshader) and its smoke (smoke.gdshader) share. Each defines
// `scene` (how far the closest shape is) and `paint`, and calls `march`.
varying vec3 eye;
varying vec3 at;

/** Turns the sheet to the player, a little in front of the shapes. */
void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 ahead = normalize(vec3(CAMERA_POSITION_WORLD.x - middle.x, 0.0, CAMERA_POSITION_WORLD.z - middle.z));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), ahead));
	vec3 corner = middle + (side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0) + ahead * 0.34) * size;
	mat4 inside = inverse(MODEL_MATRIX);
	eye = (inside * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	at = (inside * vec4(corner, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(corner, 1.0);
}

/** The closest of two, melted together where they meet. */
float join(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

float ball(vec3 p, vec3 middle, float r) {
	return length(p - middle) - r;
}
