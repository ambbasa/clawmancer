shader_type canvas_item;

// Official @papercraft Miniature Macro Tilt-Shift Bokeh + Storybook Film Grade (look.md §6-7)
uniform float focus_center : hint_range(0.0, 1.0) = 0.52;
uniform float focus_band : hint_range(0.05, 0.5) = 0.30;
uniform float max_blur_px : hint_range(0.0, 24.0) = 14.0;
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.045;
uniform vec3 shadow_lift : source_color = vec3(0.227, 0.125, 0.047);
uniform float grain_strength : hint_range(0.0, 0.08) = 0.008;
uniform float sharpen_strength : hint_range(0.0, 0.6) = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	// Scale blur radius proportionally to viewport height (normalized to 1080p)
	float res_scale = clamp((1.0 / max(px.y, 0.0001)) / 1080.0, 0.60, 1.40);
	float dist = abs(UV.y - focus_center);
	// Asymmetric miniature macro lens (look.md §6: nearGain ~1.45 at bottom foreground, smooth far top blur)
	float dir_boost = UV.y > focus_center ? 1.42 : 1.24;
	float a = clamp((dist * dir_boost - focus_band * 0.5) / 0.28, 0.0, 1.0);
	float blur_amt = a * a * (3.0 - 2.0 * a) * 0.35 + a * 0.65;
	float r = blur_amt * max_blur_px * res_scale;

	vec3 col;
	if (r > 0.35) {
		// 16-tap Vogel golden-angle disc bokeh with soft highlight boost (look.md §6)
		const float GOLDEN_ANGLE = 2.39996323;
		float jitter = hash12(FRAGCOORD.xy) * 0.45;
		vec3 c0 = texture(TEXTURE, UV).rgb;
		vec3 acc = c0 * 0.14;
		float wsum = 0.14;
		for (int i = 0; i < 16; i++) {
			float fi = float(i) + 0.5;
			float rn = pow(fi / 16.0, 0.72);
			float rad = rn * r;
			float ang = fi * GOLDEN_ANGLE + jitter;
			vec2 off = vec2(cos(ang), sin(ang)) * rad * px;
			vec2 suv = clamp(UV + off, vec2(0.001), vec2(0.999));
			vec3 s = texture(TEXTURE, suv).rgb;
			float sl = dot(s, vec3(0.299, 0.587, 0.114));
			float w = 1.0 + pow(max(sl - 0.65, 0.0), 2.0) * 2.2;
			acc += s * w;
			wsum += w;
		}
		col = acc / wsum;
	} else {
		col = texture(TEXTURE, UV).rgb;
	}

	// Official @papercraft look.md §7 film grade:
	// 1. Mild white-balance paper tint (1.03, 0.985, 0.98)
	col *= vec3(1.03, 0.985, 0.98);

	// 2. Gentle saturation restraint (0.96)
	float luma0 = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma0), col, 0.96);

	// 3. Contrast ~1.12 about 0.42 pivot (look.md §7)
	col = (col - 0.42) * 1.12 + 0.42;

	// 4. Hue-masked yellow-green pull toward muted paper green (keeps teal canal crisp!)
	float gm = smoothstep(0.10, 0.30, col.g - col.b) * smoothstep(-0.20, -0.05, col.g - col.r) * 0.24;
	float gluma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, mix(vec3(gluma), col, 0.48) * vec3(0.97, 1.0, 1.03), gm);

	// 5. Warm umber shadow lift (#3a200c) so darkest tones never crush to grey/black
	float luma1 = dot(col, vec3(0.299, 0.587, 0.114));
	col += shadow_lift * 0.032 * (1.0 - smoothstep(0.0, 0.45, luma1));

	// 6. Soft warm vignette (look.md §7: 0.03-0.05 daytime)
	vec2 vc = (UV - 0.5) * vec2(1.10, 1.0);
	float vig = smoothstep(0.48, 0.98, length(vc));
	col = mix(col, col * vec3(0.86, 0.80, 0.72), vig * vignette_strength * 2.2);

	// 7. Fine organic paper grain (less inside blur)
	if (grain_strength > 0.0005) {
		float g = hash12(floor(FRAGCOORD.xy * 0.75)) - 0.5;
		col += vec3(g) * grain_strength * (1.0 - blur_amt * 0.55);
	}

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
