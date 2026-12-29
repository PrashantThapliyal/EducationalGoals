shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "look.gdshaderinc"
// Sand, soil, turf and rock, chosen by height, steepness, wear and water.

varying vec3 at;
varying vec3 up;
varying float wear;
varying float wet;
varying vec3 tone_dry;
varying vec3 tone_lush;
uniform float pulse = 0.0;  // lights the edge of the green while it spreads

void vertex() {
	at = VERTEX;
	up = NORMAL;
	wear = COLOR.r;
	wet = wet_at(at.xz);
	vec3 dry;
	vec3 lush;
	vec3 leaf;
	tones(at.xz, dry, lush, leaf);
	tone_dry = dry;
	tone_lush = lush;
}

void fragment() {
	float n = noise(at.xz * 0.35) * 0.6 + noise(at.xz * 1.7) * 0.4;
	float fine = noise(at.xz * 7.0);
	vec3 sand = mix(vec3(0.95, 0.83, 0.61), vec3(0.88, 0.72, 0.48), n);
	vec3 dry = tone_dry * mix(1.08, 0.84, n);
	// dry ground has cracked into plates
	vec2 q = at.xz * 0.9 + vec2(noise(at.xz * 1.3), noise(at.zx * 1.3 + 7.0)) * 0.9;
	vec2 plate = abs(fract(q + 0.5 * step(1.0, mod(q.yx, 2.0))) - 0.5);
	dry *= 1.0 - 0.2 * smoothstep(0.455, 0.49, max(plate.x, plate.y)) * smoothstep(0.35, 0.6, noise(at.xz * 0.16 + 3.0));
	vec3 lush = tone_lush * mix(1.12, 0.80, n);
	float g = clamp(wet * 1.25 - n * 0.25, 0.0, 1.0);
	vec3 c = mix(dry, lush, g);
	c = mix(c, c * vec3(0.86, 0.9, 0.95), smoothstep(7.0, 16.0, at.y) * 0.6);
	c = mix(sand, c, smoothstep(1.35, 2.4, at.y + n * 0.8 - 0.4));
	c = mix(c, mix(mix(vec3(0.89, 0.75, 0.52), vec3(0.79, 0.62, 0.41), fine), tone_dry * 1.12, 0.42), smoothstep(0.3, 0.75, wear + (fine - 0.5) * 0.3));
	float band = sin(at.y * 3.4 + noise(at.xz * 0.3) * 5.0) * 0.5 + 0.5;
	vec3 rock = mix(vec3(0.70, 0.50, 0.39), vec3(0.51, 0.36, 0.33), band * 0.7 + noise(vec2(at.x + at.z, at.y * 2.0)) * 0.2);
	rock = mix(rock, vec3(0.80, 0.66, 0.52), smoothstep(12.0, 22.0, at.y) * 0.7);
	float steep = smoothstep(0.80, 0.68, up.y + (n - 0.5) * 0.12);
	c = mix(c, rock, steep);
	c *= 0.98 + fine * 0.035;
	c = mix(c, c * vec3(0.62, 0.66, 0.66), smoothstep(0.5, 0.05, at.y));
	ALBEDO = c / (1.0 + 0.22 * smoothstep(0.55, 0.95, c.g));  // pale sand keeps its colour in full sun
	EMISSION = vec3(0.75, 0.95, 0.45) * pulse * smoothstep(0.0, 0.12, wet) * smoothstep(0.45, 0.12, wet) * 0.55;
	HEMISPHERE
	ROUGHNESS = 1.0;
}
#include "light3d.gdshaderinc"
