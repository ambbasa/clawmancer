shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform float fill_ratio : hint_range(0.0, 1.0) = 1.0;
uniform vec4 fill_color : source_color = vec4(0.27, 0.88, 0.47, 1.0);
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
	vec3 col = is_border ? border_color.rgb : (inner_x <= fill_ratio ? fill_color.rgb : bg_color.rgb);
	ALBEDO = col;
}
