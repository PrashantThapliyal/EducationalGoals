shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "look.gdshaderinc"
// Turquoise shallows falling to deep blue, moving caustics on the shallow floor, foam where the swell meets land.
// Depth comes from the map of the land, so nothing has to be read back from the screen and browsers draw it too.

uniform sampler2D ground : filter_linear, repeat_disable;
uniform float half_size = 88.0;
uniform float dusk = 0.0;
uniform vec2 origin = vec2(0.0);
uniform float reach = 420.0;  // where the sea melts into the sky
uniform float haze = 0.0;     // the same density as the fog on land
uniform vec3 far_color = vec3(0.97, 0.89, 0.72);  // the colour of the sky at the horizon

uniform float clock = 0.0;        // the swell's own time, so the boat can ride it
uniform mat4 boat = mat4(0.0);    // from the world to the boat; all zeros where there is none

varying vec3 at;
varying float rise;

float swell(vec2 p) {
	return sin(p.x * 0.23 + clock * 0.9) * 0.10 + sin(p.y * 0.31 - clock * 0.7 + p.x * 0.12) * 0.09;
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	rise = swell(w.xz);
	VERTEX.y += rise;
	at = w;
}

vec3 hash3(vec2 p) {
	return fract(sin(vec3(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)), dot(p, vec2(419.2, 371.9)))) * 43758.5453);
}
// Voronoise (Inigo Quilez): between cell noise and smooth noise. The cell points circle, so the pattern swims.
float voronoise(vec2 p, float jitter, float smooth_) {
	float k = 1.0 + 63.0 * pow(1.0 - smooth_, 6.0);
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 a = vec2(0.0);
	for (int y = -1; y <= 2; y++) {
		for (int x = -1; x <= 2; x++) {
			vec2 g = vec2(float(x), float(y));
			vec3 o = hash3(i + g);
			o.xy = (0.5 + 0.5 * sin(TIME * 0.9 + 6.283 * o.xy)) * jitter;
			float w = pow(1.0 - smoothstep(0.0, 1.414, length(g - f + o.xy)), k);
			a += vec2(o.z * w, w);
		}
	}
	return a.x / max(a.y, 0.0001);
}
// Bright threads where the noise crosses its middle value.
float caustics(vec2 p) {
	float n = voronoise(p, 1.0, 0.62);
	return smoothstep(0.17, 0.05, abs(fract(n * 2.0) - 0.5));
}

// Inside the hull, whose shape is the one in assets/source/boat.gd.
bool aboard(vec3 p) {
	float t = (p.z + 1.9) / 4.15;
	if (t < 0.01 || t > 0.99) {
		return false;
	}
	float wide = 0.86 * pow(sin((0.16 + t * 0.84) * PI), 0.62);
	float top = 0.52 + 0.55 * pow(max(0.0, t - 0.5) * 2.0, 2.0) + 0.16 * pow(max(0.0, 0.35 - t) * 2.8, 2.0);
	float keel = -0.32 + 0.3 * pow(abs(t - 0.42) * 1.7, 3.0);
	float down = (top - p.y) / (top - keel);
	float side = down < 0.45 ? mix(1.0, 0.86, down / 0.45) : (down < 0.85 ? mix(0.86, 0.5, (down - 0.45) / 0.4) : mix(0.5, 0.0, (down - 0.85) / 0.15));
	return down < 1.0 && abs(p.x) < wide * side * 0.96;
}

void fragment() {
	if (boat[3][3] > 0.5 && aboard((boat * vec4(at.x, at.y + rise, at.z, 1.0)).xyz)) {
		discard;  // no sea inside the boat
	}
	vec2 uv = (at.xz - origin + half_size) / (half_size * 2.0);
	float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	float floor_y = mix(-7.0, texture(ground, uv).r, inside);
	float depth = rise - floor_y;
	float far = distance(at.xz, CAMERA_POSITION_WORLD.xz);
	float n = noise(at.xz * 0.22 + TIME * 0.12);
	float ripple = noise(at.xz * vec2(0.9, 1.5) + vec2(TIME * 0.5, -TIME * 0.35)) * 0.6 + noise(at.xz * 2.7 - TIME * 0.45) * 0.4;
	vec3 c = mix(vec3(0.30, 0.86, 0.74), vec3(0.04, 0.56, 0.62), smoothstep(0.1, 2.4, depth + n * 0.5));
	c = mix(c, vec3(0.015, 0.21, 0.43), smoothstep(2.0, 6.8, depth + n * 0.8));
	c += (ripple - 0.5) * 0.06;
	float near_ = smoothstep(75.0, 25.0, far) * smoothstep(4.2, 1.0, depth) * step(0.0, depth);
	if (near_ > 0.01) {
		c += vec3(0.75, 0.95, 0.70) * caustics(at.xz * 1.1 + (n - 0.5) * 0.8) * near_ * 0.26 * (1.0 - dusk * 0.7);
	}
	c += smoothstep(0.74, 0.78, ripple) * smoothstep(110.0, 15.0, far) * 0.11 * (1.0 - dusk);
	// contact foam hugs the waterline as the swell moves it; thinner lines run in behind it
	float edge = depth + (ripple - 0.5) * 0.22;
	float foam = smoothstep(0.17, 0.12, edge);
	float wave = sin(depth * 5.0 + TIME * 1.3 + n * 5.0) * 0.5 + 0.5;
	foam = max(foam, smoothstep(0.90, 0.94, wave - (1.0 - ripple) * 0.08) * smoothstep(1.3, 0.4, depth) * 0.6);
	c = mix(c, vec3(0.97, 1.0, 0.96), foam * 0.92);
	vec3 v = normalize(CAMERA_POSITION_WORLD - at);
	c = mix(c, c * vec3(0.42, 0.36, 0.60), dusk);
	c = mix(c, mix(vec3(0.22, 0.58, 0.74), far_color, dusk), pow(1.0 - clamp(v.y, 0.0, 1.0), 4.0) * 0.55);  // the blue of the sky overhead
	c = mix(c, far_color, max(1.0 - exp(-far * haze * 1.4), smoothstep(reach * 0.3, reach * 0.92, far)));
	ALBEDO = c;
}
