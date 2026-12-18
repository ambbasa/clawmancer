shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

uniform vec4 glass_tint : source_color = vec4(0.92, 0.96, 1.0, 1.0);
uniform vec4 rim_highlight : source_color = vec4(1.0, 0.98, 0.93, 1.0);

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndotv = clamp(dot(n, v), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.35);
	float crisp_rim = pow(1.0 - ndotv, 4.2);

	// Crystal-clear center showing figurines sharply + glossy curved upper-left highlight crescent & pinpoint glint
	vec3 light_l = normalize(vec3(-0.44, 0.78, 0.44));
	vec3 light_r = normalize(vec3(0.46, 0.76, 0.44));
	float h_l = clamp(dot(n, normalize(light_l + v)), 0.0, 1.0);
	float h_r = clamp(dot(n, normalize(light_r + v)), 0.0, 1.0);
	float spec_broad = pow(h_l, 28.0) * 0.44 + pow(h_r, 32.0) * 0.22;
	float spec_sharp = pow(h_l, 110.0) * 1.35 + pow(h_r, 86.0) * 0.70;
	float spec = clamp(spec_broad + spec_sharp, 0.0, 1.55);

	ALBEDO = mix(glass_tint.rgb, rim_highlight.rgb, clamp(fresnel * 0.78 + spec * 0.5, 0.0, 1.0));
	ROUGHNESS = 0.02;
	METALLIC = 0.04;
	EMISSION = rim_highlight.rgb * (fresnel * 0.34 + crisp_rim * 0.46 + spec * 1.15);
	ALPHA = clamp(0.055 + fresnel * 0.40 + crisp_rim * 0.28 + spec * 0.70, 0.055, 0.85);
}
