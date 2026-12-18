shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform float rim_power : hint_range(1.0, 6.0) = 2.6;
uniform float rim_strength : hint_range(0.0, 2.5) = 1.25;
uniform float core_glow : hint_range(0.0, 2.0) = 0.68;
uniform float swirl_speed : hint_range(0.0, 5.0) = 2.1;

varying vec3 v_local_pos;

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	vec3 base = COLOR.rgb;
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndotv = clamp(dot(n, v), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);
	float core = pow(ndotv, 2.5);

	// 3D object-space internal alchemical plasma veins that tumble naturally with the orb
	vec3 p = normalize(v_local_pos + vec3(0.0001));
	float t = TIME * swirl_speed;
	float vein_a = sin(p.x * 11.0 + p.y * 7.0 + t) * cos(p.z * 9.0 - t * 0.75);
	float vein_b = sin((p.y - p.z) * 14.0 - t * 1.15);
	float swirl = smoothstep(0.22, 0.86, 0.5 + 0.35 * vein_a + 0.25 * vein_b);
	float facet_glint = pow(abs(dot(n, normalize(vec3(0.42, 0.84, 0.34)))), 18.0);

	// Crisp cut-crystal dual specular highlight
	vec3 light_dir = normalize(vec3(0.42, 0.84, 0.34));
	vec3 half_v = normalize(light_dir + v);
	float spec_main = pow(clamp(dot(n, half_v), 0.0, 1.0), 72.0);
	vec3 rim_dir = normalize(vec3(-0.58, 0.52, -0.42));
	float spec_back = pow(clamp(dot(n, normalize(rim_dir + v)), 0.0, 1.0), 32.0);

	// Deep richly saturated cut gemstone body (ruby/sapphire/emerald/amber) with glowing inner veins
	vec3 sat_base = pow(max(base, vec3(0.001)), vec3(1.22));
	vec3 deep_body = sat_base * 0.24;
	vec3 bright_tint = mix(sat_base, vec3(1.0, 0.97, 0.88), 0.16);
	ALBEDO = mix(deep_body, sat_base * 0.88, pow(ndotv, 1.2) * (0.68 + 0.32 * swirl));
	ROUGHNESS = 0.06;
	METALLIC = 0.18;
	SPECULAR = 0.94;

	vec3 hot_core = bright_tint * (core * core_glow * (0.65 + 0.45 * swirl));
	vec3 vein_glow = bright_tint * (swirl * (1.0 - fresnel * 0.40) * 0.28);
	vec3 jewel_rim = mix(sat_base, bright_tint, 0.20) * (fresnel * rim_strength);
	vec3 crystal_spark = vec3(1.0, 0.98, 0.92) * (spec_main * 0.95 + spec_back * 0.32 + facet_glint * 0.14);
	EMISSION = hot_core + vein_glow + jewel_rim + crystal_spark;
}
