shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.02, 0.18, 0.38, 1.0);
uniform vec4 mid_color : source_color = vec4(0.06, 0.54, 0.78, 1.0);
uniform vec4 core_color : source_color = vec4(0.28, 0.90, 1.0, 1.0);
uniform vec4 highlight_color : source_color = vec4(0.90, 0.99, 1.0, 1.0);

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndotv = clamp(dot(n, v), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.2);
	float pulse = 0.90 + 0.10 * sin(TIME * 2.4 + UV.y * 4.0);

	// Dual directional facet lighting for sharp jewel face separation
	vec3 key_dir = normalize(vec3(0.45, 0.78, 0.42));
	vec3 rim_dir = normalize(vec3(-0.65, 0.35, -0.55));
	float key_l = clamp(dot(n, key_dir), 0.0, 1.0);
	float rim_l = clamp(dot(n, rim_dir), 0.0, 1.0);
	vec3 half_v = normalize(key_dir + v);
	float spec = pow(clamp(dot(n, half_v), 0.0, 1.0), 64.0);

	// Deep sapphire shadow facets vs bright electric-cyan lit facets
	vec3 facet_col = mix(deep_color.rgb, mid_color.rgb, smoothstep(0.05, 0.55, key_l));
	facet_col = mix(facet_col, core_color.rgb, smoothstep(0.48, 0.92, key_l));
	ALBEDO = facet_col;
	ROUGHNESS = 0.07;
	METALLIC = 0.14;
	SPECULAR = 0.95;

	vec3 inner_glow = mix(deep_color.rgb, core_color.rgb, 0.25 + key_l * 0.75) * (0.20 + key_l * 0.42) * pulse;
	vec3 edge_glow = mix(core_color.rgb, highlight_color.rgb, 0.65) * (fresnel * 0.55 + rim_l * 0.24 + spec * 1.10);
	EMISSION = inner_glow + edge_glow;
}
