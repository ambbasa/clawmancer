shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tint_color : source_color = vec4(1.0);
uniform vec4 base_tint : source_color = vec4(1.0);
uniform vec3 leak_color : source_color = vec3(0.478, 0.439, 0.400);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform bool use_vertex_color = false;

void fragment() {
	vec3 tex = texture(albedo_tex, UV).rgb;
	if (use_vertex_color) {
		tex *= COLOR.rgb;
	}
	vec3 col = tex * base_tint.rgb * tint_color.rgb;
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.0) * 0.25;
	col = mix(col, vec3(1.0, 0.98, 0.95), flash_amount);
	ALBEDO = col;
	ROUGHNESS = 0.38;
	METALLIC = 0.0;
	SPECULAR = 0.5;
	CLEARCOAT = 0.35;
	CLEARCOAT_ROUGHNESS = 0.2;
	RIM = 0.25;
	RIM_TINT = 0.5;
	EMISSION = mix(col, leak_color, 0.25) * fresnel * 0.32 + vec3(1.0, 0.98, 0.95) * flash_amount * 0.52;
}
