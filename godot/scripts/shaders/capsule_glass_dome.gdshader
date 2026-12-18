shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

uniform vec4 glass_tint : source_color = vec4(0.95, 0.98, 1.0, 1.0);
uniform vec4 rim_highlight : source_color = vec4(1.0, 0.96, 0.88, 1.0);

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndotv = clamp(dot(n, v), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.8);

	// Dual crisp showcase downlight specular catchlights (left + right ceiling spotlights)
	vec3 light_l = normalize(vec3(-0.38, 0.84, 0.38));
	vec3 light_r = normalize(vec3(0.46, 0.80, 0.36));
	float spec_l = pow(clamp(dot(n, normalize(light_l + v)), 0.0, 1.0), 86.0);
	float spec_r = pow(clamp(dot(n, normalize(light_r + v)), 0.0, 1.0), 64.0);
	float spec = clamp(spec_l * 1.05 + spec_r * 0.72, 0.0, 1.35);

	ALBEDO = mix(glass_tint.rgb, rim_highlight.rgb, fresnel * 0.74);
	ROUGHNESS = 0.03;
	METALLIC = 0.06;
	EMISSION = rim_highlight.rgb * (fresnel * 0.30 + spec * 0.92);
	ALPHA = clamp(0.045 + fresnel * 0.34 + spec * 0.58, 0.04, 0.74);
}
