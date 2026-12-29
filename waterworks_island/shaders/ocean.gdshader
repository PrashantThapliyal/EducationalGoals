shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "look.gdshaderinc"
// Clear shallows, deep teal beyond, foam where the swell meets land.

uniform sampler2D ground : filter_linear, repeat_disable;
uniform float half_size = 88.0;
uniform float dusk = 0.0;
uniform vec2 origin = vec2(0.0);
uniform float reach = 420.0;  // where the sea melts into the sky
uniform vec3 far_color = vec3(0.70, 0.88, 0.88);  // the colour of the sky at the horizon

varying vec3 at;

float swell(vec2 p) {
	return sin(p.x * 0.23 + TIME * 0.9) * 0.10 + sin(p.y * 0.31 - TIME * 0.7 + p.x * 0.12) * 0.09;
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += swell(w.xz);
	at = w;
}
void fragment() {
	vec2 uv = (at.xz - origin + half_size) / (half_size * 2.0);
	float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	float floor_y = mix(-7.0, texture(ground, uv).r, inside);
	float depth = -floor_y;
	float n = noise(at.xz * 0.22 + TIME * 0.12);
	float ripple = noise(at.xz * vec2(0.9, 1.5) + vec2(TIME * 0.5, -TIME * 0.35)) * 0.6 + noise(at.xz * 2.7 - TIME * 0.45) * 0.4;
	vec3 deep = vec3(0.05, 0.36, 0.47);
	vec3 mid = vec3(0.10, 0.58, 0.64);
	vec3 shallow = vec3(0.44, 0.86, 0.80);
	vec3 c = mix(shallow, mid, smoothstep(0.2, 2.6, depth + n * 0.6));
	c = mix(c, deep, smoothstep(2.6, 6.8, depth + n));
	c += (ripple - 0.5) * 0.09;
	float far = distance(at.xz, CAMERA_POSITION_WORLD.xz);
	float glint = smoothstep(0.74, 0.80, ripple) * smoothstep(150.0, 20.0, far);
	c += glint * 0.14 * (1.0 - dusk);
	float wave = sin(depth * 4.6 + TIME * 1.3 + n * 5.0) * 0.5 + 0.5;
	float foam = smoothstep(0.42, 0.05, depth + (ripple - 0.5) * 0.35) + smoothstep(0.8, 0.95, wave) * smoothstep(1.5, 0.3, depth) * 0.6;
	c = mix(c, vec3(0.97, 1.0, 0.96), clamp(foam, 0.0, 1.0) * 0.9);
	vec3 v = normalize(CAMERA_POSITION_WORLD - at);
	c = mix(c, c * vec3(0.42, 0.36, 0.60), dusk);
	c = mix(c, far_color, pow(1.0 - clamp(v.y, 0.0, 1.0), 4.0) * 0.5);
	c = mix(c, far_color, smoothstep(reach * 0.3, reach * 0.92, far));
	ALBEDO = c;
}
