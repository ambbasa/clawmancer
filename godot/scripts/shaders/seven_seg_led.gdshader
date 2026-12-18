shader_type spatial;
render_mode unshaded, cull_back;

uniform int display_value = 18;
uniform vec4 on_color : source_color = vec4(1.0, 0.07, 0.04, 1.0);
uniform vec4 off_color : source_color = vec4(0.14, 0.022, 0.018, 1.0);
uniform vec4 bg_color : source_color = vec4(0.032, 0.014, 0.014, 1.0);
uniform float led_energy : hint_range(0.5, 4.0) = 1.48;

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
	p.x -= p.y * 0.05;
	float hl = 0.22;
	float ht = 0.072;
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
		float mask = 1.0 - smoothstep(-0.012, 0.016, ds[s]);
		if (digit_has_seg(d, s)) {
			lit = max(lit, mask);
			glow = max(glow, exp(-max(ds[s], 0.0) * 9.5));
		} else {
			ghost = max(ghost, mask);
		}
	}
	return vec2(lit, max(ghost * 0.22, glow * 0.55));
}

void fragment() {
	int val = clamp(display_value, 0, 99);
	int d_tens = val / 10;
	int d_ones = val - d_tens * 10;

	vec2 uv = UV * 2.0 - 1.0;
	uv.y = -uv.y;
	// Bold, well-separated arcade 2-digit framing matching Concept Art "18"
	vec2 p_left = vec2((uv.x + 0.31) * 1.48, uv.y * 1.18);
	vec2 p_right = vec2((uv.x - 0.31) * 1.48, uv.y * 1.18);

	vec2 r1 = eval_digit(p_left, d_tens);
	vec2 r2 = eval_digit(p_right, d_ones);
	float lit = max(r1.x, r2.x);
	float halo = max(r1.y, r2.y);

	// Deep smoked obsidian glass with subtle upper-left specular stripe (zero gray washout!)
	float vig = clamp(1.0 - dot(uv * vec2(0.75, 0.85), uv * vec2(0.75, 0.85)) * 0.45, 0.35, 1.0);
	float sheen = smoothstep(0.16, 0.32, uv.x * 0.55 + uv.y * 0.85) * (1.0 - smoothstep(0.36, 0.54, uv.x * 0.55 + uv.y * 0.85)) * 0.045;
	vec3 base_glass = bg_color.rgb * vig + vec3(sheen);
	vec3 core_rgb = mix(on_color.rgb, vec3(1.0, 0.16, 0.10), 0.26);
	vec3 led_rgb = base_glass + off_color.rgb * clamp(halo * 0.45, 0.0, 1.0)
		+ on_color.rgb * (halo * 0.42 * led_energy)
		+ core_rgb * (lit * led_energy);
	ALBEDO = led_rgb;
}
