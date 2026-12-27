shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform float fill_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float trail_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float shield_ratio : hint_range(0.0, 1.0) = 0.0;
uniform float mana_ratio : hint_range(0.0, 1.0) = 0.0;
uniform vec4 fill_color : source_color = vec4(0.22, 0.82, 0.42, 1.0);
uniform vec4 trail_color : source_color = vec4(0.98, 0.90, 0.68, 1.0);
uniform vec4 shield_color : source_color = vec4(0.32, 0.88, 0.86, 1.0);
uniform vec4 mana_color : source_color = vec4(0.24, 0.76, 0.98, 1.0);
uniform vec4 bg_color : source_color = vec4(0.08, 0.06, 0.05, 1.0);
uniform vec4 border_color : source_color = vec4(0.78, 0.60, 0.28, 1.0);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0],
		INV_VIEW_MATRIX[1],
		INV_VIEW_MATRIX[2],
		MODEL_MATRIX[3]
	);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0)
	);
}

void fragment() {
	// Subtle rounded-corner miniature plaque silhouette
	vec2 q = abs(UV - vec2(0.5)) - vec2(0.478, 0.36);
	float corner_dist = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
	if (corner_dist > 0.14) {
		discard;
	}

	// Outer dark iron-bronze outline + crisp inner antique-brass beveled rim
	float bx = 0.032;
	float by = 0.15;
	float ox = 0.015;
	float oy = 0.075;
	bool is_outer = (UV.x < ox || UV.x > 1.0 - ox || UV.y < oy || UV.y > 1.0 - oy || corner_dist > 0.105);
	bool is_gold_rim = (UV.x < bx || UV.x > 1.0 - bx || UV.y < by || UV.y > 1.0 - by || corner_dist > 0.07);
	float inner_x = clamp((UV.x - bx) / (1.0 - 2.0 * bx), 0.0, 1.0);
	float inner_y = clamp((UV.y - by) / (1.0 - 2.0 * by), 0.0, 1.0);

	vec3 col = bg_color.rgb;
	if (is_outer) {
		col = vec3(0.09, 0.06, 0.04);
	} else if (is_gold_rim) {
		// Top-lit antique brass metallic bevel gradient (kept below HDR bloom threshold)
		float bevel = mix(1.12, 0.56, UV.y);
		col = border_color.rgb * bevel;
	} else if (mana_ratio > 0.001 && inner_y >= 0.74) {
		// Bottom 26% strip: crisp Mana gauge integrated into the plaque
		col = bg_color.rgb * 0.60;
		if (inner_y < 0.79) {
			col = vec3(0.06, 0.04, 0.03);
		} else if (inner_x <= mana_ratio) {
			float mg = mix(1.08, 0.78, (inner_y - 0.79) / 0.21);
			col = mana_color.rgb * mg;
		}
	} else {
		// Recessed dark trough background
		col = mix(bg_color.rgb * 0.70, bg_color.rgb * 1.18, inner_y);
		float sh_end = min(1.0, fill_ratio + shield_ratio);
		bool filled = false;
		vec3 bar_col = col;
		if (inner_x <= fill_ratio) {
			bar_col = fill_color.rgb;
			filled = true;
		} else if (shield_ratio > 0.005 && inner_x <= sh_end) {
			bar_col = shield_color.rgb;
			filled = true;
		} else if (inner_x <= trail_ratio) {
			bar_col = trail_color.rgb;
			filled = true;
		}
		if (filled) {
			// Controlled enamel sheen (rich color, never blows out under ACES bloom)
			float gloss = mix(1.06, 0.66, smoothstep(0.08, 0.92, inner_y));
			float spec_band = smoothstep(0.28, 0.10, inner_y) * 0.12;
			col = bar_col * gloss + vec3(spec_band);
			// Crisp 25% tactical HP segment notches
			float tick = abs(fract(inner_x * 4.0) - 0.5);
			if (tick > 0.468 && inner_x > 0.05 && inner_x < 0.95) {
				col *= 0.54;
			}
		}
		if (shield_ratio > 0.005 && inner_y < 0.26 && inner_x <= min(1.0, shield_ratio)) {
			col = mix(col, shield_color.rgb * 1.08, 0.86);
		}
		// Subtle left end-cap jewel accent
		if (inner_x < 0.04) {
			float gem_g = smoothstep(0.04, 0.0, inner_x);
			col = mix(col, mix(fill_color.rgb, vec3(1.0, 0.94, 0.78), 0.28), gem_g * 0.42);
		}
	}
	ALBEDO = col;
}
