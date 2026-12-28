shader_type canvas_item;
// The sea around the island: slow swell, sun glints and a shallow shelf.

uniform vec4 deep : source_color = vec4(0.045, 0.29, 0.38, 1.0);
uniform vec4 shallow : source_color = vec4(0.16, 0.62, 0.66, 1.0);
uniform vec2 island_center = vec2(0.0, 384.0);
uniform float dusk : hint_range(0.0, 1.0) = 0.0;
varying vec2 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }

void fragment() {
	vec2 p = vec2(world.x, world.y * 2.0) / 90.0;
	float swell = noise(p + vec2(TIME * 0.15, TIME * 0.08)) * 0.6 + noise(p * 2.3 - vec2(TIME * 0.2, 0.0)) * 0.4;
	float d = length((world - island_center) / vec2(1.0, 0.52)) / 640.0;
	vec3 c = mix(shallow.rgb, deep.rgb, smoothstep(0.45, 1.25, d + swell * 0.18));
	c += (swell - 0.5) * 0.09;
	float ripple = noise(p * vec2(2.6, 11.0) + vec2(TIME * 0.4, -TIME * 0.25)) * 0.7 + swell * 0.4;
	float glint = smoothstep(0.84, 0.93, ripple);
	c += glint * vec3(0.2, 0.25, 0.22) * (1.0 - dusk);
	COLOR = vec4(c, 1.0);
}
