shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform vec4 u_dark_color : source_color = vec4(0.18, 0.04, 0.02, 1.0);
uniform vec4 u_edge_color : source_color = vec4(1.0, 0.45, 0.12, 1.0);
uniform vec4 u_core_color : source_color = vec4(1.0, 0.96, 0.84, 1.0);
uniform sampler2D u_noise_tex : source_color, filter_linear, repeat_enable;
uniform float u_progress : hint_range(0.0, 1.0) = 0.25;
uniform float u_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float u_energy : hint_range(0.5, 4.0) = 2.1;
uniform float u_ring_width : hint_range(0.04, 0.42) = 0.20;
uniform float u_rune_mix : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float r = length(p);
	// Hard feather strictly inside quad boundary so zero quad corners ever show
	float quad_fade = 1.0 - smoothstep(0.84, 0.99, r);

	float ang = atan(p.y, p.x) / 6.2831853 + 0.5;
	// Dual-octave swirling painterly noise along polar coordinates
	float n1 = texture(u_noise_tex, vec2(ang * 2.0 + u_progress * 0.24, r * 1.35 - u_progress * 0.55)).r;
	float n2 = texture(u_noise_tex, vec2(ang * 5.0 - u_progress * 0.42, r * 2.4 + 0.19)).r;
	float paint = mix(n1, n2, 0.44);

	// Expanding shockwave crest from inner radius 0.14 -> 0.88
	float crest = mix(0.14, 0.86, pow(u_progress, 0.72));
	float width = u_ring_width * mix(1.18, 0.58, u_progress);
	float dist_to_crest = r - crest;

	// Crisp outer leading front + organically frayed trailing wake inside
	float front_edge = 1.0 - smoothstep(0.0, width * 0.38, dist_to_crest);
	float back_wake = smoothstep(-width * (1.25 + paint * 0.65), -width * 0.08, dist_to_crest);
	float main_band = front_edge * back_wake;

	// Secondary subtle inner arcane rune ring / harmonic ripple
	float inner_crest = crest * 0.62;
	float inner_ring = (1.0 - smoothstep(0.0, 0.065, abs(r - inner_crest))) * (0.45 + 0.55 * sin(ang * 50.2655 + u_progress * 6.0) * 0.5 + 0.5);
	float combined_mask = max(main_band, inner_ring * u_rune_mix * (1.0 - u_progress * 0.7));

	// Dry-brush erosion as shockwave dissipates
	float erode = mix(0.16, 0.66, u_progress);
	float eroded = smoothstep(erode - 0.10, erode + 0.22, paint * 0.58 + combined_mask * 0.72);

	// Razor-sharp hot core right at the leading shock crest
	float hot_ridge = (1.0 - smoothstep(0.0, width * 0.22, abs(dist_to_crest + width * 0.04))) * smoothstep(0.24, 0.68, paint + 0.28);

	// 3-tier contrast ramp: dark ink contrast border -> saturated painted band -> hot core ridge
	vec3 mid_col = mix(u_dark_color.rgb, u_edge_color.rgb * 1.24, clamp(main_band * 1.25, 0.0, 1.0));
	vec3 final_col = mix(mid_col, u_core_color.rgb * u_energy, clamp(hot_ridge * 1.35, 0.0, 1.0));

	float final_a = clamp(combined_mask * eroded * quad_fade * u_alpha * 1.05, 0.0, 0.94);
	ALBEDO = final_col;
	ALPHA = final_a;
}
