shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform vec4 rubber_color : source_color = vec4(0.11, 0.12, 0.15, 1.0);
uniform vec4 ridge_color : source_color = vec4(0.32, 0.34, 0.40, 1.0);
uniform float coil_turns = 44.0;
uniform float u_dynamic = 0.0;
uniform vec3 u_cord_a = vec3(0.0);
uniform vec3 u_cord_b = vec3(1.0, 0.0, 0.0);
uniform float u_sag = 0.45;
uniform float u_radius = 0.025;

void vertex() {
	if (u_dynamic > 0.5) {
		float t = clamp(UV.y, 0.0, 1.0);
		vec3 span = u_cord_b - u_cord_a;
		vec3 center = mix(u_cord_a, u_cord_b, t) - vec3(0.0, 4.0 * u_sag * t * (1.0 - t), 0.0);
		vec3 tang = normalize(span + vec3(0.0, -4.0 * u_sag * (1.0 - 2.0 * t), 0.0));
		vec3 ref_u = abs(tang.y) > 0.9 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
		vec3 norm_u = normalize(cross(tang, ref_u));
		vec3 norm_v = cross(tang, norm_u);
		float ang = UV.x * 6.2831853;
		vec3 radial = norm_u * cos(ang) + norm_v * sin(ang);
		vec3 bitang = cross(radial, tang);
		VERTEX = center + radial * u_radius;
		NORMAL = radial;
		TANGENT = tang;
		BINORMAL = bitang;
	}
}

void fragment() {
	// Helical phase along cord length (UV.y) + slight twist around circumference (UV.x)
	float phase = (UV.y * coil_turns + UV.x) * 6.2831853;
	float wave = sin(phase);
	float slope = cos(phase);

	// Rounded rubber coil ridge profile + deep groove cavity occlusion
	float ridge = smoothstep(-0.75, 0.85, wave);
	float groove_ao = mix(0.28, 1.0, smoothstep(-1.0, 0.35, wave));

	// Perturb normal along tube tangent/binormal for realistic coiled highlights
	vec3 n = normalize(NORMAL + normalize(BINORMAL) * (slope * 0.58));
	NORMAL = n;

	vec3 col = mix(rubber_color.rgb, ridge_color.rgb, pow(ridge, 1.8) * 0.55) * groove_ao;
	ALBEDO = col;
	ROUGHNESS = mix(0.68, 0.28, ridge);
	METALLIC = mix(0.08, 0.24, ridge);
}
