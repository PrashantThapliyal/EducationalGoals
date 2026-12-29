// Shared by every solid thing on the island: how water greens the land, and soft painted light.

// Light from the whole sky: cool from above (the environment's ambient colour), a little warm bounce from the ground below.
#define HEMISPHERE { float up_ = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5; AO = mix(0.55, 1.0, up_); EMISSION += ALBEDO * vec3(0.16, 0.09, 0.05) * (1.0 - up_); }

uniform vec3 wells[8];  // x, z, radius reached by the water of each mended place

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float wet_at(vec2 p) {
	float w = 0.0;
	for (int i = 0; i < 8; i++) {
		w = max(w, clamp((wells[i].z - distance(p, wells[i].xy)) / 7.0, 0.0, 1.0) * step(0.01, wells[i].z));
	}
	return w;
}

// Districts: each part of the island has its own dry and watered colours.
uniform vec4 lands[5];  // x, z, radius of: spring, terraces, orchard, baths, lighthouse
void tones(vec2 p, out vec3 dry, out vec3 lush, out vec3 leaf) {
	const vec3 D[5] = vec3[5](vec3(0.57, 0.56, 0.62), vec3(0.66, 0.65, 0.45), vec3(0.79, 0.48, 0.31), vec3(0.88, 0.82, 0.70), vec3(0.68, 0.54, 0.57));
	const vec3 G[5] = vec3[5](vec3(0.27, 0.52, 0.42), vec3(0.47, 0.64, 0.30), vec3(0.55, 0.66, 0.24), vec3(0.42, 0.70, 0.48), vec3(0.37, 0.60, 0.34));
	const vec3 L[5] = vec3[5](vec3(0.47, 0.56, 0.56), vec3(0.65, 0.70, 0.54), vec3(0.86, 0.50, 0.22), vec3(0.62, 0.70, 0.58), vec3(0.64, 0.55, 0.56));
	dry = vec3(0.82, 0.62, 0.42);
	lush = vec3(0.45, 0.65, 0.29);
	leaf = vec3(0.74, 0.64, 0.38);
	for (int i = 0; i < 5; i++) {
		float k = smoothstep(1.12, 0.78, distance(p, lands[i].xy) / max(lands[i].z, 0.01));
		dry = mix(dry, D[i], k);
		lush = mix(lush, G[i], k);
		leaf = mix(leaf, L[i], k);
	}
}
