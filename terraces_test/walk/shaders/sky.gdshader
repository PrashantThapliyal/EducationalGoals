shader_type sky;
uniform float dusk = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void sky() {
	float y = max(EYEDIR.y, 0.0);
	vec3 day = mix(vec3(0.97, 0.89, 0.72), vec3(0.40, 0.74, 0.82), smoothstep(0.0, 0.13, y));  // the haze colour in island.gd
	day = mix(day, vec3(0.07, 0.32, 0.66), smoothstep(0.12, 0.95, y));
	float sun = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	day += vec3(1.0, 0.72, 0.36) * (pow(sun, 7.0) * 0.22 + smoothstep(0.9985, 0.999, sun)) * smoothstep(0.0, 0.1, y);
	vec3 night = mix(vec3(0.86, 0.48, 0.46), vec3(0.10, 0.10, 0.32), pow(y, 0.45));
	vec2 p = EYEDIR.xz / (y + 0.22) * 1.6;
	float c = noise(p + 3.0) * 0.55 + noise(p * 2.3) * 0.3 + noise(p * 5.0) * 0.15;
	float cloud = smoothstep(0.52, 0.66, c) * smoothstep(0.02, 0.2, y);
	day = mix(day, mix(vec3(0.99, 0.97, 0.92), vec3(0.85, 0.90, 0.93), smoothstep(0.6, 0.8, c)), cloud * 0.85);
	night = mix(night, vec3(0.55, 0.30, 0.46), cloud * 0.6);
	night += step(0.9975, hash(floor(EYEDIR.xz / (y + 0.3) * 160.0))) * smoothstep(0.1, 0.4, y);
	COLOR = mix(day, night, dusk);
}
