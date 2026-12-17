shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform float fill_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float trail_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float shield_ratio : hint_range(0.0, 1.0) = 0.0;
uniform vec4 fill_color : source_color = vec4(0.27, 0.88, 0.47, 1.0);
uniform vec4 trail_color : source_color = vec4(1.0, 0.96, 0.84, 1.0);
uniform vec4 shield_color : source_color = vec4(0.37, 0.92, 0.83, 1.0);
uniform vec4 bg_color : source_color = vec4(0.08, 0.09, 0.14, 1.0);
uniform vec4 border_color : source_color = vec4(0.85, 0.67, 0.30, 1.0);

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
	bool is_border = (UV.x < 0.035 || UV.x > 0.965 || UV.y < 0.16 || UV.y > 0.84);
	float inner_x = clamp((UV.x - 0.035) / 0.93, 0.0, 1.0);
	vec3 col = bg_color.rgb;
	if (is_border) {
		col = border_color.rgb;
	} else {
		float sh_end = min(1.0, fill_ratio + shield_ratio);
		if (inner_x <= fill_ratio) {
			col = fill_color.rgb;
		} else if (shield_ratio > 0.005 && inner_x <= sh_end) {
			col = shield_color.rgb;
		} else if (inner_x <= trail_ratio) {
			col = trail_color.rgb;
		}
		// Subtle top highlight stripe when shield is full/overflowing past 100%
		if (shield_ratio > 0.005 && UV.y < 0.34 && inner_x <= min(1.0, shield_ratio)) {
			col = mix(col, shield_color.rgb, 0.85);
		}
	}
	ALBEDO = col;
}
