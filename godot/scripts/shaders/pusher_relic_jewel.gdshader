shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.76, 0.24, 0.98, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.72, 1.0, 1.0);
uniform float rim_power : hint_range(1.0, 6.0) = 2.4;
uniform float rim_strength : hint_range(0.0, 3.0) = 1.65;
uniform float core_glow : hint_range(0.0, 2.0) = 0.92;
uniform float pulse_speed : hint_range(0.0, 6.0) = 2.5;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndotv = clamp(dot(n, v), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);
	float core = pow(ndotv, 2.4);

	// Period divides 3600s cleanly to avoid rollover jumps
	float shimmer = 0.86 + 0.14 * sin(TIME * pulse_speed + n.y * 4.8 + n.x * 3.6);

	// Dual crisp facet speculars (key overhead guild light + warm brass deck bounce)
	vec3 key_dir = normalize(vec3(0.38, 0.86, 0.34));
	vec3 bounce_dir = normalize(vec3(-0.45, -0.35, 0.82));
	float spec_key = pow(clamp(dot(n, normalize(key_dir + v)), 0.0, 1.0), 64.0);
	float spec_bounce = pow(clamp(dot(n, normalize(bounce_dir + v)), 0.0, 1.0), 28.0);

	// Deep saturated facet body with bright internal refraction core
	vec3 deep_body = base_color.rgb * base_color.rgb * 0.48;
	ALBEDO = mix(deep_body, base_color.rgb * 0.94, pow(ndotv, 1.25));
	ROUGHNESS = 0.05;
	METALLIC = 0.16;
	SPECULAR = 0.96;

	vec3 hot_core = mix(base_color.rgb, core_color.rgb, 0.42) * (core * core_glow * shimmer);
	vec3 jewel_rim = mix(base_color.rgb, core_color.rgb, 0.25) * (fresnel * rim_strength);
	vec3 glints = vec3(1.0, 0.98, 0.94) * (spec_key * 1.15) + vec3(1.0, 0.86, 0.56) * (spec_bounce * 0.32);
	EMISSION = hot_core + jewel_rim + glints;
}
