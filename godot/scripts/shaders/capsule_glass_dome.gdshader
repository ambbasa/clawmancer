shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

uniform vec4 glass_tint : source_color = vec4(0.94, 0.97, 1.0, 1.0);
uniform vec4 rim_highlight : source_color = vec4(1.0, 0.96, 0.86, 1.0);

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndotv = clamp(dot(n, v), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.9);

	// Crisp top-right studio showcase specular spot
	vec3 light_dir = normalize(vec3(0.45, 0.82, 0.35));
	vec3 half_v = normalize(light_dir + v);
	float spec = pow(clamp(dot(n, half_v), 0.0, 1.0), 72.0);

	ALBEDO = mix(glass_tint.rgb, rim_highlight.rgb, fresnel * 0.72);
	ROUGHNESS = 0.035;
	METALLIC = 0.08;
	EMISSION = rim_highlight.rgb * (fresnel * 0.34 + spec * 0.90);
	ALPHA = clamp(0.055 + fresnel * 0.38 + spec * 0.62, 0.05, 0.76);
}
