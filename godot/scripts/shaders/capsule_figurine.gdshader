shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform float color_gamma : hint_range(0.4, 1.5) = 0.94;
uniform float color_boost : hint_range(0.5, 2.0) = 0.96;
uniform float self_illumination : hint_range(0.0, 0.6) = 0.11;
uniform vec3 hero_tint : source_color = vec3(0.84, 0.72, 0.56);
uniform vec3 hero_accent : source_color = vec3(0.28, 0.22, 0.20);
uniform vec3 rim_color : source_color = vec3(0.98, 0.84, 0.48);
uniform float rim_strength : hint_range(0.0, 0.8) = 0.24;
uniform float metallic_val : hint_range(0.0, 1.0) = 0.26;

varying float v_local_y;

void vertex() {
	v_local_y = VERTEX.y;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = clamp(dot(n, v), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 2.4);

	// Detect untextured/white default vertex color vs painted vertex colors
	float is_plain_white = 1.0 - smoothstep(0.04, 0.14, length(COLOR.rgb - vec3(1.0)));
	vec3 vcol_base = clamp(pow(max(COLOR.rgb, vec3(0.0)), vec3(color_gamma)) * color_boost, 0.0, 1.0);
	float grad_t = smoothstep(-0.22, 0.52, v_local_y);
	vec3 painted_base = mix(hero_accent, hero_tint, grad_t);
	// Subtle armor crease depth using view/normal grazing
	float cavity = mix(0.74, 1.04, clamp(ndv * 0.75 + 0.25 * (n.y * 0.5 + 0.5), 0.0, 1.0));
	vec3 base = mix(vcol_base, painted_base, is_plain_white) * cavity;

	float bounce = clamp(0.62 + 0.38 * n.y, 0.50, 1.0);
	ALBEDO = base;
	ROUGHNESS = mix(0.42, 0.30, grad_t);
	METALLIC = metallic_val;
	EMISSION = base * (self_illumination * bounce) + rim_color * (rim * rim_strength);
}
