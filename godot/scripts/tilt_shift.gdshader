shader_type canvas_item;

// Official @papercraft Miniature Macro Tilt-Shift Bokeh + Storybook Film Grade (look.md §6-7)
uniform float focus_center : hint_range(0.0, 1.0) = 0.54;
uniform float focus_band : hint_range(0.05, 0.5) = 0.30;
uniform float max_blur_px : hint_range(0.0, 20.0) = 11.0;
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.06;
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
	float res_scale = clamp((1.0 / max(px.y, 0.0001)) / 1080.0, 0.55, 1.35);
	float dist = abs(UV.y - focus_center);
	// Asymmetric miniature macro lens: far top blurs smoothly, bottom foreground blurs softly
	float dir_boost = UV.y < focus_center ? 1.26 : 0.98;
	float blur_amt = smoothstep(focus_band * 0.5, focus_band * 0.5 + 0.28, dist * dir_boost);
	float r = blur_amt * max_blur_px * res_scale;

	vec3 col;
	if (r > 0.35) {
		// 16-tap Vogel golden-angle disc bokeh (smooth creamy tilt-shift without ring artifacts)
		const float GOLDEN_ANGLE = 2.39996323;
		float jitter = hash12(FRAGCOORD.xy) * 0.35;
		vec3 acc = texture(TEXTURE, UV).rgb * 0.10;
		float wsum = 0.10;
		for (int i = 0; i < 16; i++) {
			float fi = float(i) + 0.5;
			float rad = sqrt(fi / 16.0) * r;
			float ang = fi * GOLDEN_ANGLE + jitter;
			vec2 off = vec2(cos(ang), sin(ang)) * rad * px;
			vec2 suv = clamp(UV + off, vec2(0.001), vec2(0.999));
			acc += texture(TEXTURE, suv).rgb;
			wsum += 1.0;
		}
		col = acc / wsum;
	} else {
		col = texture(TEXTURE, UV).rgb;
	}

	// Official @papercraft look.md §7 film grade:
	// 1. Warm shadow umber lift (#3a200c)
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	float shadow_mask = pow(1.0 - clamp(luma, 0.0, 1.0), 2.1);
	col += shadow_lift * shadow_mask * 0.035;

	// 2. Gentle contrast around 0.44 pivot (calm pastel cardstock, never harsh)
	col = (col - 0.44) * 1.05 + 0.44;

	// 3. Subtle green-pull so foliage stays warm painterly cardstock, never neon green
	float green_excess = max(0.0, col.g - max(col.r, col.b));
	col.g -= green_excess * 0.14;

	// 4. Warm cream paper tint & slight saturation restraint (0.95)
	col *= vec3(1.015, 0.992, 0.972);
	float luma2 = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma2), col, 0.95);

	// 5. Soft warm vignette framing the diorama (look.md: 0.03-0.06 daytime)
	vec2 vc = (UV - 0.5) * vec2(1.12, 1.0);
	float vig = smoothstep(0.48, 0.96, length(vc));
	col = mix(col, col * vec3(0.88, 0.82, 0.74), vig * vignette_strength * 2.0);

	// 6. Fine organic paper grain
	if (grain_strength > 0.0005) {
		float g = hash12(floor(FRAGCOORD.xy * 0.75)) - 0.5;
		col += vec3(g) * grain_strength;
	}

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
