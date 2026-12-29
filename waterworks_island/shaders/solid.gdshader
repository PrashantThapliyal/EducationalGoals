shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "look.gdshaderinc"
// Everything built or carved. Colour comes from the mesh; its alpha marks parts that glow at dusk.

uniform float glow = 0.0;
uniform float rim = 0.16;

varying float lamp;

void vertex() { lamp = 1.0 - COLOR.a; }

void fragment() {
	vec3 c = COLOR.rgb;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c;
	EMISSION = c * edge * rim + c * lamp * glow * 2.2;
	ROUGHNESS = 1.0;
}
#include "light3d.gdshaderinc"
