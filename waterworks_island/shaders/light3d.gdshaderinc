// Two flat bands: warm sun, or the cool light of the sky (see HEMISPHERE in look.gdshaderinc).
// Define RIM (a strength) before including this to catch the sun along the edges of characters and props.
void light() {
	float n = dot(NORMAL, LIGHT);
	float k = smoothstep(0.04, 0.10, n) * ATTENUATION;
	DIFFUSE_LIGHT += k * LIGHT_COLOR / PI;
#ifdef RIM
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	DIFFUSE_LIGHT += smoothstep(0.18, 0.42, fresnel) * smoothstep(-0.35, 0.25, n) * ATTENUATION * RIM * LIGHT_COLOR / PI;
#endif
}
