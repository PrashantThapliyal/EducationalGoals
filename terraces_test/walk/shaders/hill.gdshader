shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "look.gdshaderinc"
// Painted ground: grass, path, field soil, sand and rock.
uniform float watered = 0.0;
varying vec3 at;
varying vec3 up;
varying vec3 mark;
void vertex() { at = VERTEX; up = NORMAL; mark = COLOR.rgb; }
void fragment() {
	float n = noise(at.xz * 0.12) * 0.6 + noise(at.xz * 0.5) * 0.4;
	float m = noise(at.xz * 2.3) * 0.6 + noise(at.xz * 6.0) * 0.4;
	vec3 grass = mix(vec3(0.20, 0.42, 0.13), vec3(0.42, 0.58, 0.17), smoothstep(0.25, 0.75, n));
	grass *= 0.92 + 0.16 * smoothstep(0.42, 0.58, m);
	vec3 path = mix(vec3(0.66, 0.50, 0.32), vec3(0.78, 0.63, 0.43), smoothstep(0.35, 0.65, m));
	vec3 sand = mix(vec3(0.90, 0.78, 0.55), vec3(0.82, 0.67, 0.44), n) * (0.96 + 0.08 * m);
	vec3 soil = mix(vec3(0.62, 0.47, 0.32), vec3(0.24, 0.15, 0.10), watered) * (0.86 + 0.28 * step(0.5, fract(at.x * 1.15 + (m - 0.5) * 0.25)));
	vec3 rock = mix(vec3(0.50, 0.46, 0.42), vec3(0.38, 0.35, 0.36), m);
	vec3 c = mix(sand, grass, smoothstep(1.1, 1.5, at.y + (m - 0.5) * 0.7));
	c = mix(c, path, smoothstep(0.35, 0.6, mark.r + (m - 0.5) * 0.45) * smoothstep(0.9, 1.6, at.y));
	c = mix(c, rock, smoothstep(0.35, 0.7, mark.b + (m - 0.5) * 0.3) * 0.8);
	c = mix(c, rock, smoothstep(0.80, 0.68, up.y + (m - 0.5) * 0.1));
	c = mix(c, soil, smoothstep(0.4, 0.6, mark.g));
	ALBEDO = c * mix(1.0, 0.7, smoothstep(0.35, 0.0, at.y));
	HEMISPHERE
	ROUGHNESS = 1.0;
}
#include "light3d.gdshaderinc"
