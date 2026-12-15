shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform vec4 base_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec3 rim_color : source_color = vec3(1.0, 0.82, 0.38);
uniform float rim_power : hint_range(1.0, 6.0) = 2.6;
uniform float rim_energy : hint_range(0.0, 3.0) = 0.85;

void fragment() {
	ALBEDO = COLOR.rgb * base_tint.rgb;
	ROUGHNESS = 0.42;
	METALLIC = 0.12;
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	EMISSION = rim_color * rim * rim_energy;
}
