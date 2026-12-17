shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform float color_gamma : hint_range(0.4, 1.5) = 0.62;
uniform float color_boost : hint_range(0.8, 2.0) = 1.42;
uniform float self_illumination : hint_range(0.0, 0.6) = 0.24;

void fragment() {
	vec3 base = clamp(pow(max(COLOR.rgb, vec3(0.0)), vec3(color_gamma)) * color_boost, 0.0, 1.0);
	ALBEDO = base;
	ROUGHNESS = 0.34;
	METALLIC = 0.04;
	// Subtle showcase wrap bounce so figurines stay vivid inside the glass dome
	EMISSION = base * self_illumination;
}
