shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

uniform vec4 tint_color : source_color = vec4(0.86, 0.94, 1.0, 0.09);
uniform vec4 rim_color : source_color = vec4(1.0, 0.95, 0.84, 0.34);
uniform float fresnel_power : hint_range(1.0, 8.0) = 3.2;
uniform float glare_strength : hint_range(0.0, 0.5) = 0.14;

void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, fresnel_power);
	float diag = smoothstep(0.62, 0.72, UV.x * 0.75 + UV.y * 0.55) * (1.0 - smoothstep(0.74, 0.84, UV.x * 0.75 + UV.y * 0.55));
	ALBEDO = mix(tint_color.rgb, rim_color.rgb, clamp(fresnel + diag * 0.6, 0.0, 1.0));
	ROUGHNESS = 0.06;
	METALLIC = 0.10;
	EMISSION = rim_color.rgb * (fresnel * 0.22 + diag * glare_strength);
	ALPHA = clamp(tint_color.a + fresnel * rim_color.a + diag * glare_strength, 0.04, 0.42);
}
