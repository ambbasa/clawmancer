shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 albedo_color : source_color = vec3(0.97, 0.98, 1.0);
uniform float base_alpha : hint_range(0.0, 0.25) = 0.02;
uniform float edge_alpha : hint_range(0.0, 0.65) = 0.30;
uniform float fresnel_power : hint_range(1.0, 8.0) = 4.0;
uniform float glass_roughness : hint_range(0.0, 1.0) = 0.04;
uniform float glass_specular : hint_range(0.0, 1.0) = 0.8;

void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, fresnel_power);
	ALBEDO = albedo_color;
	ALPHA = mix(base_alpha, edge_alpha, fresnel);
	ROUGHNESS = glass_roughness;
	METALLIC = 0.0;
	SPECULAR = glass_specular;
}
