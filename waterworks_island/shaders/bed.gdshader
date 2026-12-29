shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "look.gdshaderinc"
// A raised bed for digging. UV counts cells; vertex red marks dug earth, green the stone rim.

uniform float lush = 0.0;
varying vec3 tone_dry;
varying vec3 tone_lush;

void vertex() {
	vec3 dry;
	vec3 green;
	vec3 leaf;
	tones((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz, dry, green, leaf);
	tone_dry = dry;
	tone_lush = green;
}
void fragment() {
	float n = noise(UV * 2.3);
	float fine = noise(UV * 9.0);
	vec2 cell = floor(UV);
	vec3 c = mix(mix(tone_dry, vec3(0.72, 0.56, 0.40), 0.5), tone_lush * 1.08, lush) * mix(1.06, 0.92, n);
	c *= 0.95 + 0.1 * mod(cell.x + cell.y, 2.0);
	vec2 edge = abs(fract(UV) - 0.5);
	c *= 1.0 - 0.1 * smoothstep(0.46, 0.5, max(edge.x, edge.y));
	c = mix(c, mix(vec3(0.42, 0.27, 0.22), vec3(0.31, 0.19, 0.18), fine), smoothstep(0.12, 0.5, COLOR.r + (fine - 0.5) * 0.15));
	c = mix(c, vec3(0.80, 0.72, 0.60) * (0.84 + 0.24 * noise(vec2(UV.x * 3.0 + UV.y * 3.0, VERTEX.y))), step(0.5, COLOR.g));
	ALBEDO = c;
	HEMISPHERE
	ROUGHNESS = 1.0;
}
#include "light3d.gdshaderinc"
