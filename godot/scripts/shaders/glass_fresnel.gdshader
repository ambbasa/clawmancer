shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 tint_color : source_color = vec4(0.92, 0.96, 1.0, 0.14);
uniform float fresnel_power : hint_range(1.0, 6.0) = 3.2;

void fragment() {
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndotv, fresnel_power);
	ALBEDO = tint_color.rgb;
	ROUGHNESS = 0.08;
	SPECULAR = 0.85;
	ALPHA = clamp(tint_color.a + fres * 0.42, 0.05, 0.65);
}
