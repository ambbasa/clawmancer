shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform vec4 core_color : source_color = vec4(1.0, 0.78, 0.24, 1.0);
uniform vec4 mid_color : source_color = vec4(0.88, 0.45, 0.05, 1.0);
uniform vec4 rim_color : source_color = vec4(0.42, 0.14, 0.02, 1.0);
uniform float glow_boost : hint_range(0.2, 2.5) = 0.80;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = clamp(dot(n, v), 0.0, 1.0);

	// Rich translucent honey-amber arcade dome with subtle alive warm pulse
	float pulse = 0.94 + 0.08 * sin(TIME * 2.2);
	float center_hot = pow(ndv, 2.3);
	float mid_band = smoothstep(0.08, 0.82, ndv);
	vec3 col = mix(rim_color.rgb, mid_color.rgb, mid_band);
	col = mix(col, core_color.rgb, center_hot * 0.78);

	// Crisp upper-left clearcoat specular catchlight + broad curved dome gloss
	vec3 light_main = normalize(vec3(-0.34, 0.84, 0.44));
	vec3 light_sec = normalize(vec3(0.42, 0.78, 0.46));
	float spec_tight = pow(clamp(dot(n, normalize(light_main + v)), 0.0, 1.0), 180.0);
	float spec_soft = pow(clamp(dot(n, normalize(light_sec + v)), 0.0, 1.0), 36.0);

	ALBEDO = col;
	ROUGHNESS = 0.06;
	METALLIC = 0.04;
	EMISSION = mix(mid_color.rgb * 0.24, core_color.rgb * 0.58, center_hot) * glow_boost * pulse
		+ vec3(1.0, 0.97, 0.90) * (spec_tight * 1.15 + spec_soft * 0.18);
}
