shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "look.gdshaderinc"
// One strand of the stream. It turns orange when no notch is open for it.
uniform vec3 shade : source_color = vec3(0.88, 0.97, 1.0);
uniform float dusk = 0.0;
void fragment() {
	float n = noise(vec2(UV.y * 7.0 - TIME * 1.6, UV.x * 2.0));
	float side = abs(UV.x - 0.5) * 2.0;
	if (side > 0.55 + 0.45 * n) { discard; }
	ALBEDO = mix(shade, vec3(1.0), smoothstep(0.6, 0.75, n) * 0.5) * mix(vec3(1.0), vec3(0.34, 0.38, 0.62), dusk);
}
