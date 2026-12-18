shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

uniform vec4 tint_color : source_color = vec4(0.84, 0.94, 0.91, 0.045);
uniform vec4 edge_glass_color : source_color = vec4(0.56, 0.76, 0.68, 0.42);
uniform vec4 rim_color : source_color = vec4(1.0, 0.94, 0.80, 0.34);
uniform float fresnel_power : hint_range(1.0, 8.0) = 3.4;
uniform float glare_strength : hint_range(0.0, 0.5) = 0.13;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = clamp(dot(n, v), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, fresnel_power);

	// Subtle thick-cut plate glass green-tinted vertical edge bevel (matches concept art showcase glass)
	float edge_x = 1.0 - smoothstep(0.0, 0.032, min(UV.x, 1.0 - UV.x));
	float edge_y = 1.0 - smoothstep(0.0, 0.022, min(UV.y, 1.0 - UV.y));
	float glass_edge = max(edge_x, edge_y * 0.65);

	// Soft dual warm overhead downlight & room diagonal reflection bands
	float band1 = smoothstep(0.58, 0.68, UV.x * 0.72 + UV.y * 0.52) * (1.0 - smoothstep(0.70, 0.82, UV.x * 0.72 + UV.y * 0.52));
	float band2 = smoothstep(0.22, 0.28, UV.x * 0.85 - UV.y * 0.35 + 0.25) * (1.0 - smoothstep(0.30, 0.37, UV.x * 0.85 - UV.y * 0.35 + 0.25));
	float glare = (band1 * 0.75 + band2 * 0.35) * glare_strength;

	vec3 col = mix(tint_color.rgb, edge_glass_color.rgb, glass_edge * 0.85);
	col = mix(col, rim_color.rgb, clamp(fresnel * 0.8 + glare * 2.2, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = 0.04;
	METALLIC = 0.08;
	EMISSION = rim_color.rgb * (fresnel * 0.16 + glare * 0.85) + edge_glass_color.rgb * (glass_edge * 0.06);
	ALPHA = clamp(tint_color.a + fresnel * rim_color.a + glare + glass_edge * edge_glass_color.a, 0.03, 0.44);
}
