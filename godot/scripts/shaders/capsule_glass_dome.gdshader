shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

uniform vec4 glass_tint : source_color = vec4(0.92, 0.96, 1.0, 1.0);
uniform vec4 rim_highlight : source_color = vec4(1.0, 0.96, 0.88, 1.0);

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndotv = clamp(dot(n, v), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.6);

	// Crisp top-right studio showcase specular spot
	vec3 light_dir = normalize(vec3(0.45, 0.82, 0.35));
	vec3 half_v = normalize(light_dir + v);
	float spec = pow(clamp(dot(n, half_v), 0.0, 1.0), 48.0);

	ALBEDO = mix(glass_tint.rgb, rim_highlight.rgb, fresnel * 0.65);
	ROUGHNESS = 0.05;
	METALLIC = 0.08;
	EMISSION = rim_highlight.rgb * (fresnel * 0.28 + spec * 0.72);
	ALPHA = clamp(0.10 + fresnel * 0.42 + spec * 0.55, 0.08, 0.78);
}
