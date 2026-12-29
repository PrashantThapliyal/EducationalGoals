shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "look.gdshaderinc"
// Ploughed soil: pale and cracked when dry, dark when watered.
uniform float wet = 1.0;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float m = noise(at.xz * 2.3) * 0.6 + noise(at.xz * 6.0) * 0.4;
	vec3 c = mix(vec3(0.70, 0.54, 0.37), vec3(0.25, 0.155, 0.10), wet);
	c *= 0.86 + 0.28 * step(0.5, fract(at.x * 1.09 + (m - 0.5) * 0.25));
	vec2 q = at.xz * 1.3 + vec2(noise(at.xz * 1.9), noise(at.zx * 1.9 + 7.0)) * 0.9;
	vec2 plate = abs(fract(q + 0.5 * step(1.0, mod(q.yx, 2.0))) - 0.5);
	c *= 1.0 - 0.5 * smoothstep(0.44, 0.48, max(plate.x, plate.y)) * smoothstep(0.35, 0.0, wet);
	ALBEDO = c;
	HEMISPHERE
	ROUGHNESS = 1.0;
}
#include "light3d.gdshaderinc"
