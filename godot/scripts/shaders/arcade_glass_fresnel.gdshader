shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

uniform vec4 tint_color : source_color = vec4(0.84, 0.94, 0.91, 0.032);
uniform vec4 edge_glass_color : source_color = vec4(0.56, 0.78, 0.69, 0.48);
uniform vec4 rim_color : source_color = vec4(1.0, 0.95, 0.83, 0.40);
uniform float fresnel_power : hint_range(1.0, 8.0) = 3.0;
uniform float glare_strength : hint_range(0.0, 0.5) = 0.27;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = clamp(dot(n, v), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, fresnel_power);

	// Thick-cut plate glass subtle emerald-tinted vertical edge bevel along brass framing
	float edge_x = 1.0 - smoothstep(0.0, 0.036, min(UV.x, 1.0 - UV.x));
	float edge_y = 1.0 - smoothstep(0.0, 0.022, min(UV.y, 1.0 - UV.y));
	float glass_edge = max(edge_x, edge_y * 0.65);

	// Keep the central capsule/astrolabe zone crystal clear while showing diagonal reflection bands on upper corners
	vec2 dc = (UV - vec2(0.5, 0.44)) * vec2(1.15, 1.05);
	float outer_mask = smoothstep(0.24, 0.60, length(dc));
	float band1 = smoothstep(0.55, 0.63, UV.x * 0.72 + UV.y * 0.52) * (1.0 - smoothstep(0.67, 0.78, UV.x * 0.72 + UV.y * 0.52));
	float band2 = smoothstep(0.17, 0.23, UV.x * 0.82 - UV.y * 0.38 + 0.28) * (1.0 - smoothstep(0.26, 0.33, UV.x * 0.82 - UV.y * 0.38 + 0.28));
	float fine_sheen = smoothstep(0.75, 0.80, UV.x * 0.68 + UV.y * 0.56) * (1.0 - smoothstep(0.82, 0.87, UV.x * 0.68 + UV.y * 0.56));
	float glare = (band1 * 0.78 + band2 * 0.48 + fine_sheen * 0.52) * glare_strength * (0.22 + 0.78 * outer_mask);

	vec3 col = mix(tint_color.rgb, edge_glass_color.rgb, glass_edge * 0.90);
	col = mix(col, rim_color.rgb, clamp(fresnel * 0.84 + glare * 2.5, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = 0.03;
	METALLIC = 0.08;
	EMISSION = rim_color.rgb * (fresnel * 0.22 + glare * 1.18) + edge_glass_color.rgb * (glass_edge * 0.10);
	ALPHA = clamp(tint_color.a + fresnel * rim_color.a + glare + glass_edge * edge_glass_color.a, 0.025, 0.48);
}
