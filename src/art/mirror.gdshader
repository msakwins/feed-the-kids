shader_type spatial;
// A round mirror: its part of what the camera behind the wall sees (src/world/round_mirrors.gd).
render_mode unshaded, fog_disabled, cull_disabled;

uniform sampler2D seen : source_color, filter_linear, repeat_disable;
uniform vec4 part;  // where it is in the picture, and how much of it

void fragment() {
	vec2 from_middle = UV - 0.5;
	if (length(from_middle) > 0.5) {
		discard;
	}
	vec2 at = part.xy + vec2(1.0 - UV.x, UV.y) * part.zw;
	ALBEDO = mix(texture(seen, at).rgb, vec3(0.74, 0.86, 0.92), 0.1);
}
