shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "look.gdshaderinc"
// Trees, bushes and grass. Vertex alpha says how leafy a part is: leaves sway, and turn green near water.

uniform float sway = 0.12;
uniform float grow = 0.0;  // how much a plant shrinks while the land is dry

varying float wet;
varying float leaf;
varying float tint;
varying vec3 tone_leaf;

uniform vec3 eye = vec3(0.0, 900.0, 0.0);
uniform vec3 her = vec3(0.0, 900.0, 0.0);
varying vec3 world;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	wet = wet_at(root.xz);
	leaf = COLOR.a;
	vec3 a;
	vec3 b;
	vec3 c;
	tones(root.xz, a, b, c);
	tone_leaf = c;
	tint = hash(floor(root.xz * 3.0));
	VERTEX *= 1.0 - grow * (1.0 - wet);
	float lift = max(0.0, VERTEX.y);
	float gust = sin(TIME * 1.7 + root.x * 0.35 + root.z * 0.25) + 0.5 * sin(TIME * 3.9 + root.x + VERTEX.y * 1.5);
	VERTEX.x += gust * sway * leaf * min(lift, 2.5) * 0.3;
	VERTEX.z += gust * sway * leaf * min(lift, 2.5) * 0.16;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (!IN_SHADOW_PASS) {
		vec3 way = her - eye;
		float along = dot(world - eye, way) / max(dot(way, way), 0.01);
		float aside = distance(world, eye + way * clamp(along, 0.0, 1.0));
		float clear_ = max((1.0 - smoothstep(0.5, 1.5, aside)) * step(along, 0.85), 1.0 - smoothstep(1.2, 2.6, distance(world, eye)));
		if (clear_ > 0.05 + 0.9 * fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584))))) {
			discard;
		}
	}
	vec3 c = COLOR.rgb;
	float grey = dot(c, vec3(0.3, 0.6, 0.1));
	vec3 dry = tone_leaf * mix(1.12, 0.86, tint) * (0.6 + grey);
	vec3 fresh = c * mix(vec3(0.9, 0.96, 0.9), vec3(1.12, 1.05, 0.85), tint);
	c = mix(c, mix(dry, fresh, smoothstep(0.1, 0.8, wet)), step(0.05, leaf));
	ALBEDO = c;
	EMISSION = c * 0.08 * leaf;
	ROUGHNESS = 1.0;
}
#include "light3d.gdshaderinc"
