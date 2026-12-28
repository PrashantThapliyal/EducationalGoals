shader_type canvas_item;
render_mode blend_mix;
// Late sun from the upper left, shade at the lower right, and dusk for the ending.

uniform float dusk : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float side = clamp((1.0 - UV.x) * 0.6 + (1.0 - UV.y) * 0.6, 0.0, 1.0);
	float edge = smoothstep(0.45, 0.95, distance(UV, vec2(0.5)));
	vec4 warm = vec4(1.0, 0.72, 0.36, 0.17 * side * side);
	vec4 shade = vec4(0.14, 0.05, 0.22, 0.42 * edge);
	float a = max(warm.a, shade.a);
	vec3 c = mix(warm.rgb, shade.rgb, shade.a / max(shade.a + warm.a, 0.001));
	COLOR = mix(vec4(c, a), vec4(0.09, 0.07, 0.26, 0.44 + 0.25 * edge), dusk);
}
