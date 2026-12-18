shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 beam_color : source_color = vec4(1.0, 0.86, 0.56, 1.0);
uniform float intensity : hint_range(0.0, 0.8) = 0.44;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float edge = pow(abs(dot(n, v)), 1.12);
	float top_in = smoothstep(0.0, 0.05, UV.y);
	float bot_out = pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.25);
	float shimmer = 0.96 + 0.04 * sin(TIME * 1.35 + UV.x * 6.28318);
	float a = edge * top_in * bot_out * intensity * shimmer;
	ALBEDO = beam_color.rgb * a;
	ALPHA = a;
}
