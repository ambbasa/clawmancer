shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform float color_gamma : hint_range(0.4, 1.5) = 0.60;
uniform float color_boost : hint_range(0.8, 2.0) = 1.48;
uniform float self_illumination : hint_range(0.0, 0.6) = 0.36;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = clamp(dot(n, v), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 2.6);

	vec3 base = clamp(pow(max(COLOR.rgb, vec3(0.0)), vec3(color_gamma)) * color_boost, 0.0, 1.0);
	// Warm cream-marble upward bounce + studio showcase wrap lighting so rolled figurines never look muddy
	float bounce = clamp(0.68 + 0.32 * n.y, 0.48, 1.0);
	ALBEDO = base;
	ROUGHNESS = 0.32;
	METALLIC = 0.04;
	EMISSION = base * (self_illumination * bounce + rim * 0.14) + vec3(0.05, 0.04, 0.025) * rim;
}
