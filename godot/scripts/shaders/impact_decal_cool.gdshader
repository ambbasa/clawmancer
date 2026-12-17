shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform sampler2D u_crater_tex : source_color, filter_linear, repeat_disable;
uniform vec4 u_scorch_color : source_color = vec4(0.11, 0.08, 0.07, 1.0);
uniform vec4 u_ember_color : source_color = vec4(1.0, 0.46, 0.12, 1.0);
uniform float u_cool : hint_range(0.0, 1.0) = 0.2;
uniform float u_alpha : hint_range(0.0, 1.0) = 0.85;

void fragment() {
	// Sample pre-painted radial fracture + charcoal scorch map (R=scorch, G=crack ember, B=mask)
	vec4 tex = texture(u_crater_tex, UV);
	float mask = tex.b;
	float scorch = tex.r;
	float crack = tex.g;
	float ember_heat = pow(max(0.0, 1.0 - u_cool), 1.65) * crack;
	vec3 col = mix(u_scorch_color.rgb, u_ember_color.rgb * 1.9, clamp(ember_heat, 0.0, 1.0));
	float a = clamp(mask * (scorch * 0.82 + ember_heat * 0.75) * u_alpha, 0.0, 0.92);
	ALBEDO = col;
	ALPHA = a;
}
