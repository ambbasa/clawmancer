shader_type canvas_item;

// Macro Tilt-Shift Lens (16-tap 2-ring circular bokeh) + Matte Paper Photography Grade
uniform float focus_center : hint_range(0.0, 1.0) = 0.50;
uniform float focus_band : hint_range(0.05, 0.5) = 0.22;
uniform float max_blur_px : hint_range(0.0, 16.0) = 8.5;
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.16;
uniform vec3 shadow_lift : source_color = vec3(0.95, 0.96, 1.04);
uniform float grain_strength : hint_range(0.0, 0.08) = 0.022;

float screen_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	float dist = max(0.0, abs(uv.y - focus_center) - focus_band);
	float blur_amt = clamp(dist / 0.26, 0.0, 1.0);
	blur_amt = blur_amt * blur_amt;

	vec4 col = texture(TEXTURE, uv);
	if (blur_amt > 0.01 && max_blur_px > 0.1) {
		vec2 px = TEXTURE_PIXEL_SIZE * (blur_amt * max_blur_px);
		vec4 sum = col * 0.12;
		// Inner ring (6 taps at 0.52 radius)
		for (int i = 0; i < 6; i++) {
			float a = float(i) * 1.04719755;
			vec2 off = vec2(cos(a), sin(a)) * 0.52 * px;
			sum += texture(TEXTURE, uv + off) * 0.06;
		}
		// Outer ring (10 taps at 1.00 radius)
		for (int j = 0; j < 10; j++) {
			float a = float(j) * 0.62831853 + 0.314159;
			vec2 off = vec2(cos(a), sin(a)) * px;
			sum += texture(TEXTURE, uv + off) * 0.052;
		}
		col = sum;
	}

	// Crisp matte-paper S-curve & mood-driven shadow lift
	vec3 c = col.rgb;
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(luma), c, 1.06);
	vec3 hi_tint = vec3(1.03, 1.01, 0.97);
	c *= mix(shadow_lift, hi_tint, smoothstep(0.18, 0.78, luma));
	c = clamp((c - 0.5) * 1.05 + 0.5, 0.0, 1.0);

	// Soft optical vignette + fine paper grain
	vec2 vc = uv - vec2(0.5);
	float vig = 1.0 - dot(vc, vc) * vignette_strength * 2.1;
	c *= clamp(vig, 0.80, 1.0);
	float grain = (screen_hash(FRAGCOORD.xy) - 0.5) * grain_strength;
	c = clamp(c + vec3(grain), 0.0, 1.0);

	COLOR = vec4(c, col.a);
}
