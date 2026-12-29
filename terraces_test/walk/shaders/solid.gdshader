shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "look.gdshaderinc"
// Everything built or carved. Colour comes from the mesh; its alpha marks parts that glow at dusk.

uniform float glow = 0.0;
uniform float rim = 0.9;

varying float lamp;
varying vec3 world;

void vertex() {
	lamp = 1.0 - COLOR.a;
	world = MODEL_MATRIX[3].xyz + VERTEX;
}

void fragment() {
	vec3 c = COLOR.rgb;
	ALBEDO = c;
	EMISSION = c * lamp * glow * 2.2 + c * smoothstep(0.9, 0.95, lamp) * (0.45 + 0.12 * sin(TIME * 1.6 + world.x + world.z));
	HEMISPHERE
	ROUGHNESS = 1.0;
}
#define RIM rim
#include "light3d.gdshaderinc"
