shader_type canvas_item;

// Official @papercraft Miniature Macro Tilt-Shift Bokeh + Storybook Film Grade (look.md §6-7)
uniform float focus_center : hint_range(0.0, 1.0) = 0.52;
uniform float focus_band : hint_range(0.05, 0.5) = 0.34;
uniform float max_blur_px : hint_range(0.0, 24.0) = 10.5;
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
	float res_scale = clamp((1.0 / max(px.y, 0.0001)) / 1080.0, 0.60, 1.35);
	float dist = abs(UV.y - focus_center);
	// Asymmetric miniature macro lens (look.md §6)
	float dir_boost = UV.y > focus_center ? 1.35 : 1.22;
	float a = clamp((dist * dir_boost - focus_band * 0.5) / 0.28, 0.0, 1.0);
	float blur_amt = a * a * (3.0 - 2.0 * a) * 0.35 + a * 0.65;
	float r = blur_amt * max_blur_px * res_scale;

	vec3 col;
	if (r > 0.35) {
		// 16-tap Vogel golden-angle disc bokeh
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
			acc += s;
			wsum += 1.0;
		}
		col = acc / wsum;
	} else {
		col = texture(TEXTURE, UV).rgb;
	}

	// Official @papercraft look.md §7 film grade (calm, never clips highlights):
	col *= vec3(1.02, 0.99, 0.975);
	float luma0 = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma0), col, 0.96);

	// Gentle contrast around 0.44 pivot
	col = (col - 0.44) * 1.06 + 0.44;

	// Hue-masked yellow-green pull toward muted paper green (keeps teal canal crisp)
	float gm = smoothstep(0.10, 0.30, col.g - col.b) * smoothstep(-0.20, -0.05, col.g - col.r) * 0.22;
	float gluma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, mix(vec3(gluma), col, 0.50) * vec3(0.97, 1.0, 1.03), gm);

	// Warm umber shadow lift (#3a200c)
	float luma1 = dot(col, vec3(0.299, 0.587, 0.114));
	col += shadow_lift * 0.030 * (1.0 - smoothstep(0.0, 0.45, luma1));

	// Soft warm vignette
	vec2 vc = (UV - 0.5) * vec2(1.10, 1.0);
	float vig = smoothstep(0.48, 0.98, length(vc));
	col = mix(col, col * vec3(0.87, 0.81, 0.73), vig * vignette_strength * 2.0);

	// Fine organic paper grain
	if (grain_strength > 0.0005) {
		float g = hash12(floor(FRAGCOORD.xy * 0.75)) - 0.5;
		col += vec3(g) * grain_strength * (1.0 - blur_amt * 0.55);
	}

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
