shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float r = length(p);
	float ang = atan(p.y, p.x);

	// Outer rotating dashed tactical ring + crisp inner hairline + subtle center wash
	float outer_ring = smoothstep(0.94, 0.87, r) * smoothstep(0.74, 0.81, r);
	float dash = smoothstep(0.22, 0.42, fract((ang / 6.2831853) * 12.0 + TIME * 0.35));
	float inner_ring = smoothstep(0.66, 0.62, r) * smoothstep(0.55, 0.59, r);
	float inner_glow = (1.0 - smoothstep(0.0, 0.78, r)) * 0.16;

	float pulse = 0.88 + 0.12 * sin(TIME * 3.4);
	float mask = (outer_ring * (0.35 + 0.65 * dash) + inner_ring * 0.78 + inner_glow) * pulse;
	vec3 rgb = mix(COLOR.rgb, vec3(1.0, 0.96, 0.88), inner_ring * 0.32);

	ALBEDO = rgb;
	ALPHA = clamp(COLOR.a * mask, 0.0, 0.90);
}
