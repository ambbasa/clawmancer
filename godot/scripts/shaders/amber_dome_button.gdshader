shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform vec4 core_color : source_color = vec4(1.0, 0.84, 0.36, 1.0);
uniform vec4 mid_color : source_color = vec4(0.92, 0.52, 0.08, 1.0);
uniform vec4 rim_color : source_color = vec4(0.50, 0.20, 0.03, 1.0);
uniform float glow_boost : hint_range(0.2, 2.5) = 0.85;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = clamp(dot(n, v), 0.0, 1.0);

	// Rich translucent honey-amber arcade dome gradient (warm gold core -> deep amber shoulder -> caramel rim)
	float center_hot = pow(ndv, 2.1);
	float mid_band = smoothstep(0.06, 0.78, ndv);
	vec3 col = mix(rim_color.rgb, mid_color.rgb, mid_band);
	col = mix(col, core_color.rgb, center_hot * 0.82);

	// Crisp glossy curved polycarbonate dome specular catchlight
	vec3 light_dir = normalize(vec3(0.32, 0.86, 0.42));
	float spec = pow(clamp(dot(n, normalize(light_dir + v)), 0.0, 1.0), 110.0);

	ALBEDO = col;
	ROUGHNESS = 0.07;
	METALLIC = 0.04;
	EMISSION = mix(mid_color.rgb * 0.28, core_color.rgb * 0.72, center_hot) * glow_boost + vec3(1.0, 0.94, 0.78) * spec * 0.55;
}
