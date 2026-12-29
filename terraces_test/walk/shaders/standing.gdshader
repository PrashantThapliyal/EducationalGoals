shader_type spatial;
render_mode unshaded, depth_draw_opaque;
#include "look.gdshaderinc"
// Still water: a flooded field or a spill over the path.
uniform float round_ = 0.0;
uniform float dusk = 0.0;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = noise(at.xz * 1.1 + TIME * 0.25) * 0.6 + noise(at.xz * 2.7 - TIME * 0.3) * 0.4;
	if (round_ > 0.0 && length(UV - 0.5) * 2.0 > 0.86 + (noise(at.xz * 0.9) - 0.5) * 0.35) { discard; }
	vec3 c = mix(vec3(0.13, 0.50, 0.66), vec3(0.30, 0.72, 0.82), n);
	c = mix(c, vec3(0.92, 1.0, 1.0), smoothstep(0.70, 0.76, n) * 0.6);
	ALBEDO = c * mix(vec3(1.0), vec3(0.32, 0.36, 0.62), dusk);
	ALPHA = 0.8;
}
