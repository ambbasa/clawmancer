shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.06, 0.22, 0.36, 1.0);
uniform vec4 mid_color : source_color = vec4(0.14, 0.56, 0.68, 1.0);
uniform vec4 core_color : source_color = vec4(0.86, 0.76, 0.46, 1.0);
uniform vec4 highlight_color : source_color = vec4(1.0, 0.96, 0.82, 1.0);

void fragment() {
	// Crisp flat crystal facets blended subtly with smooth normal so every prism edge catches light
	vec3 flat_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(flat_n, NORMAL) < 0.0) {
		flat_n = -flat_n;
	}
	vec3 n = normalize(mix(NORMAL, flat_n, 0.82));
	vec3 v = normalize(VIEW);
	float ndotv = clamp(dot(n, v), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.2);
	float pulse = 0.93 + 0.07 * sin(TIME * 2.2 + UV.y * 3.5);

	vec3 key_dir = normalize(vec3(0.42, 0.76, 0.48));
	vec3 rim_dir = normalize(vec3(-0.65, 0.35, -0.50));
	float key_l = clamp(dot(n, key_dir), 0.0, 1.0);
	float rim_l = clamp(dot(n, rim_dir), 0.0, 1.0);
	vec3 half_v = normalize(key_dir + v);
	float spec = pow(clamp(dot(n, half_v), 0.0, 1.0), 84.0);

	// High-contrast faceted turquoise-to-icy-cyan jewel shading (never blows out flat white under AgX!)
	vec3 facet_col = mix(deep_color.rgb, mid_color.rgb, smoothstep(0.08, 0.58, key_l));
	facet_col = mix(facet_col, core_color.rgb, smoothstep(0.54, 0.94, key_l) * 0.85);
	ALBEDO = facet_col;
	ROUGHNESS = 0.10;
	METALLIC = 0.12;
	SPECULAR = 1.0;

	vec3 inner_rad = mix(deep_color.rgb, mid_color.rgb, 0.35 + key_l * 0.65) * (0.24 + key_l * 0.52) * pulse;
	vec3 edge_rad = mix(core_color.rgb, highlight_color.rgb, 0.65) * (fresnel * 0.56 + rim_l * 0.22 + spec * 0.85);
	EMISSION = (inner_rad + edge_rad) * 0.92;
}
