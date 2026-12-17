shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform float fill_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float trail_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float shield_ratio : hint_range(0.0, 1.0) = 0.0;
uniform float mana_ratio : hint_range(0.0, 1.0) = 0.0;
uniform vec4 fill_color : source_color = vec4(0.24, 0.86, 0.44, 1.0);
uniform vec4 trail_color : source_color = vec4(1.0, 0.95, 0.82, 1.0);
uniform vec4 shield_color : source_color = vec4(0.35, 0.92, 0.88, 1.0);
uniform vec4 mana_color : source_color = vec4(0.24, 0.78, 1.0, 1.0);
uniform vec4 bg_color : source_color = vec4(0.10, 0.07, 0.06, 1.0);
uniform vec4 border_color : source_color = vec4(0.84, 0.65, 0.30, 1.0);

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
	// Outer dark bronze outline + inner antique-gold beveled rim
	float bx = 0.028;
	float by = 0.14;
	float ox = 0.012;
	float oy = 0.06;
	bool is_outer = (UV.x < ox || UV.x > 1.0 - ox || UV.y < oy || UV.y > 1.0 - oy);
	bool is_gold_rim = (UV.x < bx || UV.x > 1.0 - bx || UV.y < by || UV.y > 1.0 - by);
	float inner_x = clamp((UV.x - bx) / (1.0 - 2.0 * bx), 0.0, 1.0);
	float inner_y = clamp((UV.y - by) / (1.0 - 2.0 * by), 0.0, 1.0);

	vec3 col = bg_color.rgb;
	if (is_outer) {
		col = vec3(0.14, 0.09, 0.05);
	} else if (is_gold_rim) {
		// Top-lit antique brass metallic bevel gradient
		float bevel = mix(1.22, 0.66, UV.y);
		col = border_color.rgb * bevel;
	} else if (mana_ratio > 0.001 && inner_y >= 0.76) {
		// Bottom 24% strip: zero-extra-draw-call Mana bar for heroes with Signature Skills
		col = bg_color.rgb * 0.65;
		if (inner_y < 0.80) {
			col = vec3(0.08, 0.06, 0.05);
		} else if (inner_x <= mana_ratio) {
			float mg = mix(1.25, 0.85, (inner_y - 0.80) / 0.20);
			col = mana_color.rgb * mg;
		}
	} else {
		// Recessed dark trough background
		col = mix(bg_color.rgb * 0.75, bg_color.rgb * 1.25, inner_y);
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
			// Glossy vertical sheen (bright top highlight band + richer shaded lower half)
			float gloss = mix(1.30, 0.72, smoothstep(0.08, 0.92, inner_y));
			float spec_band = smoothstep(0.32, 0.12, inner_y) * 0.24;
			col = bar_col * gloss + vec3(spec_band);
			// Crisp 25% tactical segment tick hairlines
			float tick = abs(fract(inner_x * 4.0) - 0.5);
			if (tick > 0.475 && inner_x > 0.05 && inner_x < 0.95) {
				col *= 0.68;
			}
		}
		if (shield_ratio > 0.005 && inner_y < 0.26 && inner_x <= min(1.0, shield_ratio)) {
			col = mix(col, shield_color.rgb * 1.25, 0.88);
		}
		// Subtle left end-cap gem glow accent matching faction color
		if (inner_x < 0.045) {
			float gem_g = smoothstep(0.045, 0.0, inner_x);
			col = mix(col, mix(fill_color.rgb, vec3(1.0, 0.95, 0.75), 0.35), gem_g * 0.55);
		}
	}
	ALBEDO = col;
}
