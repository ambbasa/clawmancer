shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform float color_gamma : hint_range(0.4, 1.5) = 0.68;
uniform float color_boost : hint_range(0.8, 2.0) = 1.28;
uniform float self_illumination : hint_range(0.0, 0.6) = 0.26;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = clamp(dot(n, v), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 2.6);

	vec3 base = clamp(pow(max(COLOR.rgb, vec3(0.0)), vec3(color_gamma)) * color_boost, 0.0, 1.0);
	// Warm studio bounce & gentle lift so chibi figurines inside clear glass domes stay vivid and never silhouette dark
	float bounce = clamp(0.64 + 0.36 * n.y, 0.54, 1.0);
	ALBEDO = base;
	ROUGHNESS = 0.36;
	METALLIC = 0.04;
	EMISSION = base * (self_illumination * bounce + rim * 0.11) + vec3(0.05, 0.04, 0.028) * rim;
}
