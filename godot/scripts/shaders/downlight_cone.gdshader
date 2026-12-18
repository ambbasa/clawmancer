shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 beam_color : source_color = vec4(1.0, 0.85, 0.54, 1.0);
uniform float intensity : hint_range(0.0, 0.5) = 0.19;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float edge = pow(abs(dot(n, v)), 1.55);
	float top_in = smoothstep(0.0, 0.08, UV.y);
	float bot_out = pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.65);
	float a = edge * top_in * bot_out * intensity;
	ALBEDO = beam_color.rgb * a;
	ALPHA = a;
}
