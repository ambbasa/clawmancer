shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform int display_value = 18;
uniform vec4 on_color : source_color = vec4(1.0, 0.22, 0.14, 1.0);
uniform vec4 off_color : source_color = vec4(0.14, 0.04, 0.035, 1.0);
uniform vec4 bg_color : source_color = vec4(0.035, 0.018, 0.018, 1.0);
uniform float led_energy : hint_range(0.5, 4.0) = 2.45;

float seg_h(vec2 p, vec2 c, float hl, float ht) {
	vec2 q = abs(p - c);
	float bevel = max(q.x - hl, q.y - ht);
	float tip = (q.x + q.y) - (hl + ht * 0.88);
	return max(bevel, tip);
}

float seg_v(vec2 p, vec2 c, float hl, float ht) {
	return seg_h(p.yx, c.yx, hl, ht);
}

bool digit_has_seg(int d, int s) {
	// s: 0=top(a), 1=top-right(b), 2=bot-right(c), 3=bot(d), 4=bot-left(e), 5=top-left(f), 6=mid(g)
	if (d == 0) return s != 6;
	if (d == 1) return s == 1 || s == 2;
	if (d == 2) return s != 2 && s != 5;
	if (d == 3) return s != 4 && s != 5;
	if (d == 4) return s == 1 || s == 2 || s == 5 || s == 6;
	if (d == 5) return s != 1 && s != 4;
	if (d == 6) return s != 1;
	if (d == 7) return s == 0 || s == 1 || s == 2;
	if (d == 8) return true;
	if (d == 9) return s != 4;
	return false;
}

vec2 eval_digit(vec2 p, int d) {
	// Subtle classic arcade italic slant
	p.x -= p.y * 0.08;
	float hl = 0.22;
	float ht = 0.064;
	float vx = 0.265;
	float vy = 0.275;
	float ds[7];
	ds[0] = seg_h(p, vec2(0.0,  0.54), hl, ht);
	ds[1] = seg_v(p, vec2( vx,   vy),  hl, ht);
	ds[2] = seg_v(p, vec2( vx,  -vy),  hl, ht);
	ds[3] = seg_h(p, vec2(0.0, -0.54), hl, ht);
	ds[4] = seg_v(p, vec2(-vx,  -vy),  hl, ht);
	ds[5] = seg_v(p, vec2(-vx,   vy),  hl, ht);
	ds[6] = seg_h(p, vec2(0.0,  0.00), hl, ht);

	float lit = 0.0;
	float ghost = 0.0;
	float glow = 0.0;
	for (int s = 0; s < 7; s++) {
		float mask = 1.0 - smoothstep(-0.010, 0.014, ds[s]);
		if (digit_has_seg(d, s)) {
			lit = max(lit, mask);
			glow = max(glow, exp(-max(ds[s], 0.0) * 14.0));
		} else {
			ghost = max(ghost, mask);
		}
	}
	return vec2(lit, max(ghost * 0.35, glow * 0.42));
}

void fragment() {
	int val = clamp(display_value, 0, 99);
	int d_tens = val / 10;
	int d_ones = val - d_tens * 10;

	// Centered digit coordinates inside obsidian glass window
	vec2 uv = UV * 2.0 - 1.0;
	uv.y = -uv.y;
	vec2 p_left = vec2((uv.x + 0.28) * 1.18, uv.y * 1.06);
	vec2 p_right = vec2((uv.x - 0.28) * 1.18, uv.y * 1.06);

	vec2 r1 = eval_digit(p_left, d_tens);
	vec2 r2 = eval_digit(p_right, d_ones);
	float lit = max(r1.x, r2.x);
	float halo = max(r1.y, r2.y);

	// Subtle glossy smoked glass diagonal sheen
	float sheen = smoothstep(0.18, 0.34, uv.x * 0.6 + uv.y * 0.8) * (1.0 - smoothstep(0.36, 0.56, uv.x * 0.6 + uv.y * 0.8)) * 0.06;
	vec3 core_rgb = mix(on_color.rgb, vec3(1.0, 0.72, 0.52), 0.32);

	ALBEDO = mix(bg_color.rgb, off_color.rgb, clamp(halo, 0.0, 1.0)) + vec3(sheen);
	ROUGHNESS = 0.14;
	METALLIC = 0.05;
	EMISSION = on_color.rgb * (halo * 0.42 * led_energy) + core_rgb * (lit * led_energy);
}
