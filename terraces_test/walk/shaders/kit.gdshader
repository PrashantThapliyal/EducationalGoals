shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "look.gdshaderinc"
// The kits' own painted pictures under the game's two-band light. Leaves sway, part for her and thin out in front of the camera.
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0);
uniform float leafy = 0.0;
uniform float cut = 0.0;
uniform float dry = 0.0;
uniform float fades = 0.0;
uniform float part = 0.0;
uniform float rim = 0.35;
uniform vec3 eye = vec3(0.0, 900.0, 0.0);
uniform vec3 her = vec3(0.0, 900.0, 0.0);
varying vec3 world;
varying float shade;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	shade = hash(floor(root.xz * 3.0));
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float lift = max(0.0, w.y - root.y);
	float gust = sin(TIME * 1.5 + root.x * 0.3 + root.z * 0.22) + 0.5 * sin(TIME * 3.4 + root.x + w.y * 1.3);
	vec3 move = vec3(gust, 0.0, gust * 0.5) * leafy * min(lift, 3.0) * 0.035;
	move += vec3(sin(TIME * 2.4 + w.x * 3.0 + w.y * 4.0), 0.0, cos(TIME * 2.1 + w.z * 3.0)) * 0.02 * leafy * smoothstep(0.3, 1.5, lift);
	if (part > 0.0) {
		vec3 off = w - (her - vec3(0.0, 1.0, 0.0));
		move += vec3(normalize(off.xz + 0.001) * 0.35, -0.2).xzy * smoothstep(0.9, 0.2, length(off.xz)) * smoothstep(1.0, 0.0, abs(off.y)) * min(lift * 2.0, 1.0);
	}
	VERTEX += inverse(mat3(MODEL_MATRIX)) * move;
	world = w + move;
}
void fragment() {
	vec4 t = texture(paint, UV) * tint;
	if (cut > 0.0) { if (t.a < cut) { discard; } }
	if (leafy > 0.0) {
		if (!FRONT_FACING) { NORMAL = -NORMAL; }
		t.rgb *= mix(vec3(0.88, 0.94, 0.86), vec3(1.1, 1.05, 0.9), shade);
	}
	if (fades > 0.0) {
		if (!IN_SHADOW_PASS) {
			vec3 way = her - eye;
			float along = dot(world - eye, way) / max(dot(way, way), 0.01);
			float aside = distance(world, eye + way * clamp(along, 0.0, 1.0));
			float open = max((1.0 - smoothstep(0.5, 1.5, aside)) * step(along, 0.85), 1.0 - smoothstep(0.8, 2.0, distance(world, eye)));
			if (open > 0.05 + 0.9 * fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584))))) { discard; }
		}
	}
	vec3 c = t.rgb;
	c = mix(c, vec3(0.74, 0.60, 0.32) * (0.5 + dot(c, vec3(0.9))), dry);
	ALBEDO = c;
	HEMISPHERE
	ROUGHNESS = 1.0;
}
#define RIM rim
#include "light3d.gdshaderinc"
