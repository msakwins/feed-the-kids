shader_type canvas_item;
// A picture as its shadow only (dark = 1), then as itself (dark = 0).

uniform vec4 shade : source_color = vec4(0.79, 0.73, 0.69, 1.0);
uniform float dark = 1.0;

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, shade.rgb, dark);
}
