shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
#include "look.gdshaderinc"
// Running water on a ribbon. UV.x is metres from the start, UV.y runs bank to bank.

uniform float filled = 0.0;  // metres reached so far
uniform float dusk = 0.0;
uniform float speed = 2.2;
uniform float bank = 0.8;  // how much foam runs along the edges

void fragment() {
	if (UV.x > filled) { discard; }
	float side = abs(UV.y - 0.5) * 2.0;
	float n = noise(vec2(UV.x * 0.9 - TIME * speed, UV.y * 5.0));
	float m = noise(vec2(UV.x * 2.6 - TIME * speed * 1.7, UV.y * 9.0));
	vec3 c = mix(vec3(0.16, 0.66, 0.80), vec3(0.42, 0.87, 0.92), n);
	c = mix(c, vec3(0.95, 1.0, 1.0), smoothstep(0.72, 0.82, m) * 0.75);
	c = mix(c, vec3(0.93, 1.0, 0.98), smoothstep(0.78, 1.0, side + (n - 0.5) * 0.3) * bank);
	c = mix(c, vec3(1.0), smoothstep(1.2, 0.0, filled - UV.x) * 0.8);
	ALBEDO = mix(c, c * vec3(0.32, 0.36, 0.62), dusk);
}
