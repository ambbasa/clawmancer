shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform float rim_power : hint_range(1.0, 6.0) = 2.6;
uniform float rim_strength : hint_range(0.0, 2.5) = 1.45;
uniform float core_glow : hint_range(0.0, 1.5) = 0.85;

void fragment() {
	vec3 base = COLOR.rgb;
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndotv = clamp(dot(n, v), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);
	float core = pow(ndotv, 2.8);
	float shimmer = 0.88 + 0.12 * sin(TIME * 3.1 + n.y * 5.2 + n.x * 3.4);

	// Crisp glossy jewel pinpoint highlight
	vec3 light_dir = normalize(vec3(0.42, 0.84, 0.34));
	vec3 half_v = normalize(light_dir + v);
	float spec = pow(clamp(dot(n, half_v), 0.0, 1.0), 56.0);

	// Deep saturated gemstone body with incandescent center core (no milky whitewash)
	vec3 deep_body = base * base * 0.52;
	ALBEDO = mix(deep_body, base * 0.96, pow(ndotv, 1.35));
	ROUGHNESS = 0.06;
	METALLIC = 0.14;
	SPECULAR = 0.92;
	vec3 hot_core = mix(base, vec3(1.0, 0.98, 0.90), 0.22) * (core * core_glow * shimmer);
	vec3 jewel_rim = base * (fresnel * rim_strength);
	EMISSION = hot_core + jewel_rim + vec3(1.0, 0.97, 0.90) * (spec * 0.85);
}
