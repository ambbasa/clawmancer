shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;

// Sprint C: Dual-pattern boss AoE telegraph shader (Steam forward_plus + Web gl_compatibility).
// shape_mode = 0: 2x2 rounded-square / rune Stamp Zone (boss_red_stamp)
// shape_mode = 1: Full-row directional chevron Charge Corridor (boss_shred_roller)
// Accessibility: bold dark rim, caution hatches / directional chevrons, and reduce_flashing mode
// guarantee unambiguous spatial readability even when muted, colorblind, or strobe-reduced.

uniform int shape_mode = 0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float reduce_flashing : hint_range(0.0, 1.0) = 0.0;
uniform float charge_dir = -1.0;
uniform vec4 warn_color : source_color = vec4(0.95, 0.24, 0.18, 0.90);
uniform vec4 core_color : source_color = vec4(1.0, 0.90, 0.44, 0.96);
uniform vec4 dark_rim : source_color = vec4(0.16, 0.03, 0.02, 0.94);

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	float t = TIME;
	// WCAG 2.3.1 safe pulse: <= 2.4 Hz soft breath, completely steady (0 Hz) when reduce_flashing = 1.0
	float pulse = mix(0.86 + 0.14 * sin(t * 10.5), 0.94, reduce_flashing);
	float prog = clamp(progress, 0.0, 1.0);
	float lock_boost = smoothstep(0.82, 1.0, prog) * (1.0 - 0.65 * reduce_flashing);

	vec3 col = warn_color.rgb;
	float alpha = 0.0;

	if (shape_mode == 0) {
		// 2x2 Stamp Zone: rounded square outer frame + inner sweeping stamp fill + diagonal hatch
		vec2 p = UV * 2.0 - 1.0;
		float d_box = sd_round_box(p, vec2(0.92, 0.92), 0.22);
		float inside = 1.0 - smoothstep(-0.025, 0.02, d_box);

		// Dark high-contrast outer outline + crisp inner warning rim
		float dark_edge = smoothstep(-0.14, -0.08, d_box) * (1.0 - smoothstep(-0.02, 0.035, d_box));
		float bright_rim = smoothstep(-0.11, -0.07, d_box) * (1.0 - smoothstep(-0.055, -0.025, d_box));

		// Advancing concentric fill (0 -> 1) matching stamp descent
		float norm_r = clamp(max(abs(p.x), abs(p.y)) * 0.72 + length(p) * 0.28, 0.0, 1.2) / 0.92;
		float fill_mask = 1.0 - smoothstep(prog - 0.04, prog + 0.02, norm_r);
		float fill_front = smoothstep(prog - 0.075, prog - 0.015, norm_r) * (1.0 - smoothstep(prog - 0.015, prog + 0.03, norm_r));

		// Colorblind-safe diagonal caution stripes inside the zone
		float stripe_wave = sin((p.x + p.y) * 18.0 - t * 3.0 * (1.0 - 0.5 * reduce_flashing));
		float hatch = smoothstep(0.30, 0.70, stripe_wave) * 0.28;

		// Center crosshair stamp rune + final-18% converging lock-on ring (attack-tell beat snap)
		float cross_h = (1.0 - smoothstep(0.025, 0.055, abs(p.y))) * (1.0 - smoothstep(0.28, 0.34, abs(p.x)));
		float cross_v = (1.0 - smoothstep(0.025, 0.055, abs(p.x))) * (1.0 - smoothstep(0.28, 0.34, abs(p.y)));
		float rune = clamp(max(cross_h, cross_v), 0.0, 1.0);
		float lock_t = smoothstep(0.80, 1.0, prog);
		float lock_pos = mix(1.02, 0.89, lock_t);
		float lock_ring = lock_t * (1.0 - smoothstep(0.022, 0.052, abs(norm_r - lock_pos)));

		float base_a = inside * (0.20 + hatch * 0.45 + fill_mask * 0.38);
		alpha = clamp(base_a + dark_edge * 0.88 + bright_rim * 0.92 + fill_front * 0.85 + rune * 0.55 + lock_ring * 0.90, 0.0, 0.96);

		col = mix(warn_color.rgb, core_color.rgb, clamp(fill_front * 0.95 + rune * 0.55 + lock_ring * 1.0 + lock_boost * 0.35, 0.0, 1.0));
		col = mix(col, dark_rim.rgb, clamp(dark_edge * (1.0 - bright_rim) * 0.92, 0.0, 1.0));
		col = mix(col, core_color.rgb, clamp(bright_rim * (0.55 + 0.45 * prog), 0.0, 1.0));
		col *= pulse;
	} else {
		// Row-Sweep Charge Corridor: lateral rails + scrolling forward chevrons + advancing sweep bar
		float along = charge_dir < 0.0 ? (1.0 - UV.x) : UV.x;
		float across = abs(UV.y * 2.0 - 1.0);
		float in_lane = (1.0 - smoothstep(0.94, 0.99, across)) * smoothstep(0.0, 0.03, UV.x) * (1.0 - smoothstep(0.97, 1.0, UV.x));

		// Side boundary rails (bold dark outline + luminous core rail)
		float rail_dark = smoothstep(0.76, 0.84, across) * (1.0 - smoothstep(0.94, 0.99, across));
		float rail_core = smoothstep(0.81, 0.86, across) * (1.0 - smoothstep(0.90, 0.94, across));

		// Scrolling directional chevrons pointing along the charge direction
		float chev_coord = along * 5.2 - across * 0.72 - t * 2.4 * (1.0 - 0.55 * reduce_flashing);
		float chev_band = fract(chev_coord);
		float chev = smoothstep(0.14, 0.24, chev_band) * (1.0 - smoothstep(0.36, 0.48, chev_band)) * (1.0 - smoothstep(0.70, 0.78, across));

		// Advancing sweep fill along the lane (0 -> 1)
		float sweep_fill = 1.0 - smoothstep(prog - 0.04, prog + 0.02, along);
		float sweep_head = smoothstep(prog - 0.06, prog - 0.01, along) * (1.0 - smoothstep(prog - 0.01, prog + 0.025, along));

		float rail_lock = smoothstep(0.80, 1.0, prog) * rail_core;
		float base_a = in_lane * (0.20 + sweep_fill * 0.34);
		alpha = clamp(base_a + rail_dark * 0.88 + rail_core * 0.92 + rail_lock * 0.35 + chev * 0.72 + sweep_head * 0.88, 0.0, 0.96);

		col = mix(warn_color.rgb, core_color.rgb, clamp(chev * 0.78 + sweep_head * 0.95 + lock_boost * 0.30, 0.0, 1.0));
		col = mix(col, dark_rim.rgb, clamp(rail_dark * (1.0 - rail_core) * 0.92, 0.0, 1.0));
		col = mix(col, core_color.rgb, clamp(rail_core * (0.60 + 0.40 * prog), 0.0, 1.0));
		col *= pulse;
	}

	ALBEDO = col;
	ALPHA = alpha;
}
