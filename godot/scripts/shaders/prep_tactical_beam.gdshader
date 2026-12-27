shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

void fragment() {
	// UV.x across ribbon width [0,1], UV.y along beam length [0,1] (-Z forward: 1 at origin -> 0 at target)
	float across = abs(UV.x - 0.5) * 2.0;
	float edge_fade = 1.0 - smoothstep(0.32, 1.0, across);
	float core = 1.0 - smoothstep(0.0, 0.38, across);

	// Flowing directional dash/chevron pulse moving from origin toward target
	float chevron = UV.y * 5.5 + TIME * 2.4 - across * 0.34;
	float dash = smoothstep(0.18, 0.48, fract(chevron)) * (1.0 - smoothstep(0.76, 0.96, fract(chevron)));
	float end_fade = smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.92, UV.y);

	vec3 rgb = mix(COLOR.rgb, mix(COLOR.rgb, vec3(1.0, 0.97, 0.90), 0.45), core * 0.65);
	float alpha = COLOR.a * edge_fade * end_fade * (0.42 + 0.58 * dash);
	ALBEDO = rgb;
	ALPHA = clamp(alpha, 0.0, 0.92);
}
