shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform float color_gamma : hint_range(0.4, 1.5) = 0.74;
uniform float color_boost : hint_range(0.8, 2.0) = 1.24;
uniform float self_illumination : hint_range(0.0, 0.6) = 0.14;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = clamp(dot(n, v), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 2.8);

	vec3 base = clamp(pow(max(COLOR.rgb, vec3(0.0)), vec3(color_gamma)) * color_boost, 0.0, 1.0);
	// Balanced studio shading contrast so chibi figurines inside clear domes look crisp & vivid, never washed out
	float bounce = clamp(0.55 + 0.45 * n.y, 0.35, 1.0);
	ALBEDO = base;
	ROUGHNESS = 0.36;
	METALLIC = 0.04;
	EMISSION = base * (self_illumination * bounce + rim * 0.09) + vec3(0.04, 0.032, 0.02) * rim;
}
