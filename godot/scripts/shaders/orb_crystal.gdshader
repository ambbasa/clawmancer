shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform float rim_power : hint_range(1.0, 6.0) = 2.4;
uniform float rim_strength : hint_range(0.0, 2.0) = 1.15;
uniform float core_glow : hint_range(0.0, 1.0) = 0.32;

void fragment() {
	vec3 base = COLOR.rgb;
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);
	float core = pow(ndotv, 2.2);
	ALBEDO = mix(base * 0.72, base * 1.18, core);
	ROUGHNESS = 0.08;
	METALLIC = 0.12;
	SPECULAR = 0.85;
	EMISSION = base * (core * core_glow + fresnel * rim_strength) + vec3(0.95, 0.98, 1.0) * (fresnel * 0.35);
}
