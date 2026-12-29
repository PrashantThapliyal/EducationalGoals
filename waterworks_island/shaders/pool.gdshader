shader_type spatial;
render_mode unshaded, cull_disabled;
#include "look.gdshaderinc"
// Water standing in a basin: rings spreading from the middle.
uniform float fill = 0.0;
uniform float dusk = 0.0;
uniform vec4 tint : source_color = vec4(0.0);  // alpha says how much of the colour to take
varying vec3 at;
void vertex() {
	VERTEX.y -= (1.0 - fill) * 0.55;
	at = VERTEX;
}
void fragment() {
	float r = length(at.xz);
	float ring = sin(r * 7.0 - TIME * 3.2 + noise(at.xz * 1.6) * 2.5) * 0.5 + 0.5;
	vec3 c = mix(vec3(0.20, 0.70, 0.82), vec3(0.55, 0.92, 0.94), ring * 0.55 + noise(at.xz * 2.0 + TIME * 0.4) * 0.4);
	c = mix(c, tint.rgb * (0.86 + 0.3 * ring), tint.a);
	c = mix(c, vec3(0.96, 1.0, 1.0), smoothstep(0.9, 0.98, ring) * 0.6);
	ALBEDO = mix(c, c * vec3(0.34, 0.38, 0.62), dusk);
}
