shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 tint_color : source_color = vec3(0.95, 0.98, 1.0);
uniform float base_alpha : hint_range(0.0, 0.25) = 0.04;
uniform float edge_alpha : hint_range(0.0, 0.85) = 0.52;
uniform float fresnel_power : hint_range(1.0, 8.0) = 2.8;
uniform float glass_roughness : hint_range(0.0, 1.0) = 0.03;
uniform float glass_specular : hint_range(0.0, 1.0) = 0.95;
uniform float highlight_strength : hint_range(0.0, 2.5) = 0.78;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = clamp(dot(n, v), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, fresnel_power);

	// Dual studio softbox catchlights in view space so glossy curved highlights read crisply without blowing out bloom
	vec3 h_key = normalize(normalize(vec3(0.42, 0.76, 0.50)) + v);
	vec3 h_fill = normalize(normalize(vec3(-0.62, 0.48, 0.62)) + v);
	float spec_key = pow(max(dot(n, h_key), 0.0), 64.0);
	float spec_fill = pow(max(dot(n, h_fill), 0.0), 28.0) * 0.30;
	float spec_band = (spec_key + spec_fill) * highlight_strength;

	ALBEDO = mix(tint_color, vec3(1.0), clamp(fresnel * 0.55 + spec_band, 0.0, 1.0));
	EMISSION = vec3(1.0, 0.99, 0.97) * (spec_band * 0.58 + fresnel * 0.10);
	ALPHA = clamp(mix(base_alpha, edge_alpha, fresnel) + spec_key * 0.62 + spec_fill * 0.22, 0.0, 0.86);
	ROUGHNESS = glass_roughness;
	METALLIC = 0.0;
	SPECULAR = glass_specular;
}
