shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform vec4 u_dark_color : source_color = vec4(0.24, 0.06, 0.03, 1.0);
uniform vec4 u_edge_color : source_color = vec4(1.0, 0.52, 0.14, 1.0);
uniform vec4 u_core_color : source_color = vec4(1.0, 0.96, 0.84, 1.0);
uniform sampler2D u_noise_tex : source_color, filter_linear, repeat_enable;
uniform float u_progress : hint_range(0.0, 1.0) = 0.45;
uniform float u_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float u_energy : hint_range(0.5, 4.0) = 1.95;
uniform float u_tail_len : hint_range(0.15, 0.98) = 0.68;
uniform float u_scroll_speed : hint_range(-4.0, 4.0) = 1.5;

void fragment() {
	// UV.x runs 0 (tail) -> 1 (leading tip) along the weapon arc, thrust, or trail.
	// UV.y runs 0 (inner feathered edge) -> 1 (outer cutting blade edge).
	float head = mix(0.26, 1.24, u_progress);
	float tail = head - u_tail_len;

	// Crisp leading sweep + softly dissolving trailing wake (zero flat rear cutoff)
	float in_head = 1.0 - smoothstep(head - 0.12, head + 0.04, UV.x);
	float in_tail = smoothstep(tail - 0.10, tail + 0.28, UV.x);
	float uv_end_fade = smoothstep(0.0, 0.14, UV.x) * (1.0 - smoothstep(0.90, 1.0, UV.x));
	float arc_mask = in_head * in_tail * mix(0.35, 1.0, uv_end_fade);

	// Smooth organic painterly brush streaks (low-frequency fiber flow, zero harsh zebra banding)
	vec2 n_uv1 = vec2(UV.x * 1.45 - u_progress * u_scroll_speed * 0.34, UV.y * 0.72);
	vec2 n_uv2 = vec2(UV.x * 2.85 - u_progress * u_scroll_speed * 0.62, UV.y * 1.35 + 0.31);
	float brush1 = texture(u_noise_tex, n_uv1).r;
	float brush2 = texture(u_noise_tex, n_uv2).r;
	float paint = mix(brush1, brush2, 0.42);

	// Tapered crescent cross-section: razor outer rim + painterly inner feathering
	float end_taper = pow(sin(clamp(UV.x, 0.0, 1.0) * 3.14159265), 0.78);
	float inner_fade = smoothstep(0.06, 0.48, UV.y);
	float outer_edge = 1.0 - smoothstep(0.86, 1.0, UV.y);
	float radial = inner_fade * outer_edge * mix(0.28, 1.0, end_taper);

	// Dry-brush erosion as the stroke dissipates
	float erode_thresh = mix(0.14, 0.68, u_progress);
	float body_val = paint * 0.62 + radial * 0.66;
	float outer_mask = smoothstep(erode_thresh - 0.08, erode_thresh + 0.24, body_val);
	float mid_mask = smoothstep(erode_thresh + 0.06, erode_thresh + 0.34, body_val);

	// Razor-sharp glowing cutting ridge concentrated strictly near outer leading edge
	float lead_focus = smoothstep(tail + 0.20, head - 0.02, UV.x);
	float hot_core = smoothstep(0.66, 0.88, UV.y) * outer_edge * lead_focus;
	hot_core *= smoothstep(0.30, 0.70, paint + 0.26);

	// 3-tier stylized color ramp (dark ink contrast frame -> saturated painted body -> hot HDR blade core)
	vec3 dark_to_mid = mix(u_dark_color.rgb, u_edge_color.rgb * 1.20, clamp(mid_mask * 1.15, 0.0, 1.0));
	vec3 col = mix(dark_to_mid, u_core_color.rgb * u_energy, clamp(hot_core * 1.28, 0.0, 1.0));

	float final_a = clamp(arc_mask * radial * outer_mask * u_alpha * 1.06, 0.0, 0.96);
	ALBEDO = col;
	ALPHA = final_a;
}
