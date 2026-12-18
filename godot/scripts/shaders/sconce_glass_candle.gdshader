shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform float shade_y_min = 2.05;
uniform float shade_y_max = 2.40;
uniform vec4 core_color : source_color = vec4(1.0, 0.72, 0.26, 1.0);
uniform vec4 mid_color : source_color = vec4(0.90, 0.54, 0.16, 1.0);
uniform vec4 rim_color : source_color = vec4(0.76, 0.58, 0.36, 1.0);

varying float v_model_y;

void vertex() {
	v_model_y = VERTEX.y;
}

void fragment() {
	float t = clamp((v_model_y - shade_y_min) / max(0.05, shade_y_max - shade_y_min), 0.0, 1.0);
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = clamp(dot(n, v), 0.0, 1.0);

	// Warm honey-amber frosted candle glass with organic flicker and zero white blowout
	float flicker = 0.96 + 0.04 * sin(TIME * 4.3 + v_model_y * 2.0) * sin(TIME * 2.1);
	float core_band = exp(-pow((t - 0.30) / 0.28, 2.0)) * (0.55 + 0.45 * pow(ndv, 1.35));
	float top_fade = smoothstep(0.46, 0.96, t);
	vec3 base = mix(mid_color.rgb, rim_color.rgb, top_fade);
	base = mix(base, core_color.rgb, clamp(core_band * 0.88, 0.0, 1.0));

	float edge_darken = mix(0.70, 0.96, smoothstep(0.05, 0.65, ndv));
	ALBEDO = base * edge_darken;
	ROUGHNESS = 0.38;
	METALLIC = 0.0;
	EMISSION = mix(mid_color.rgb * 0.24, core_color.rgb * 0.58, clamp(core_band, 0.0, 1.0)) * (1.0 - top_fade * 0.55) * flicker;
}
