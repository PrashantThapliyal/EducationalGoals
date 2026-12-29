void light() {
	float n = dot(NORMAL, LIGHT);
	float k = smoothstep(-0.12, 0.72, n) * ATTENUATION;
	DIFFUSE_LIGHT += k * LIGHT_COLOR / PI;
}
